//
//  RoutineStore.swift
//  Untitled17
//

import Foundation

final class RoutineStore: ObservableObject {

    static let shared = RoutineStore()

    @Published private(set) var routines: [Routine] = []
    @Published private(set) var completions: [CompletionRecord] = []
    @Published private(set) var reminders: [RoutineReminder] = []
    @Published private(set) var restockRecords: [RestockRecord] = []
    @Published private(set) var supplies: [Supply] = []
    @Published private(set) var shoppingReminder: ShoppingReminder?
    /// The routines the user keeps on top, oldest kept first.
    @Published private(set) var pinnedRoutineIDs: [UUID] = []
    /// The one unfinished loop the user stepped away from, offered back on
    /// home. Only a place to pick up from — never a closed loop.
    @Published private(set) var loopProgress: LoopProgress?

    private var routinesURL: URL { fileURL("routines.json") }
    private var completionsURL: URL { fileURL("completions.json") }
    private var remindersURL: URL { fileURL("reminders.json") }
    private var restockURL: URL { fileURL("restock.json") }
    private var suppliesURL: URL { fileURL("supplies.json") }
    private var shoppingReminderURL: URL { fileURL("shopping-reminder.json") }
    private var pinnedURL: URL { fileURL("pinned.json") }
    private var loopProgressURL: URL { fileURL("loop-progress.json") }

    private init() {
        if let stored: [Routine] = load(routinesURL) {
            routines = stored
        } else {
            routines = RoutineLibrary.routines
            saveRoutines()
        }
        completions = load(completionsURL) ?? []
        reminders = load(remindersURL) ?? []
        restockRecords = load(restockURL) ?? []
        if let storedSupplies: [Supply] = load(suppliesURL) {
            supplies = storedSupplies
        } else {
            supplies = SupplyShelf.starter
            saveSupplies()
        }
        pruneRestockRecords()
        pinnedRoutineIDs = load(pinnedURL) ?? []
        loopProgress = load(loopProgressURL)
        shoppingReminder = load(shoppingReminderURL)
        applyShoppingReminder()
        refreshSkippedReminders()
    }

    // MARK: - Routines

    func routine(withID id: UUID) -> Routine? {
        routines.first { $0.id == id }
    }

    /// The routines still in use. Archived ones are set aside, not thrown away.
    var activeRoutines: [Routine] {
        routines.filter { !$0.isArchived }
    }

    /// Routines the user has retired, in the order they were kept.
    var archivedRoutines: [Routine] {
        routines.filter(\.isArchived)
    }

    /// Sets a routine aside. Nothing it recorded is touched: its closed loops,
    /// its place in the recap and what it put on the restock list all stay.
    func archive(_ routine: Routine) {
        setArchived(true, for: routine)
    }

    /// Brings a retired routine back into the library, exactly as it was.
    func restore(_ routine: Routine) {
        setArchived(false, for: routine)
    }

    private func setArchived(_ archived: Bool, for routine: Routine) {
        guard let index = routines.firstIndex(where: { $0.id == routine.id }),
              routines[index].isArchived != archived else { return }

        routines[index].isArchived = archived
        saveRoutines()

        // A loop set aside has no place to offer back.
        if archived {
            clearLoopProgress(for: routine.id)
        }

        // A retired routine stops nudging; its reminders are kept as they were
        // and pick up again when it comes back.
        for reminder in reminders where reminder.routineID == routine.id {
            if archived {
                ReminderScheduler.shared.cancel(reminder)
            } else if reminder.isEnabled {
                ReminderScheduler.shared.schedule(reminder)
            }
        }
    }

    func update(_ routine: Routine) {
        guard let index = routines.firstIndex(where: { $0.id == routine.id }) else { return }
        routines[index] = routine
        saveRoutines()
        refreshReminderNames(for: routine)
        pruneRestockRecords()
    }

