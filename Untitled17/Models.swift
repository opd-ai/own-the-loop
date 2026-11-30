//
//  Models.swift
//  Untitled17
//

import Foundation

enum LoopPhase: String, CaseIterable, Codable, Identifiable {
    case notice = "Notice"
    case plan = "Plan"
    case doStep = "Do"
    case reset = "Reset"
    case restock = "Restock"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .notice: return "eye"
        case .plan: return "checklist"
        case .doStep: return "hand.tap"
        case .reset: return "arrow.counterclockwise"
        case .restock: return "shippingbox"
        }
    }
}

struct RoutineStep: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var detail: String
    var phase: LoopPhase
    var isForgotten: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, title, detail, phase, isForgotten
    }

    init(id: UUID = UUID(), title: String, detail: String, phase: LoopPhase, isForgotten: Bool = false) {
        self.id = id
        self.title = title
        self.detail = detail
        self.phase = phase
        self.isForgotten = isForgotten
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decode(String.self, forKey: .title)
        detail = try container.decode(String.self, forKey: .detail)
        phase = try container.decode(LoopPhase.self, forKey: .phase)
        isForgotten = try container.decodeIfPresent(Bool.self, forKey: .isForgotten) ?? false
    }
}

struct Routine: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var stub: String?
    var name: String
    var symbolName: String
    var tagline: String
    var isBuiltIn: Bool = true
    var steps: [RoutineStep]
    /// A retired routine is kept whole — the history, the weekly recap and the
    /// restock list still count what it did — it just leaves the library.
    var isArchived: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, stub, name, symbolName, tagline, isBuiltIn, steps, isArchived
    }

    init(
        id: UUID = UUID(),
        stub: String? = nil,
        name: String,
        symbolName: String,
        tagline: String,
        isBuiltIn: Bool = true,
        steps: [RoutineStep],
        isArchived: Bool = false
    ) {
        self.id = id
        self.stub = stub
        self.name = name
        self.symbolName = symbolName
        self.tagline = tagline
        self.isBuiltIn = isBuiltIn
        self.steps = steps
        self.isArchived = isArchived
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        stub = try container.decodeIfPresent(String.self, forKey: .stub)
        name = try container.decode(String.self, forKey: .name)
        symbolName = try container.decode(String.self, forKey: .symbolName)
        tagline = try container.decode(String.self, forKey: .tagline)
        isBuiltIn = try container.decodeIfPresent(Bool.self, forKey: .isBuiltIn) ?? true
        steps = try container.decode([RoutineStep].self, forKey: .steps)
        isArchived = try container.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
    }
}

struct CompletionRecord: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var routineID: UUID
    var routineName: String
    var symbolName: String
    var finishedAt: Date
    /// The phase of each step that was passed over during the loop.
    var skippedPhases: [LoopPhase] = []
    /// How long the loop took, in seconds. Loops finished before times were
    /// kept carry none, and nothing is made up for them.
    var duration: TimeInterval?

    enum CodingKeys: String, CodingKey {
        case id, routineID, routineName, symbolName, finishedAt, skippedPhases, duration
    }

    init(
        id: UUID = UUID(),
        routineID: UUID,
        routineName: String,
        symbolName: String,
        finishedAt: Date,
        skippedPhases: [LoopPhase] = [],
        duration: TimeInterval? = nil
    ) {
        self.id = id
        self.routineID = routineID
        self.routineName = routineName
        self.symbolName = symbolName
        self.finishedAt = finishedAt
        self.skippedPhases = skippedPhases
        self.duration = duration
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        routineID = try container.decode(UUID.self, forKey: .routineID)
        routineName = try container.decode(String.self, forKey: .routineName)
        symbolName = try container.decode(String.self, forKey: .symbolName)
        finishedAt = try container.decode(Date.self, forKey: .finishedAt)
        skippedPhases = try container.decodeIfPresent([LoopPhase].self, forKey: .skippedPhases) ?? []
        duration = try container.decodeIfPresent(TimeInterval.self, forKey: .duration)
    }
}

