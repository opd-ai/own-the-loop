//
//  ShoppingReminderView.swift
//  Untitled17
//
//  One calm note about the restock list: a day, a time, nothing else.
//

import SwiftUI
import UIKit

/// The quiet reminder card that sits at the bottom of the restock list.
/// It offers to set a day and time, and once one is set it can be changed
/// or turned off from here.
struct ShoppingReminderCard: View {

    @ObservedObject private var store = RoutineStore.shared

    @State private var isPicking = false
    @State private var showPermissionNotice = false

    private var reminder: ShoppingReminder? { store.shoppingReminder }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "bell.badge")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.terra)
                    .frame(width: 44, height: 44)
                    .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Shopping reminder")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Text(detailText)
                        .font(.caption)
                        .foregroundStyle(Color.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            if reminder == nil {
                setButton
            } else {
                actions
            }
        }
        .padding(16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .sheet(isPresented: $isPicking) {
            ShoppingReminderPickerView(reminder: reminder) { picked in
                isPicking = false
                Task { await save(picked) }
            }
        }
        .alert("Notifications are off", isPresented: $showPermissionNotice) {
            Button("Open Settings") { openSettings() }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Your reminder is saved and stays quiet until notifications are allowed for this app in Settings.")
        }
    }

    private var detailText: String {
        if let reminder {
            return "\(reminder.scheduleText) — only if something's still on the list."
        }
        return "One quiet note on the day you pick — only if something's still on the list."
    }

    private var setButton: some View {
        Button {
            isPicking = true
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "calendar.badge.clock")
                    .font(.caption.weight(.semibold))
                Text("Set a day and time")
                    .font(.footnote.weight(.semibold))
                Spacer(minLength: 0)
            }
            .foregroundStyle(Color.terra)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(Color.terraSoft, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button {
                isPicking = true
            } label: {
                pill("Change", symbol: "slider.horizontal.3", emphasized: true)
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    store.setShoppingReminder(nil)
                }
            } label: {
                pill("Turn off", symbol: "bell.slash", emphasized: false)
            }
            .buttonStyle(.plain)
        }
    }

    private func pill(_ title: String, symbol: String, emphasized: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.caption2.weight(.semibold))
            Text(title)
                .font(.footnote.weight(.semibold))
        }
        .foregroundStyle(emphasized ? Color.terra : Color.inkSoft)
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .background(
            emphasized ? Color.terraSoft : Color.inkSoft.opacity(0.10),
            in: Capsule()
        )
    }

    /// Permission is asked for the first time a day and time is set, exactly
    /// as it is for a routine's own reminders.
    @MainActor
    private func save(_ picked: ShoppingReminder) async {
        let authorized = await ReminderScheduler.shared.requestAuthorization()
        store.setShoppingReminder(picked)
        if !authorized {
            showPermissionNotice = true
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

/// Picks the day and time the list should gently find you.
struct ShoppingReminderPickerView: View {

    let reminder: ShoppingReminder?
    let onSave: (ShoppingReminder) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var weekday: Int
    @State private var time: Date

    init(reminder: ShoppingReminder?, onSave: @escaping (ShoppingReminder) -> Void) {
        self.reminder = reminder
        self.onSave = onSave

        let calendar = Calendar.current
        let hour = reminder?.hour ?? 10
        let minute = reminder?.minute ?? 0
        let suggested = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
        _time = State(initialValue: suggested)
        _weekday = State(initialValue: reminder?.weekday ?? calendar.component(.weekday, from: Date()))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Day", selection: $weekday) {
                        ForEach(1...7, id: \.self) { day in
                            Text(weekdayName(day)).tag(day)
                        }
                    }

                    DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                } header: {
                    Text("When")
                } footer: {
                    Text("When it's time you'll get one quiet note: \"A few things are waiting on the list. Whenever you're passing.\"")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.cream.ignoresSafeArea())
            .navigationTitle("Shopping reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        onSave(makeReminder())
                    }
                    .foregroundStyle(Color.terra)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func makeReminder() -> ShoppingReminder {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return ShoppingReminder(
            weekday: weekday,
            hour: components.hour ?? 10,
            minute: components.minute ?? 0
        )
    }

    private func weekdayName(_ day: Int) -> String {
        let symbols = Calendar.current.weekdaySymbols
        let index = day - 1
        return symbols.indices.contains(index) ? symbols[index] : "Sunday"
    }
}

#Preview {
    ShoppingReminderCard()
        .padding(20)
        .background(Color.cream)
}
