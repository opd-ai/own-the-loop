//
//  RemindersView.swift
//  Untitled17
//
//  Quiet, local reminders for a routine.
//

import SwiftUI
import UIKit

/// The small reminders section that sits on a routine's own screen.
struct RemindersSectionRow: View {

    let routine: Routine
    let onTap: () -> Void

    @ObservedObject private var store = RoutineStore.shared

    private var reminders: [RoutineReminder] {
        store.reminders(for: routine.id)
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: "bell")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.terra)
                    .frame(width: 26, height: 26)
                    .background(Color.terraSoft, in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text("Reminders")
                        .font(.caption2.weight(.bold))
                        .kerning(0.4)
                        .textCase(.uppercase)
                        .foregroundStyle(Color.inkSoft)
                    Text(summary)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.inkSoft.opacity(0.5))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color.card.opacity(0.75), in: RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
    }

    private var summary: String {
        guard !reminders.isEmpty else { return "None set — add a quiet nudge." }
        return reminders
            .map { reminder in
                if !reminder.isEnabled {
                    return "\(reminder.scheduleText) (off)"
                }
                if reminder.isSkipped() {
                    return "\(reminder.scheduleText) (back tomorrow)"
                }
                return reminder.scheduleText
            }
            .joined(separator: " · ")
    }
}

/// The sheet where reminders are added, paused, and deleted.
struct RemindersView: View {

    let routine: Routine

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showAddReminder = false
    @State private var showPermissionNotice = false