/// A loop the user stepped away from before closing it: the routine, the step
/// they had reached, and the phases passed over so far. It is only a place to
/// pick up from — a half-finished loop is never written into the history.
struct LoopProgress: Codable, Equatable {
    var routineID: UUID
    /// The step the runner was on, counted from zero.
    var stepIndex: Int
    /// The phases passed over on the way, kept so the loop's own record stays
    /// true when the user comes back to it.
    var skippedPhases: [LoopPhase]
    var savedAt: Date

    enum CodingKeys: String, CodingKey {
        case routineID, stepIndex, skippedPhases, savedAt
    }

    init(
        routineID: UUID,
        stepIndex: Int,
        skippedPhases: [LoopPhase] = [],
        savedAt: Date = Date()
    ) {
        self.routineID = routineID
        self.stepIndex = stepIndex
        self.skippedPhases = skippedPhases
        self.savedAt = savedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        routineID = try container.decode(UUID.self, forKey: .routineID)
        stepIndex = max(0, try container.decodeIfPresent(Int.self, forKey: .stepIndex) ?? 0)
        skippedPhases = try container.decodeIfPresent([LoopPhase].self, forKey: .skippedPhases) ?? []
        savedAt = try container.decodeIfPresent(Date.self, forKey: .savedAt) ?? Date()
    }
}

/// How long a loop took, said the way the app talks: whole minutes, rounded,
/// never a stopwatch and never a target.
enum LoopDuration {

    /// Whole minutes, rounded to the nearest one and at least a minute — a
    /// loop that took forty seconds still took some time.
    static func minutes(_ duration: TimeInterval) -> Int {
        max(1, Int((duration / 60).rounded()))
    }

    /// The runner's quiet header, e.g. "12 min".
    static func elapsedText(_ interval: TimeInterval) -> String {
        guard interval >= 60 else { return "Just started" }
        return "\(minutes(interval)) min"
    }

    /// The finish screen's one calm line: "Closed in 24 minutes".
    static func closedText(_ duration: TimeInterval) -> String {
        let count = minutes(duration)
        return count == 1 ? "Closed in 1 minute" : "Closed in \(count) minutes"
    }

    /// A history row's quiet aside, e.g. "about 25 min".
    static func aboutText(_ duration: TimeInterval) -> String {
        "about \(minutes(duration)) min"
    }

    /// What a routine's card says once its times are known: "Usually about
    /// 25 min".
    static func typicalText(median duration: TimeInterval) -> String {
        "Usually about \(minutes(duration)) min"
    }
}

/// A gentle look at the last seven days. Never a score, never a comparison.
struct WeeklyRecap {

    struct RoutineTally: Identifiable {
        let routineID: UUID
        var name: String
        var symbolName: String
        var loops: Int
        var lastDone: Date

        var id: UUID { routineID }
    }

    let interval: DateInterval
    let loopsClosed: Int
    let routineTallies: [RoutineTally]
    let mostSkippedPhase: LoopPhase?
    let mostSkippedCount: Int

    var isEmpty: Bool { loopsClosed == 0 }
    var routinesHandled: Int { routineTallies.count }

    var rangeText: String {
        let start = interval.start
        let last = interval.end.addingTimeInterval(-1)
        let sameMonth = Calendar.current.isDate(start, equalTo: last, toGranularity: .month)
        let startText = start.formatted(.dateTime.month(.abbreviated).day())
        let lastText = sameMonth
            ? last.formatted(.dateTime.day())
            : last.formatted(.dateTime.month(.abbreviated).day())
        return "\(startText) – \(lastText)"
    }