    /// Tucks a step noticed while running into a routine right away, at the
    /// end of its phase, so it is there for the next time the loop runs.
    /// Nothing else about the routine changes: a built-in stays a built-in
    /// with its own stub, so it can still be reset to default afterwards.
    /// Returns where the step landed in the routine.
    @discardableResult
    func addStep(_ step: RoutineStep, to routineID: UUID) -> Int? {
        guard let index = routines.firstIndex(where: { $0.id == routineID }) else { return nil }
        let insertAt = endOfPhaseIndex(step.phase, in: routines[index].steps)
        routines[index].steps.insert(step, at: insertAt)
        saveRoutines()
        return insertAt
    }

    /// Where a step of a phase belongs: just after the last step that phase
    /// already has, or — for a phase the routine has none of yet — where that
    /// phase sits in the loop's order.
    private func endOfPhaseIndex(_ phase: LoopPhase, in steps: [RoutineStep]) -> Int {
        if let last = steps.lastIndex(where: { $0.phase == phase }) {
            return last + 1
        }
        guard let phaseOrder = LoopPhase.allCases.firstIndex(of: phase) else { return steps.count }
        for (offset, step) in steps.enumerated() {
            guard let order = LoopPhase.allCases.firstIndex(of: step.phase) else { continue }
            if order > phaseOrder { return offset }
        }
        return steps.count
    }

    /// Starts a blank routine of the user's own, ready for its first step — or
    /// takes in steps that already exist, as a routine pasted in from a
    /// message does. Either way it is the user's to edit.
    @discardableResult
    func createRoutine(
        name: String,
        symbolName: String,
        tagline: String,
        steps: [RoutineStep] = []
    ) -> Routine {
        let routine = Routine(
            name: name,
            symbolName: symbolName,
            tagline: tagline,
            isBuiltIn: false,
            steps: steps
        )
        routines.append(routine)
        saveRoutines()
        return routine
    }

    func duplicate(_ routine: Routine) -> Routine {
        var copy = routine
        copy.id = UUID()
        copy.stub = nil
        copy.isBuiltIn = false
        copy.name = routine.name + " copy"
        routines.append(copy)
        saveRoutines()
        return copy
    }

    /// The library's routines whose name, tagline or steps mention the query,
    /// kept in their usual library order so a match stays where the user knows
    /// it. An empty query is the whole library, and retired routines stay out
    /// of the search until they are brought back.
    func routines(matching query: String) -> [Routine] {
        let library = activeRoutines
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return library }

