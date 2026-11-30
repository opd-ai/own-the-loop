//
//  ReminderScheduler.swift
//  Untitled17
//
//  Local, private reminders. Nothing leaves the device.
//

import Foundation
import UserNotifications

final class ReminderScheduler {

    static let shared = ReminderScheduler()

    private let center = UNUserNotificationCenter.current()
    private let identifierPrefix = "routine-reminder-"
    private let shoppingReminderID = "shopping-reminder"

    private init() {}

    // MARK: - Permission

    /// Asks for permission the first time a reminder is set, and quietly
    /// answers "no" once the person has made up their mind.
    @discardableResult
    func requestAuthorization() async -> Bool {
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        @unknown default:
            return false
        }
    }

    func isAuthorized() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }

    // MARK: - Scheduling

    func schedule(_ reminder: RoutineReminder) {
        cancel(reminderID: reminder.id)

        guard reminder.isEnabled else { return }

        // A note waved past for today keeps its day and time: the repeating
        // notification is pulled and a single one waits for the next
        // occurrence, so nothing is lost and nothing rings twice.
        if reminder.isSkipped() && hasComingOccurrenceToday(reminder) {
            guard let next = nextOccurrenceComponents(for: reminder) else { return }
            let request = UNNotificationRequest(
                identifier: identifier(for: reminder.id),
                content: content(for: reminder),
                trigger: UNCalendarNotificationTrigger(dateMatching: next, repeats: false)
            )
            center.add(request, withCompletionHandler: nil)
            return
        }

        guard let trigger = trigger(for: reminder) else { return }

        let request = UNNotificationRequest(
            identifier: identifier(for: reminder.id),
            content: content(for: reminder),
            trigger: trigger
        )
        center.add(request, withCompletionHandler: nil)
    }

    func cancel(_ reminder: RoutineReminder) {
        cancel(reminderID: reminder.id)
    }

    func cancel(reminderID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier(for: reminderID)])
    }

    // MARK: - Shopping reminder

    /// The single note about the restock list. It repeats weekly, and the
    /// store pulls it away whenever the list has nothing left to get.
    func scheduleShoppingReminder(_ reminder: ShoppingReminder) {
        cancelShoppingReminder()

        let content = UNMutableNotificationContent()
        content.title = "The restock list"
        content.body = "A few things are waiting on the list. Whenever you're passing."
        content.sound = .default

        var components = DateComponents()
        components.weekday = reminder.weekday
        components.hour = reminder.hour
        components.minute = reminder.minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(
            identifier: shoppingReminderID,
            content: content,
            trigger: trigger
        )
        center.add(request, withCompletionHandler: nil)
    }

    func cancelShoppingReminder() {
        center.removePendingNotificationRequests(withIdentifiers: [shoppingReminderID])
    }

    // MARK: - Helpers

    private func identifier(for reminderID: UUID) -> String {
        identifierPrefix + reminderID.uuidString
    }

    private func content(for reminder: RoutineReminder) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = reminder.label
        content.body = "\(reminder.routineName)'s ready when you are."
        content.sound = .default
        return content
    }

    /// Whether today still holds the moment this note was going to speak at.
    /// That is the only case a skip has to pull the schedule for: once the time
    /// has gone by, the day is quiet on its own.
    private func hasComingOccurrenceToday(_ reminder: RoutineReminder, now: Date = Date()) -> Bool {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)

        switch reminder.repeatRule {
        case .daily:
            break
        case .weekly:
            let todayWeekday = calendar.component(.weekday, from: today)
            guard (reminder.weekday ?? todayWeekday) == todayWeekday else { return false }
        case .once:
            guard let date = reminder.date, calendar.isDate(date, inSameDayAs: today) else { return false }
        }

        guard let moment = moment(of: reminder, on: today, calendar: calendar) else { return false }
        return moment > now
    }

    /// When the schedule picks up again once today has been waved past. A
    /// one-off reminder whose day is today has no next occurrence to wait for.
    private func nextOccurrenceComponents(for reminder: RoutineReminder) -> DateComponents? {
        let calendar = Calendar.current
        let now = Date()
        let today = calendar.startOfDay(for: now)

        switch reminder.repeatRule {
        case .daily:
            guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return nil }
            return components(on: tomorrow, hour: reminder.hour, minute: reminder.minute, calendar: calendar)

        case .weekly:
            let weekday = reminder.weekday ?? calendar.component(.weekday, from: now)
            for offset in 1...7 {
                guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
                guard calendar.component(.weekday, from: day) == weekday else { continue }
                return components(on: day, hour: reminder.hour, minute: reminder.minute, calendar: calendar)
            }
            return nil

        case .once:
            return nil
        }
    }

    private func components(on day: Date, hour: Int, minute: Int, calendar: Calendar) -> DateComponents {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return components
    }

    private func moment(of reminder: RoutineReminder, on day: Date, calendar: Calendar) -> Date? {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        components.hour = reminder.hour
        components.minute = reminder.minute
        components.second = 0
        return calendar.date(from: components)
    }

    private func trigger(for reminder: RoutineReminder) -> UNNotificationTrigger? {
        switch reminder.repeatRule {
        case .daily:
            var components = DateComponents()
            components.hour = reminder.hour
            components.minute = reminder.minute
            return UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        case .weekly:
            var components = DateComponents()
            components.hour = reminder.hour
            components.minute = reminder.minute
            components.weekday = reminder.weekday ?? 1
            return UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        case .once:
            guard let date = reminder.date else { return nil }
            var components = Calendar.current.dateComponents([.year, .month, .day], from: date)
            components.hour = reminder.hour
            components.minute = reminder.minute
            return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        }
    }
}