    init(completions: [CompletionRecord], interval: DateInterval) {
        self.interval = interval

        let week = completions
            .filter { $0.finishedAt >= interval.start && $0.finishedAt < interval.end }
            .sorted { $0.finishedAt > $1.finishedAt }

        loopsClosed = week.count

        var tallies: [UUID: RoutineTally] = [:]
        var order: [UUID] = []
        var skipCounts: [LoopPhase: Int] = [:]

        for record in week {
            if var existing = tallies[record.routineID] {
                existing.loops += 1
                if record.finishedAt > existing.lastDone {
                    existing.lastDone = record.finishedAt
                    existing.name = record.routineName
                    existing.symbolName = record.symbolName
                }
                tallies[record.routineID] = existing
            } else {
                tallies[record.routineID] = RoutineTally(
                    routineID: record.routineID,
                    name: record.routineName,
                    symbolName: record.symbolName,
                    loops: 1,
                    lastDone: record.finishedAt
                )
                order.append(record.routineID)
            }

            for phase in record.skippedPhases {
                skipCounts[phase, default: 0] += 1
            }
        }

        routineTallies = order.compactMap { tallies[$0] }

        var top: (phase: LoopPhase, count: Int)?
        for phase in LoopPhase.allCases {
            let count = skipCounts[phase] ?? 0
            guard count > 0 else { continue }
            if top == nil || count > top!.count {
                top = (phase, count)
            }
        }
        mostSkippedPhase = top?.phase
        mostSkippedCount = top?.count ?? 0
    }
}

/// One routine's own record: the loops it has closed and the phases its steps
/// tend to go past. It belongs to the routine itself, so retiring the routine
/// changes nothing about it. A record, never a score.
struct RoutineRecord {

    struct PhaseTally: Identifiable {
        let phase: LoopPhase
        let count: Int

        var id: String { phase.rawValue }

        /// How often this phase goes by, said gently: most often, sometimes,
        /// or now and then.
        func wording(rank: Int) -> String {
            switch rank {
            case 0: return "\(phase.rawValue) steps get passed over most often"
            case 1: return "\(phase.rawValue) steps slip by sometimes"
            default: return "\(phase.rawValue) steps come up now and then"
            }
        }

        var countText: String {
            count == 1 ? "Passed over once" : "Passed over \(count) times"
        }
    }

    let routineID: UUID
    let name: String
    let symbolName: String
    let lastDone: Date?
    let thisMonth: Int
    let total: Int
    let phaseTallies: [PhaseTally]

    var hasRun: Bool { total > 0 }

    var thisMonthText: String {
        thisMonth == 1 ? "loop closed" : "loops closed"
    }

    var totalText: String {
        total == 1 ? "loop closed" : "loops closed"
    }
}

/// One month of closed loops, for the full history. A record, never a score.
struct HistoryMonth: Identifiable {

    let start: Date
    let records: [CompletionRecord]

    var id: Date { start }

    var title: String {
        start.formatted(.dateTime.month(.wide).year())
    }

    var countLabel: String {
        records.count == 1 ? "1 loop closed" : "\(records.count) loops closed"
    }
}

/// One line of the restock list. Routine-flagged lines carry the name of the
/// routine whose Restock step produced them; hand-added lines stand alone.
struct RestockItem: Identifiable, Equatable {
    let id: String
    var title: String
    var routineName: String?
    var routineSymbol: String?
    var isChecked: Bool
    var isManual: Bool
    /// True for a line a supply on the shelf put here by running low.
    var isFromSupply: Bool = false

    static func stepKey(routineID: UUID, stepID: UUID) -> String {
        "step-\(routineID.uuidString)-\(stepID.uuidString)"
    }

    static func manualKey(recordID: UUID) -> String {
        "manual-\(recordID.uuidString)"
    }

    static func supplyKey(supplyID: UUID) -> String {
        "supply-\(supplyID.uuidString)"
    }
}