        return library.filter { routine in
            if routine.name.localizedCaseInsensitiveContains(trimmed) { return true }
            if routine.tagline.localizedCaseInsensitiveContains(trimmed) { return true }
            return routine.steps.contains { step in
                step.title.localizedCaseInsensitiveContains(trimmed)
                    || step.detail.localizedCaseInsensitiveContains(trimmed)
            }
        }
    }

    // MARK: - Kept on top

    /// The routines gathered above the library, in the order they were kept
    /// on top. A retired routine steps out of the group until it is restored,
    /// and then comes back where it was.
    var keptOnTopRoutines: [Routine] {
        pinnedRoutineIDs.compactMap { id in
            routines.first { $0.id == id && !$0.isArchived }
        }
    }

    func isPinned(_ routineID: UUID) -> Bool {
        pinnedRoutineIDs.contains(routineID)
    }

    /// Keeps a routine on top of the home screen, or takes it off again. The
    /// routine itself is untouched — it is only a place in a list.
    func setPinned(_ routine: Routine, pinned: Bool) {
        if pinned {
            guard !pinnedRoutineIDs.contains(routine.id) else { return }
            pinnedRoutineIDs.append(routine.id)
        } else {
            guard pinnedRoutineIDs.contains(routine.id) else { return }
            pinnedRoutineIDs.removeAll { $0 == routine.id }
        }
        save(pinnedRoutineIDs, to: pinnedURL)
    }

    func resetToDefault(routineID: UUID) {
        guard let index = routines.firstIndex(where: { $0.id == routineID }),
              let stub = routines[index].stub,
              let original = RoutineLibrary.routines.first(where: { $0.stub == stub }) else { return }
        var restored = original
        restored.id = routines[index].id
        restored.isBuiltIn = true
        routines[index] = restored
        saveRoutines()
        pruneRestockRecords()
    }

    // MARK: - Completions

    func recordCompletion(
        for routine: Routine,
        skippedPhases: [LoopPhase] = [],
        duration: TimeInterval? = nil
    ) {
        let record = CompletionRecord(
            routineID: routine.id,
            routineName: routine.name,
            symbolName: routine.symbolName,
            finishedAt: Date(),
            skippedPhases: skippedPhases,
            duration: duration
        )
        completions.insert(record, at: 0)
        completions.sort { $0.finishedAt > $1.finishedAt }
        save(completions, to: completionsURL)

        // A closed loop has nothing left to pick up.
        clearLoopProgress(for: routine.id)
    }

    func lastCompletion(for routineID: UUID) -> CompletionRecord? {
        completions.first { $0.routineID == routineID }
    }

    /// The time a routine usually takes, once at least three of its loops have
    /// been timed. The middle value, so one long afternoon doesn't speak for
    /// every other. Loops closed before times were kept carry none, so they
    /// say nothing here, and nothing is made up for them.
    func typicalDuration(for routineID: UUID) -> TimeInterval? {
        let durations = completions
            .filter { $0.routineID == routineID }
            .compactMap(\.duration)
            .filter { $0 > 0 }
            .sorted()

        guard durations.count >= 3 else { return nil }

        let middle = durations.count / 2
        if durations.count.isMultiple(of: 2) {
            return (durations[middle - 1] + durations[middle]) / 2
        }
        return durations[middle]
    }

    var recentCompletions: [CompletionRecord] {
        Array(completions.prefix(10))
    }

    /// One routine's own record, gathered from the loops it closed: when it was
    /// last done, how many loops it has closed this month and in all, and the
    /// phases its steps tend to go past. A retired routine keeps every bit of
    /// it — the record is the routine's, not the library's.
    func record(for routine: Routine) -> RoutineRecord {
        let calendar = Calendar.current
        let mine = completions.filter { $0.routineID == routine.id }

        let thisMonth: Int
        if let monthStart = calendar.dateInterval(of: .month, for: Date())?.start {
            thisMonth = mine.filter { $0.finishedAt >= monthStart }.count
        } else {
            thisMonth = 0
        }

        var skipCounts: [LoopPhase: Int] = [:]
        for completion in mine {
            for phase in completion.skippedPhases {
                skipCounts[phase, default: 0] += 1
            }
        }

        // Most passed over first, and phases that tie keep their loop order.
        let phaseTallies = LoopPhase.allCases
            .compactMap { phase -> RoutineRecord.PhaseTally? in
                let count = skipCounts[phase] ?? 0
                return count > 0 ? RoutineRecord.PhaseTally(phase: phase, count: count) : nil
            }
            .enumerated()
            .sorted { lhs, rhs in
                if lhs.element.count != rhs.element.count {
                    return lhs.element.count > rhs.element.count
                }
                return lhs.offset < rhs.offset
            }
            .map(\.element)

        return RoutineRecord(
            routineID: routine.id,
            name: routine.name,
            symbolName: routine.symbolName,
            lastDone: mine.map(\.finishedAt).max(),
            thisMonth: thisMonth,
            total: mine.count,
            phaseTallies: phaseTallies
        )
    }

    /// The current calendar week, as a quiet recap rather than a score.
    var weeklyRecap: WeeklyRecap {
        let calendar = Calendar.current
        let interval = calendar.dateInterval(of: .weekOfYear, for: Date())
            ?? DateInterval(start: calendar.startOfDay(for: Date()), duration: 7 * 24 * 60 * 60)
        return WeeklyRecap(completions: completions, interval: interval)
    }

    /// Every closed loop, newest first, gathered into the months it belongs to.
    /// Nothing is totalled or compared — the grouping is just so it can be read.
    var historyMonths: [HistoryMonth] {
        let calendar = Calendar.current
        let sorted = completions.sorted { $0.finishedAt > $1.finishedAt }

        var months: [HistoryMonth] = []
        var currentStart: Date?
        var bucket: [CompletionRecord] = []

        for record in sorted {
            guard let start = calendar.dateInterval(of: .month, for: record.finishedAt)?.start else { continue }

            if currentStart != start {
                if let currentStart {
                    months.append(HistoryMonth(start: currentStart, records: bucket))
                }
                currentStart = start
                bucket = []
            }
            bucket.append(record)
        }

        if let currentStart {
            months.append(HistoryMonth(start: currentStart, records: bucket))
        }

        return months
    }

    // MARK: - Reminders

    func reminders(for routineID: UUID) -> [RoutineReminder] {
        reminders
            .filter { $0.routineID == routineID }
            .sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
    }

    func addReminder(_ reminder: RoutineReminder) {
        reminders.append(reminder)
        saveReminders()
    }

    func updateReminder(_ reminder: RoutineReminder) {
        guard let index = reminders.firstIndex(where: { $0.id == reminder.id }) else { return }
        reminders[index] = reminder
        saveReminders()
    }

    func deleteReminder(_ reminder: RoutineReminder) {
        reminders.removeAll { $0.id == reminder.id }
        saveReminders()
    }

    func setReminder(_ reminder: RoutineReminder, enabled: Bool) {
        var updated = reminder
        updated.isEnabled = enabled
        updateReminder(updated)
        ReminderScheduler.shared.schedule(updated)
    }

    /// Waving a reminder past for today. Nothing about its day or time
    /// changes: its repeating note is pulled and waits at the next
    /// occurrence, and the row says so until tomorrow.
    func skipReminderForToday(_ reminder: RoutineReminder) {
        var updated = reminder
        updated.skippedOn = Date()
        updateReminder(updated)
        ReminderScheduler.shared.schedule(updated)
    }

    /// Puts the repeating note back for any reminder whose skipped day has
    /// gone by, so a skip costs one quiet day and never the setting itself.
    func refreshSkippedReminders() {
        let calendar = Calendar.current
        let now = Date()
        var changed = false

        for index in reminders.indices {
            guard let skippedOn = reminders[index].skippedOn,
                  !calendar.isDate(skippedOn, inSameDayAs: now) else { continue }

            reminders[index].skippedOn = nil
            changed = true

            if reminders[index].isEnabled {
                ReminderScheduler.shared.schedule(reminders[index])
            }
        }

        if changed {
            saveReminders()
        }
    }

    /// The earliest reminder for a routine that lands on the given day.
    func reminderDueToday(for routineID: UUID, on day: Date = Date()) -> RoutineReminder? {
        reminders
            .filter { $0.routineID == routineID && $0.isDue(on: day) }
            .sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
            .first
    }

    // MARK: - Restock list

    /// Anything running low on the shelf leads, then every Restock step across
    /// the routines in routine order, followed by whatever was added by hand.
    /// Lines that were cleared stay out of sight. Retired routines still count
    /// here: archiving one does not take back what it put on the list.
    var restockItems: [RestockItem] {
        var items: [RestockItem] = []

        for supply in supplies where supply.isRunningLow {
            let key = RestockItem.supplyKey(supplyID: supply.id)
            let record = restockRecords.first { restockKey(for: $0) == key }
            guard record?.isDismissed != true else { continue }
            items.append(RestockItem(
                id: key,
                title: supply.name,
                routineName: nil,
                routineSymbol: nil,
                isChecked: record?.isChecked ?? false,
                isManual: false,
                isFromSupply: true
            ))
        }

        for routine in routines {
            for step in routine.steps where step.phase == .restock {
                let key = RestockItem.stepKey(routineID: routine.id, stepID: step.id)
                let record = restockRecords.first { restockKey(for: $0) == key }
                guard record?.isDismissed != true else { continue }
                items.append(RestockItem(
                    id: key,
                    title: step.title,
                    routineName: routine.name,
                    routineSymbol: routine.symbolName,
                    isChecked: record?.isChecked ?? false,
                    isManual: false
                ))
            }
        }

        let handAdded = restockRecords
            .filter { $0.routineID == nil && $0.stepID == nil && !$0.isDismissed }
            .sorted { $0.createdAt < $1.createdAt }

        for record in handAdded {
            items.append(RestockItem(
                id: RestockItem.manualKey(recordID: record.id),
                title: record.title,
                routineName: nil,
                routineSymbol: nil,
                isChecked: record.isChecked,
                isManual: true
            ))
        }

        return items
    }

    func addRestockItem(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        restockRecords.append(RestockRecord(title: trimmed))
        save(restockRecords, to: restockURL)
        applyShoppingReminder()
    }

    func toggleRestockItem(_ item: RestockItem) {
        setRestockItem(item, checked: !item.isChecked)
    }

    /// Whether the list currently holds the line a Restock step contributes.
    /// The list gathers every Restock step, so the answer is yes until that
    /// line is taken off it — which is how the runner knows to offer to put it
    /// back.
    func isRestockStepListed(routineID: UUID, stepID: UUID) -> Bool {
        let key = RestockItem.stepKey(routineID: routineID, stepID: stepID)
        return restockItems.contains { $0.id == key }
    }

    /// Puts the line a Restock step contributes on the list, or takes it off
    /// again. It is the very same line the list gathers for that step, keyed
    /// by the step, so the item never appears twice.
    func setRestockStep(_ step: RoutineStep, in routine: Routine, listed: Bool) {
        let key = RestockItem.stepKey(routineID: routine.id, stepID: step.id)
        if let index = restockIndex(for: key) {
            restockRecords[index].isDismissed = !listed
            restockRecords[index].isChecked = false
        } else {
            restockRecords.append(RestockRecord(
                routineID: routine.id,
                stepID: step.id,
                isDismissed: !listed
            ))
        }
        save(restockRecords, to: restockURL)
        applyShoppingReminder()
    }

    func setRestockItem(_ item: RestockItem, checked: Bool) {
        if let index = restockIndex(for: item.id) {
            restockRecords[index].isChecked = checked
        } else if var record = restockTemplate(for: item.id) {
            record.isChecked = checked
            restockRecords.append(record)
        }
        save(restockRecords, to: restockURL)
        applyShoppingReminder()
    }

    /// Swiping a hand-added line deletes it; swiping a routine-flagged line
    /// hides it for as long as its step is still in the routine, and swiping a
    /// running-low supply hides it until that supply is restocked and runs low
    /// again.
    func removeRestockItem(_ item: RestockItem) {
        if let index = restockIndex(for: item.id) {
            if restockRecords[index].routineID == nil && restockRecords[index].supplyID == nil {
                restockRecords.remove(at: index)
            } else {
                restockRecords[index].isChecked = false
                restockRecords[index].isDismissed = true
            }
        } else if var record = restockTemplate(for: item.id) {
            record.isDismissed = true
            restockRecords.append(record)
        }
        save(restockRecords, to: restockURL)
        applyShoppingReminder()
    }

    func clearCheckedRestockItems() {
        let checked = restockItems.filter(\.isChecked)
        guard !checked.isEmpty else { return }
        for item in checked {
            removeRestockItem(item)
        }
    }

    private func restockKey(for record: RestockRecord) -> String {
        if let supplyID = record.supplyID {
            return RestockItem.supplyKey(supplyID: supplyID)
        }
        if let routineID = record.routineID, let stepID = record.stepID {
            return RestockItem.stepKey(routineID: routineID, stepID: stepID)
        }
        return RestockItem.manualKey(recordID: record.id)
    }

    private func restockIndex(for key: String) -> Int? {
        restockRecords.firstIndex { restockKey(for: $0) == key }
    }

    /// A fresh, unremembered record for a line, so the first check-off of a
    /// restock step or a running-low supply has somewhere to live.
    private func restockTemplate(for key: String) -> RestockRecord? {
        for routine in routines {
            for step in routine.steps where step.phase == .restock {
                if RestockItem.stepKey(routineID: routine.id, stepID: step.id) == key {
                    return RestockRecord(routineID: routine.id, stepID: step.id)
                }
            }
        }
        for supply in supplies where RestockItem.supplyKey(supplyID: supply.id) == key {
            return RestockRecord(supplyID: supply.id)
        }
        return nil
    }

    /// Drops lines whose routine, step or supply is gone, so a renamed or
    /// deleted step never leaves a ghost behind.
    private func pruneRestockRecords() {
        var liveKeys: [String] = []
        for routine in routines {
            for step in routine.steps where step.phase == .restock {
                liveKeys.append(RestockItem.stepKey(routineID: routine.id, stepID: step.id))
            }
        }
        let live = Set(liveKeys)
        let liveSupplyIDs = Set(supplies.map(\.id))

        let before = restockRecords.count
        restockRecords.removeAll { record in
            if let supplyID = record.supplyID {
                return !liveSupplyIDs.contains(supplyID)
            }
            guard let routineID = record.routineID, let stepID = record.stepID else { return false }
            return !live.contains(RestockItem.stepKey(routineID: routineID, stepID: stepID))
        }
        if restockRecords.count != before {
            save(restockRecords, to: restockURL)
        }
        applyShoppingReminder()
    }

    // MARK: - Shopping reminder

    /// The list's one calm reminder. Setting it replaces whatever was there;
    /// passing nil turns it off.
    func setShoppingReminder(_ reminder: ShoppingReminder?) {
        shoppingReminder = reminder
        save(reminder, to: shoppingReminderURL)
        applyShoppingReminder()
    }

    var hasOpenRestockItems: Bool {
        restockItems.contains { !$0.isChecked }
    }

    /// The note is only scheduled while it can still be true: something has to
    /// be waiting on the list. The moment the list is clear it is pulled back,
    /// and it returns the next time something lands on the list.
    private func applyShoppingReminder() {
        guard let reminder = shoppingReminder, hasOpenRestockItems else {
            ReminderScheduler.shared.cancelShoppingReminder()
            return
        }
        ReminderScheduler.shared.scheduleShoppingReminder(reminder)
    }

    // MARK: - Supplies

    var runningLowSupplies: [Supply] {
        supplies.filter(\.isRunningLow)
    }

    var suppliesInStock: [Supply] {
        supplies.filter { !$0.isRunningLow }
    }

    @discardableResult
    func addSupply(name: String) -> Supply? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let supply = Supply(name: trimmed)
        supplies.append(supply)
        saveSupplies()
        return supply
    }

    func renameSupply(_ supply: Supply, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = supplies.firstIndex(where: { $0.id == supply.id }) else { return }
        supplies[index].name = trimmed
        saveSupplies()
    }

    func removeSupply(_ supply: Supply) {
        supplies.removeAll { $0.id == supply.id }
        saveSupplies()
        restockRecords.removeAll { $0.supplyID == supply.id }
        save(restockRecords, to: restockURL)
        applyShoppingReminder()
    }

    func toggleSupply(_ supply: Supply) {
        setSupply(supply, runningLow: !supply.isRunningLow)
    }

    /// Marking something in stock forgets what the restock list remembered
    /// about it, so the next time it runs low it shows up fresh.
    func setSupply(_ supply: Supply, runningLow: Bool) {
        guard let index = supplies.firstIndex(where: { $0.id == supply.id }) else { return }
        supplies[index].isRunningLow = runningLow
        saveSupplies()

        if !runningLow {
            let before = restockRecords.count
            restockRecords.removeAll { $0.supplyID == supply.id }
            if restockRecords.count != before {
                save(restockRecords, to: restockURL)
            }
        }
        applyShoppingReminder()
    }

    // MARK: - Today's loop

    /// The routines worth offering today, best first. A routine with a
    /// reminder due today leads (earliest reminder first); after that come
    /// the ones handled longest ago, with routines never run yet ahead of
    /// all of them. A retired routine is never offered. Always an offer, never
    /// a verdict.
    var todaysLoopSuggestions: [Routine] {
        let runnable = activeRoutines.filter { !$0.steps.isEmpty }
        guard !runnable.isEmpty else { return [] }

        var reminded: [(routine: Routine, order: Int, minute: Int)] = []
        for (order, routine) in runnable.enumerated() {
            guard let reminder = reminderDueToday(for: routine.id) else { continue }
            reminded.append((routine, order, reminder.hour * 60 + reminder.minute))
        }

        let remindedIDs = Set(reminded.map { $0.routine.id })

        let quietOnes = runnable
            .filter { !remindedIDs.contains($0.id) }
            .enumerated()
            .sorted { lhs, rhs in
                let left = lastCompletion(for: lhs.element.id)?.finishedAt
                let right = lastCompletion(for: rhs.element.id)?.finishedAt
                switch (left, right) {
                case (nil, nil):
                    return lhs.offset < rhs.offset
                case (nil, _):
                    return true
                case (_, nil):
                    return false
                case let (leftDate?, rightDate?):
                    return leftDate == rightDate ? lhs.offset < rhs.offset : leftDate < rightDate
                }
            }
            .map(\.element)

        let dueOnes = reminded
            .sorted { ($0.minute, $0.order) < ($1.minute, $1.order) }
            .map(\.routine)

        return dueOnes + quietOnes
    }

    /// Keeps the wording on already-scheduled notes in step with a renamed routine.
    private func refreshReminderNames(for routine: Routine) {
        let stale = reminders.filter { $0.routineID == routine.id && $0.routineName != routine.name }
        guard !stale.isEmpty else { return }

        for reminder in stale {
            var updated = reminder
            updated.routineName = routine.name
            updateReminder(updated)
            ReminderScheduler.shared.schedule(updated)
        }
    }

    // MARK: - Where you left off

    /// The place the user had reached in one routine's loop, when they stepped
    /// away from it before closing it. The step is kept within what the routine
    /// holds now, so editing the routine never points past its last step.
    func progress(for routineID: UUID) -> LoopProgress? {
        guard var progress = loopProgress,
              progress.routineID == routineID,
              let routine = routine(withID: routineID),
              !routine.steps.isEmpty else { return nil }

        progress.stepIndex = min(max(0, progress.stepIndex), routine.steps.count - 1)
        return progress
    }

    /// The one unfinished loop home offers back — the one most recently left.
    /// A retired routine takes its offer with it, exactly as it leaves the rest
    /// of home, and a routine with no steps has nothing to resume.
    var whereYouLeftOff: LoopProgress? {
        guard let progress = loopProgress,
              let routine = routine(withID: progress.routineID),
              !routine.isArchived,
              !routine.steps.isEmpty else { return nil }

        var clamped = progress
        clamped.stepIndex = min(max(0, progress.stepIndex), routine.steps.count - 1)
        return clamped
    }

    /// Remembers where the user had reached when they left a runner. There is
    /// one place to pick up at a time, so this replaces whatever was offered
    /// before.
    func saveLoopProgress(for routine: Routine, stepIndex: Int, skippedPhases: [LoopPhase]) {
        guard !routine.steps.isEmpty else { return }
        loopProgress = LoopProgress(
            routineID: routine.id,
            stepIndex: stepIndex,
            skippedPhases: skippedPhases
        )
        save(loopProgress, to: loopProgressURL)
    }

    /// A loop that was closed has nothing left to pick up.
    func clearLoopProgress(for routineID: UUID) {
        guard loopProgress?.routineID == routineID else { return }
        loopProgress = nil
        save(loopProgress, to: loopProgressURL)
    }

    /// A quiet "Not now": the offer steps away. Only the place to pick up is
    /// forgotten — nothing the user closed is touched.
    func dismissLeftOff() {
        guard loopProgress != nil else { return }
        loopProgress = nil
        save(loopProgress, to: loopProgressURL)
    }

    // MARK: - Persistence

    private func saveRoutines() {
        save(routines, to: routinesURL)
    }

    private func saveReminders() {
        save(reminders, to: remindersURL)
    }

    private func saveSupplies() {
        save(supplies, to: suppliesURL)
    }

    private func fileURL(_ name: String) -> URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent(name)
    }

    private func load<T: Decodable>(_ url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T, to url: URL) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }
}