    private var reminders: [RoutineReminder] {
        store.reminders(for: routine.id)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if reminders.isEmpty {
                        Text("No reminders yet. Set one and this routine will find you.")
                            .font(.footnote)
                            .foregroundStyle(Color.inkSoft)
                            .padding(.vertical, 6)
                    } else {
                        ForEach(reminders) { reminder in
                            reminderRow(reminder)
                        }
                        .onDelete(perform: deleteReminders)
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("They stay on this device, and they're quiet. Swipe one to delete it, or tell it \"Not today\" and it waits until tomorrow.")
                }

                Section {
                    Button {
                        showAddReminder = true
                    } label: {
                        Label("Add reminder", systemImage: "plus")
                            .foregroundStyle(Color.terra)
                    }
                } footer: {
                    Text("A nudge, not a nag: \"\(routine.name)'s ready when you are.\"")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.cream.ignoresSafeArea())
            .onAppear { store.refreshSkippedReminders() }
            .navigationTitle("Reminders")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.terra)
                }
            }
            .sheet(isPresented: $showAddReminder) {
                AddReminderView(routine: routine) { reminder in
                    showAddReminder = false
                    Task { await save(reminder) }
                }
            }
            .alert("Notifications are off", isPresented: $showPermissionNotice) {
                Button("Open Settings") { openSettings() }
                Button("Not now", role: .cancel) {}
            } message: {
                Text("Your reminder is saved and stays quiet until notifications are allowed for this app in Settings.")
            }
        }
    }

    private func reminderRow(_ reminder: RoutineReminder) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 12) {
                Image(systemName: reminder.repeatRule.symbolName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.terra)
                    .frame(width: 28, height: 28)
                    .background(Color.terraSoft, in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(reminder.scheduleText)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.ink)

                    if reminder.isSkipped() {
                        Label("Back tomorrow", systemImage: "moon.zzz")
                            .labelStyle(.titleAndIcon)
                            .font(.caption2)
                            .foregroundStyle(Color.inkSoft)
                    } else {
                        Text(reminder.repeatRule.cadenceText)
                            .font(.caption2)
                            .foregroundStyle(Color.inkSoft)
                    }
                }

                Spacer()

                Toggle(isOn: Binding(
                    get: { reminder.isEnabled },
                    set: { newValue in setEnabled(reminder, to: newValue) }
                )) {
                    Text("Reminder on")
                }
                .labelsHidden()
                .tint(Color.terra)
            }

            if reminder.isEnabled && !reminder.isSkipped() {
                notTodayButton(reminder)
            }
        }
        .padding(.vertical, 2)
    }

    /// A gentle way to let one nudge go by without losing the reminder itself.
    private func notTodayButton(_ reminder: RoutineReminder) -> some View {
        Button {
            store.skipReminderForToday(reminder)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "moon.zzz")
                    .font(.caption2.weight(.semibold))
                Text("Not today")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(Color.inkSoft)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.inkSoft.opacity(0.10), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .padding(.leading, 40)
    }

    @MainActor
    private func setEnabled(_ reminder: RoutineReminder, to enabled: Bool) {
        guard enabled else {
            store.setReminder(reminder, enabled: false)
            return
        }

        Task { @MainActor in
            let authorized = await ReminderScheduler.shared.requestAuthorization()
            guard authorized else {
                showPermissionNotice = true
                return
            }
            store.setReminder(reminder, enabled: true)
        }
    }

    @MainActor
    private func save(_ reminder: RoutineReminder) async {
        let authorized = await ReminderScheduler.shared.requestAuthorization()

        var created = reminder
        created.isEnabled = authorized
        store.addReminder(created)

        if authorized {
            ReminderScheduler.shared.schedule(created)
        } else {
            showPermissionNotice = true
        }
    }

    private func deleteReminders(at offsets: IndexSet) {
        let current = reminders
        for index in offsets where current.indices.contains(index) {
            let reminder = current[index]
            ReminderScheduler.shared.cancel(reminder)
            store.deleteReminder(reminder)
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

/// Picks when a routine should gently check in.
struct AddReminderView: View {

    let routine: Routine
    let onSave: (RoutineReminder) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var repeatRule: ReminderRepeat = .weekly
    @State private var weekday: Int
    @State private var time: Date
    @State private var startDate: Date

    init(routine: Routine, onSave: @escaping (RoutineReminder) -> Void) {
        self.routine = routine
        self.onSave = onSave

        let calendar = Calendar.current
        let suggested = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: Date()) ?? Date()
        _time = State(initialValue: suggested)
        _weekday = State(initialValue: calendar.component(.weekday, from: Date()))
        _startDate = State(initialValue: Date())
    }

    private var earliestDate: Date {
        Calendar.current.startOfDay(for: Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Repeat") {
                    Picker("Repeat", selection: $repeatRule) {
                        ForEach(ReminderRepeat.allCases) { rule in
                            Text(rule.rawValue).tag(rule)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    if repeatRule == .weekly {
                        Picker("Day", selection: $weekday) {
                            ForEach(1...7, id: \.self) { day in
                                Text(weekdayName(day)).tag(day)
                            }
                        }
                    }

                    if repeatRule == .once {
                        DatePicker(
                            "Date",
                            selection: $startDate,
                            in: earliestDate...,
                            displayedComponents: .date
                        )
                    }

                    DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                } header: {
                    Text("When")
                } footer: {
                    Text("When it's time you'll get one quiet note: \"\(routine.name)'s ready when you are.\"")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle("New reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add") {
                        onSave(makeReminder())
                    }
                    .foregroundStyle(Color.terra)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func makeReminder() -> RoutineReminder {
        let calendar = Calendar.current
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
        let hour = timeComponents.hour ?? 10
        let minute = timeComponents.minute ?? 0

        var onceDate: Date?
        if repeatRule == .once {
            let dayComponents = calendar.dateComponents([.year, .month, .day], from: startDate)
            var combined = DateComponents()
            combined.year = dayComponents.year
            combined.month = dayComponents.month
            combined.day = dayComponents.day
            combined.hour = hour
            combined.minute = minute
            combined.second = 0
            onceDate = calendar.date(from: combined)
        }

        return RoutineReminder(
            routineID: routine.id,
            routineName: routine.name,
            hour: hour,
            minute: minute,
            repeatRule: repeatRule,
            weekday: repeatRule == .weekly ? weekday : nil,
            date: onceDate
        )
    }

    private func weekdayName(_ day: Int) -> String {
        let symbols = Calendar.current.weekdaySymbols
        let index = day - 1
        return symbols.indices.contains(index) ? symbols[index] : "Sunday"
    }
}
