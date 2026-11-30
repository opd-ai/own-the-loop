//
//  Theme.swift
//  Untitled17
//

import SwiftUI

extension Color {
    static let cream = Color(red: 0.980, green: 0.957, blue: 0.914)
    static let ink = Color(red: 0.235, green: 0.196, blue: 0.165)
    static let inkSoft = Color(red: 0.235, green: 0.196, blue: 0.165).opacity(0.62)
    static let terra = Color(red: 0.780, green: 0.400, blue: 0.290)
    static let terraSoft = Color(red: 0.780, green: 0.400, blue: 0.290).opacity(0.12)
    static let card = Color(red: 1.0, green: 0.988, blue: 0.965)
    static let sage = Color(red: 0.42, green: 0.55, blue: 0.45)
}

extension LoopPhase {
    var tint: Color {
        switch self {
        case .notice: return .terra
        case .plan: return Color(red: 0.42, green: 0.55, blue: 0.45)
        case .doStep: return Color(red: 0.72, green: 0.52, blue: 0.24)
        case .reset: return Color(red: 0.36, green: 0.50, blue: 0.58)
        case .restock: return Color(red: 0.55, green: 0.40, blue: 0.55)
        }
    }
}

enum FriendlyDate {
    static func string(for date: Date) -> String {
        let calendar = Calendar.current
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDateInToday(date) {
            return "Today at \(time)"
        }
        if calendar.isDateInYesterday(date) {
            return "Yesterday at \(time)"
        }
        return date.formatted(date: .abbreviated, time: .shortened)
    }
}

/// Just the day something happened, said plainly: Today, Yesterday, or the
/// date itself — no clock, no counting of days.
enum FriendlyDay {
    static func string(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "Today"
        }
        if calendar.isDateInYesterday(date) {
            return "Yesterday"
        }
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: Date())
        return sameYear
            ? date.formatted(.dateTime.month(.abbreviated).day())
            : date.formatted(.dateTime.month(.abbreviated).day().year())
    }
}