/// What the user has done with a line: checked it off, or swiped it away.
/// Routine-flagged lines are remembered against the step that flagged them,
/// so a rename follows along and a deleted step takes its line with it.
struct RestockRecord: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var routineID: UUID?
    var stepID: UUID?
    var supplyID: UUID?
    var title: String = ""
    var isChecked: Bool = false
    var isDismissed: Bool = false
    var createdAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, routineID, stepID, supplyID, title, isChecked, isDismissed, createdAt
    }

    init(
        id: UUID = UUID(),
        routineID: UUID? = nil,
        stepID: UUID? = nil,
        supplyID: UUID? = nil,
        title: String = "",
        isChecked: Bool = false,
        isDismissed: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.routineID = routineID
        self.stepID = stepID
        self.title = title
        self.isChecked = isChecked
        self.isDismissed = isDismissed
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        routineID = try container.decodeIfPresent(UUID.self, forKey: .routineID)
        stepID = try container.decodeIfPresent(UUID.self, forKey: .stepID)
        supplyID = try container.decodeIfPresent(UUID.self, forKey: .supplyID)
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        isChecked = try container.decodeIfPresent(Bool.self, forKey: .isChecked) ?? false
        isDismissed = try container.decodeIfPresent(Bool.self, forKey: .isDismissed) ?? false
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

/// Something the house keeps on hand. Two states, no counts, no dates.
struct Supply: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var isRunningLow: Bool = false
    var addedAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, name, isRunningLow, addedAt
    }

    init(id: UUID = UUID(), name: String, isRunningLow: Bool = false, addedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.isRunningLow = isRunningLow
        self.addedAt = addedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decode(String.self, forKey: .name)
        isRunningLow = try container.decodeIfPresent(Bool.self, forKey: .isRunningLow) ?? false
        addedAt = try container.decodeIfPresent(Date.self, forKey: .addedAt) ?? Date()
    }

    var stateText: String {
        isRunningLow ? "Running low" : "In stock"
    }
}

enum SupplyShelf {
    /// The household basics the shelf starts out with.
    static let starter: [Supply] = [
        Supply(name: "Dish soap"),
        Supply(name: "Laundry detergent"),
        Supply(name: "Sponges"),
        Supply(name: "Bin liners"),
        Supply(name: "Paper towels")
    ]
}

/// The short set of household symbols a routine can wear.
enum RoutineSymbols {
    static let choices = [
        "washer", "fork.knife", "arrow.3.trianglepath", "bed.double",
        "house", "trash", "cart", "leaf", "lightbulb", "drop", "bolt", "bag"
    ]
}

enum RoutineLibrary {

