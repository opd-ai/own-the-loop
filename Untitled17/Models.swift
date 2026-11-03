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

    enum CodingKeys: String, CodingKey {
        case id, stub, name, symbolName, tagline, isBuiltIn, steps
    }

    init(id: UUID = UUID(), stub: String? = nil, name: String, symbolName: String, tagline: String, isBuiltIn: Bool = true, steps: [RoutineStep]) {
        self.id = id
        self.stub = stub
        self.name = name
        self.symbolName = symbolName
        self.tagline = tagline
        self.isBuiltIn = isBuiltIn
        self.steps = steps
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
    }
}

struct CompletionRecord: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var routineID: UUID
    var routineName: String
    var symbolName: String
    var finishedAt: Date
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