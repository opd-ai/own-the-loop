//
//  RestockShare.swift
//  Untitled17
//
//  The restock list written out plain, so whoever is shopping can read it.
//

import SwiftUI
import UIKit

/// The open lines of the restock list as plain text, one "- " line each.
/// Grouped by routine it keeps the same headings the list shows, with the
/// hand-added lines under "Added by hand"; flat it is simply one list.
/// Nothing but text — no links, no attachments, nothing to sign in to.
enum RestockShareText {

    /// Checked lines are already in the basket, so a list with nothing left
    /// to get has nothing to send.
    static func hasSomethingToSend(in items: [RestockItem]) -> Bool {
        !openItems(in: items).isEmpty
    }

    static func text(for items: [RestockItem], groupedByRoutine: Bool) -> String {
        let open = openItems(in: items)

        guard groupedByRoutine else {
            return open.map { line(for: $0) }.joined(separator: "\n")
        }

        var blocks: [Block] = []
        for item in open {
            let key = groupKey(for: item)
            if let index = blocks.firstIndex(where: { $0.key == key }) {
                blocks[index].lines.append(line(for: item))
            } else {
                blocks.append(Block(key: key, title: groupTitle(for: item), lines: [line(for: item)]))
            }
        }

        return blocks
            .map { ([$0.title] + $0.lines).joined(separator: "\n") }
            .joined(separator: "\n\n")
    }

    /// One heading of the grouped text and the lines under it.
    private struct Block {
        let key: String
        let title: String
        var lines: [String]
    }

    private static func openItems(in items: [RestockItem]) -> [RestockItem] {
        items.filter { !$0.isChecked && !title(of: $0).isEmpty }
    }

    private static func line(for item: RestockItem) -> String {
        "- \(title(of: item))"
    }

    private static func title(of item: RestockItem) -> String {
        item.title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Headings are told apart by kind, so a routine that happens to be named
    /// "Added by hand" still gets a heading of its own.
    private static func groupKey(for item: RestockItem) -> String {
        if item.isFromSupply { return "shelf" }
        if let routineName = item.routineName { return "routine-\(routineName)" }
        return "manual"
    }

    private static func groupTitle(for item: RestockItem) -> String {
        if item.isFromSupply { return "From your shelf" }
        if let routineName = item.routineName { return routineName }
        return "Added by hand"
    }
}

/// The system share sheet, holding the restock list's plain text as its one item.
struct RestockShareView: UIViewControllerRepresentable {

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