    static let routines: [Routine] = [
        Routine(
            stub: "laundry",
            name: "Laundry",
            symbolName: "washer",
            tagline: "Wash to put-away, nothing stranded.",
            steps: [
                RoutineStep(title: "Check the hamper", detail: "Is a load actually waiting, or is this a guess?", phase: .notice),
                RoutineStep(title: "Sort one load", detail: "Lights, darks, or towels — just one, start to finish.", phase: .plan),
                RoutineStep(title: "Empty every pocket", detail: "Tissues, pens, receipts. Future you says thanks.", phase: .plan),
                RoutineStep(title: "Start the washer", detail: "Right cycle, right amount of detergent.", phase: .doStep),
                RoutineStep(title: "Set a timer", detail: "Wet clothes left sitting are where laundry goes to die.", phase: .doStep),
                RoutineStep(title: "Move clothes to the dryer or rack", detail: "The step everyone forgets. Not today.", phase: .reset, isForgotten: true),
                RoutineStep(title: "Clear the lint filter", detail: "Quick swipe while the dryer is empty.", phase: .reset),
                RoutineStep(title: "Leave the washer door open", detail: "Air it out so it doesn't go musty.", phase: .reset),
                RoutineStep(title: "Fold or hang the same day", detail: "A basket on the couch isn't done laundry.", phase: .doStep),
                RoutineStep(title: "Put everything away", detail: "Drawers closed, hangers spaced, no pile left.", phase: .reset),
                RoutineStep(title: "Restock detergent", detail: "Refill or add to the shopping list if it's low.", phase: .restock),
                RoutineStep(title: "Confirm the hamper is empty", detail: "Look once. That's the whole loop closed.", phase: .restock)
            ]
        ),
        Routine(
            stub: "kitchen-reset",
            name: "Kitchen Reset",
            symbolName: "fork.knife",
            tagline: "Counter clear, sink empty, ready for tomorrow.",
            steps: [
                RoutineStep(title: "Scan the counter and sink", detail: "What's out of place? Name it before moving it.", phase: .notice),
                RoutineStep(title: "Sort into three piles", detail: "Dishes, clutter, food. One decision each.", phase: .plan),
                RoutineStep(title: "Load or wash the dishes", detail: "Everything in the sink goes in or gets washed.", phase: .doStep),
                RoutineStep(title: "Clear the counters", detail: "Every item goes back to its home, even a rough one.", phase: .doStep),
                RoutineStep(title: "Wipe the counters and stovetop", detail: "One pass, top to bottom.", phase: .doStep),
                RoutineStep(title: "Wipe and dry the sink", detail: "A dry sink makes the whole kitchen feel reset.", phase: .doStep, isForgotten: true),
                RoutineStep(title: "Take out trash and recycling", detail: "Whatever collected while you worked.", phase: .reset),
                RoutineStep(title: "Swap the dish towel", detail: "Dry towel out, damp one to dry.", phase: .reset),
                RoutineStep(title: "Restock dish soap and sponges", detail: "Low? Refill now or add to the list.", phase: .restock),
                RoutineStep(title: "Sweep the crumbs", detail: "A quick pass around the counters is enough.", phase: .reset)
            ]
        ),
        Routine(
            stub: "recycling-run",
            name: "Recycling Run",
            symbolName: "arrow.3.trianglepath",
            tagline: "Bins emptied, rinsed, and back in place.",
            steps: [
                RoutineStep(title: "Gather bins from around the house", detail: "Bathrooms, bedrooms, the desk — everywhere paper hides.", phase: .notice),
                RoutineStep(title: "Quick-sort by material", detail: "Paper, plastic, glass, cardboard. Close enough counts.", phase: .plan),
                RoutineStep(title: "Flatten the cardboard", detail: "Boxes take ten times the space standing up.", phase: .doStep),
                RoutineStep(title: "Rinse anything food-smeared", detail: "One rinsed jar keeps the whole bin from smelling.", phase: .doStep),
                RoutineStep(title: "Carry the bins out", detail: "To the curb or the container. The actual point of the run.", phase: .doStep),
                RoutineStep(title: "Bring the empty bins back in", detail: "Bins left outside are tomorrow's annoyance.", phase: .reset, isForgotten: true),
                RoutineStep(title: "Wipe out the bins if needed", detail: "Only if something leaked. Usually a ten-second job.", phase: .reset),
                RoutineStep(title: "Line the bins with fresh bags", detail: "So the next run starts clean.", phase: .restock)
            ]
        ),
        Routine(
            stub: "bed-reset",
            name: "Bed Reset",
            symbolName: "bed.double",
            tagline: "Bed clear, room aired, tomorrow starts easier.",
            steps: [
                RoutineStep(title: "Look at the bed", detail: "What drifted onto it — clothes, mail, a laptop?", phase: .notice),
                RoutineStep(title: "Decide the depth", detail: "Quick tidy or full sheet change. Either counts.", phase: .plan),
                RoutineStep(title: "Clear everything off the bed", detail: "Each item goes to its home, not to a chair nearby.", phase: .doStep),
                RoutineStep(title: "Straighten sheets and duvet", detail: "Corners tucked or at least persuaded.", phase: .doStep),
                RoutineStep(title: "Reset the pillows", detail: "Fluffed, lined up, done.", phase: .doStep),
                RoutineStep(title: "Air the room", detail: "Open the curtains or a window for a few minutes.", phase: .reset, isForgotten: true),
                RoutineStep(title: "Check what needs washing next", detail: "Towels or sheets low on clean? Note it for laundry day.", phase: .restock)
            ]
        )
    ]
}

enum ReminderRepeat: String, CaseIterable, Codable, Identifiable {
    case once = "Once"
    case daily = "Daily"
    case weekly = "Weekly"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .once: return "calendar.badge.clock"
        case .daily: return "sun.max"
        case .weekly: return "calendar"
        }
    }

    var cadenceText: String {
        switch self {
        case .once: return "Once"
        case .daily: return "Every day"
        case .weekly: return "Every week"
        }
    }
}

