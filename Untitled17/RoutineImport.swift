//
//  RoutineImport.swift
//  Untitled17
//
//  Reading a routine out of plain text someone sent — the same shape the share
//  action writes: a name, an optional tagline, then the phase names with their
//  steps.
//

import Foundation

/// A routine read out of a pasted message, before the user has agreed to keep
/// it. Nothing here is saved anywhere; the store only hears about it once the
/// user adds it.
struct PastedRoutine {

    struct PhaseCount: Identifiable {
        let phase: LoopPhase
        let count: Int

        var id: String { phase.rawValue }

        var countText: String {
            count == 1 ? "1 step" : "\(count) steps"
        }
    }

    let name: String
    let tagline: String
    let symbolName: String
    let steps: [RoutineStep]

    /// The phases this routine actually has steps in, in loop order.
    var phaseCounts: [PhaseCount] {
        LoopPhase.allCases.compactMap { phase in
            let count = steps.filter { $0.phase == phase }.count
            return count > 0 ? PhaseCount(phase: phase, count: count) : nil
        }
    }

    var forgottenCount: Int {
        steps.filter(\.isForgotten).count
    }

    /// A quiet line about the steps that usually get lost, or nothing at all.
    var forgottenText: String? {
        switch forgottenCount {
        case 0: return nil
        case 1: return "1 step often forgotten"
        default: return "\(forgottenCount) steps often forgotten"
        }
    }
}

/// Reads the plain-text shape the share action writes, and nothing else. Text
/// that does not hold a name and at least one step under a phase comes back
/// as nil, so the screen can explain the shape in its own quiet words instead
/// of throwing an error at whoever is pasting.
enum RoutineTextImport {

    static func parse(_ text: String) -> PastedRoutine? {
        var name: String?
        var tagline = ""
        var currentPhase: LoopPhase?
        /// Steps written above the first phase heading. They belong to the
        /// phase the text names first, because that is where the loop opens.
        var opening: [(title: String, forgotten: Bool)] = []
        var steps: [RoutineStep] = []

        func addStep(_ title: String, forgotten: Bool, phase: LoopPhase) {
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            steps.append(RoutineStep(title: trimmed, detail: "", phase: phase, isForgotten: forgotten))
        }

        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }

            if let heading = heading(in: line) {
                if currentPhase == nil {
                    for step in opening {
                        addStep(step.title, forgotten: step.forgotten, phase: heading.phase)
                    }
                    opening = []
                }
                currentPhase = heading.phase
                if !heading.remainder.isEmpty {
                    let step = forgetting(in: heading.remainder)
                    addStep(step.title, forgotten: step.forgotten, phase: heading.phase)
                }
                continue
            }

            if let drafted = stepText(in: line) {
                let step = forgetting(in: drafted)
                if let currentPhase {
                    addStep(step.title, forgotten: step.forgotten, phase: currentPhase)
                } else {
                    opening.append(step)
                }
                continue
            }

            // A plain line is the name first, then the tagline beside it.
            if name == nil {
                name = line
            } else if let currentPhase {
                // Under a phase heading a line without a dash is still a step.
                let step = forgetting(in: line)
                addStep(step.title, forgotten: step.forgotten, phase: currentPhase)
            } else if tagline.isEmpty {
                tagline = line
            }
        }

        guard let name, !steps.isEmpty else { return nil }

        return PastedRoutine(
            name: name,
            tagline: tagline,
            symbolName: symbolName(for: name),
            steps: steps
        )
    }

    // MARK: - Lines

    /// "Plan", "Plan:", "Plan steps" — and "Plan: fold the towels", where the
    /// heading and its first step share a line.
    private static func heading(in line: String) -> (phase: LoopPhase, remainder: String)? {
        let folded = line.lowercased()

        for phase in LoopPhase.allCases {
            let phaseName = phase.rawValue.lowercased()

            var bare = folded
            while bare.hasSuffix(":") {
                bare.removeLast()
            }
            bare = bare.trimmingCharacters(in: .whitespaces)

            if bare == phaseName || bare == "\(phaseName) step" || bare == "\(phaseName) steps" {
                return (phase, "")
            }

            if folded.hasPrefix("\(phaseName):") || folded.hasPrefix("\(phaseName)：") {
                let remainder = String(line.dropFirst(phaseName.count + 1))
                    .trimmingCharacters(in: .whitespaces)
                return (phase, remainder)
            }
        }

        return nil
    }

    /// A step line: anything that starts with a dash, a bullet, or a number.
    private static func stepText(in line: String) -> String? {
        for marker in ["-", "–", "—", "•", "*", "·"] where line.hasPrefix(marker) {
            let rest = String(line.dropFirst(marker.count)).trimmingCharacters(in: .whitespaces)
            return rest.isEmpty ? nil : rest
        }

        var rest = line[...]
        var digits = ""
        while let character = rest.first, character.isNumber {
            digits.append(character)
            rest = rest.dropFirst()
        }
        if !digits.isEmpty, let marker = rest.first, marker == "." || marker == ")" {
            let body = String(rest.dropFirst()).trimmingCharacters(in: .whitespaces)
            return body.isEmpty ? nil : body
        }

        return nil
    }

    /// Splits the note the share action adds to the steps a loop usually
    /// loses off the end of a step.
    private static func forgetting(in text: String) -> (title: String, forgotten: Bool) {
        let suffixes = [
            "— often forgotten",
            "– often forgotten",
            "- often forgotten",
            "(often forgotten)",
            "often forgotten"
        ]

        let folded = text.lowercased()
        for suffix in suffixes where folded.hasSuffix(suffix) {
            var title = String(text.dropLast(suffix.count)).trimmingCharacters(in: .whitespaces)
            while let last = title.last, "-—–.,;:".contains(last) {
                title = String(title.dropLast()).trimmingCharacters(in: .whitespaces)
            }
            return (title, true)
        }

        return (text, false)
    }

    /// The household symbol that suits the name, from the same short set the
    /// editor offers. Anything unfamiliar wears the house.
    static func symbolName(for name: String) -> String {
        let folded = name.lowercased()

        let hints: [(words: [String], symbol: String)] = [
            (["laundry", "wash"], "washer"),
            (["kitchen", "dish", "counter", "cook", "oven"], "fork.knife"),
            (["recycl", "bin", "trash", "rubbish"], "arrow.3.trianglepath"),
            (["bed", "sleep", "sheet", "duvet", "pillow"], "bed.double"),
            (["bath", "shower", "toilet", "sink"], "drop"),
            (["shop", "grocer", "restock", "supply", "pantry"], "cart"),
            (["garden", "plant", "water"], "leaf"),
            (["post", "mail", "paper", "bills"], "bag"),
            (["light", "lamp", "bulb"], "lightbulb"),
            (["clean", "tidy", "sweep", "dust", "vacuum", "room"], "house")
        ]

        for hint in hints where hint.words.contains(where: { folded.range(of: $0) != nil }) {
            return hint.symbol
        }

        return "house"
    }
}
