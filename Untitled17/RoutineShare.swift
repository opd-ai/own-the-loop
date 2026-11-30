//
//  RoutineShare.swift
//  Untitled17
//
//  A routine written out plain, so it can be sent to someone in the house.
//

import SwiftUI
import UIKit

/// One routine as a plain list anyone can read: its name, its tagline, then
/// every step in loop order under its phase heading. Nothing but text — no
/// images, no links, nothing to sign in to.
enum RoutineShareText {

    static func text(for routine: Routine) -> String {
        var blocks: [String] = [header(for: routine)]

        for phase in LoopPhase.allCases {
            let lines = routine.steps
                .filter { $0.phase == phase }
                .compactMap { line(for: $0) }

            guard !lines.isEmpty else { continue }
            blocks.append(([phase.rawValue] + lines).joined(separator: "\n"))
        }

        return blocks.joined(separator: "\n\n")
    }

    private static func header(for routine: Routine) -> String {
        let tagline = routine.tagline.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = routine.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return tagline.isEmpty ? name : "\(name)\n\(tagline)"
    }

    /// One step, one line. The steps the loop usually loses carry a quiet note
    /// so whoever reads it knows which ones matter at the end.
    private static func line(for step: RoutineStep) -> String? {
        let title = step.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }
        return step.isForgotten ? "- \(title) — often forgotten" : "- \(title)"
    }
}

/// The system share sheet, holding the routine's plain text as its one item.
struct RoutineShareView: UIViewControllerRepresentable {

    let text: String
    /// Called once the user has shared or let the sheet go, so the sheet it
    /// was opened in can close behind it.
    var onFinish: () -> Void = {}

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in
            DispatchQueue.main.async {
                onFinish()
            }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
