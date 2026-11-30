//
//  TodayLoopCard.swift
//  Untitled17
//
//  One calm offer at the top of home: a single loop to run when you're ready.
//

import SwiftUI

struct TodayLoopCard: View {

    let suggestion: Routine
    let reminder: RoutineReminder?
    let canShowAnother: Bool
    let onShowAnother: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            NavigationLink(value: HomeRoute.run(suggestion.id)) {
                VStack(alignment: .leading, spacing: 14) {
                    eyebrow
                    heading

                    if let reminder {
                        reminderNote(reminder)
                    }

                    offerRow
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if canShowAnother {
                Divider()
                    .padding(.horizontal, 18)
                otherButton
            }
        }
        .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color.terra.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: Color.ink.opacity(0.06), radius: 10, y: 4)
    }

    private var eyebrow: some View {
        HStack(spacing: 6) {
            Image(systemName: "location.north.line")
                .font(.caption2.weight(.bold))
            Text("Today's loop")
                .font(.caption2.weight(.bold))
                .kerning(0.6)
                .textCase(.uppercase)
        }
        .foregroundStyle(Color.inkSoft)
    }

    private var heading: some View {
        HStack(spacing: 13) {
            Image(systemName: suggestion.symbolName)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Color.terra)
                .frame(width: 46, height: 46)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 3) {
                Text(suggestion.name)
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Color.ink)

                if !suggestion.tagline.isEmpty {
                    Text(suggestion.tagline)
                        .font(.caption)
                        .foregroundStyle(Color.inkSoft)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
    }

    private func reminderNote(_ reminder: RoutineReminder) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "bell")
                .font(.caption2.weight(.semibold))
            Text("Reminder today at \(reminder.timeText)")
                .font(.caption2.weight(.medium))
        }
        .foregroundStyle(Color.inkSoft)
    }

    private var offerRow: some View {
        HStack(spacing: 8) {
            Text("This one's ready when you are.")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.terra)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.terra.opacity(0.6))
        }
    }

    private var otherButton: some View {
        Button(action: onShowAnother) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.caption2.weight(.semibold))
                Text("Show me another")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(Color.inkSoft)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