struct RoutineReminder: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var routineID: UUID
    var routineName: String
    var hour: Int
    var minute: Int
    var repeatRule: ReminderRepeat
    var weekday: Int?
    var date: Date?
    var isEnabled: Bool = true
    /// The day the user gently waved this reminder past. Its day and time are
    /// left exactly as they were; it is only quiet until the next day.
    var skippedOn: Date?

    enum CodingKeys: String, CodingKey {
        case id, routineID, routineName, hour, minute, repeatRule, weekday, date, isEnabled, skippedOn
    }

    init(
        id: UUID = UUID(),
        routineID: UUID,
        routineName: String,
        hour: Int,
        minute: Int,
        repeatRule: ReminderRepeat,
        weekday: Int? = nil,
        date: Date? = nil,
        isEnabled: Bool = true,
        skippedOn: Date? = nil
    ) {
        self.id = id
        self.routineID = routineID
        self.routineName = routineName
        self.hour = hour
        self.minute = minute
        self.repeatRule = repeatRule
        self.weekday = weekday
        self.date = date
        self.isEnabled = isEnabled
        self.skippedOn = skippedOn
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        routineID = try container.decode(UUID.self, forKey: .routineID)
        routineName = try container.decode(String.self, forKey: .routineName)
        hour = try container.decode(Int.self, forKey: .hour)
        minute = try container.decode(Int.self, forKey: .minute)
        repeatRule = try container.decode(ReminderRepeat.self, forKey: .repeatRule)
        weekday = try container.decodeIfPresent(Int.self, forKey: .weekday)
        date = try container.decodeIfPresent(Date.self, forKey: .date)
        isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        skippedOn = try container.decodeIfPresent(Date.self, forKey: .skippedOn)
    }

    var timeText: String {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let time = Calendar.current.date(from: components) ?? Date()
        return time.formatted(date: .omitted, time: .shortened)
    }

    var weekdayText: String {
        let symbols = Calendar.current.weekdaySymbols
        let index = (weekday ?? 1) - 1
        return symbols.indices.contains(index) ? symbols[index] : "Sunday"
    }

    var scheduleText: String {
        switch repeatRule {
        case .daily:
            return timeText
        case .weekly:
            return "\(weekdayText) \(timeText)"
        case .once:
            guard let date else { return timeText }
            return "\(date.formatted(.dateTime.month(.abbreviated).day())), \(timeText)"
        }
    }

    var label: String {
        "\(routineName) — \(scheduleText)"
    }

    /// Whether this reminder falls on the given day. Repeats count on the
    /// days they repeat, which is how "due today" is decided for the offer.
    /// A reminder waved past for a day stays quiet until the next one.
    func isDue(on day: Date, calendar: Calendar = .current) -> Bool {
        guard isEnabled else { return false }
        guard !isSkipped(on: day, calendar: calendar) else { return false }

        switch repeatRule {
        case .daily:
            return true
        case .weekly:
            let today = calendar.component(.weekday, from: day)
            return (weekday ?? today) == today
        case .once:
            guard let date else { return false }
            return calendar.isDate(date, inSameDayAs: day)
        }
    }

    /// Whether this note has been waved past for the given day. Nothing about
    /// its day or time changes — it is only silent until tomorrow.
    func isSkipped(on day: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard isEnabled, let skippedOn else { return false }
        return calendar.isDate(skippedOn, inSameDayAs: day)
    }
}


/// The one quiet note about the restock list: a day, a time, nothing else.
/// It is only allowed to speak while there is still something to get.
struct ShoppingReminder: Codable, Equatable {
    var weekday: Int
    var hour: Int
    var minute: Int

    enum CodingKeys: String, CodingKey {
        case weekday, hour, minute
    }

    init(weekday: Int, hour: Int, minute: Int) {
        self.weekday = weekday
        self.hour = hour
        self.minute = minute
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        weekday = try container.decodeIfPresent(Int.self, forKey: .weekday) ?? 1
        hour = try container.decodeIfPresent(Int.self, forKey: .hour) ?? 10
        minute = try container.decodeIfPresent(Int.self, forKey: .minute) ?? 0
    }

    var weekdayText: String {
        let symbols = Calendar.current.weekdaySymbols
        let index = weekday - 1
        return symbols.indices.contains(index) ? symbols[index] : "Sunday"
    }

    var timeText: String {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let time = Calendar.current.date(from: components) ?? Date()
        return time.formatted(date: .omitted, time: .shortened)
    }

    var scheduleText: String {
        "Every \(weekdayText) at \(timeText)"
    }
}
