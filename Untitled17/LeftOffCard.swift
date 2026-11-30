//
//  LeftOffCard.swift
//  Untitled17
//
//  One unfinished loop offered back, quietly, above the library.
//

import SwiftUI

struct LeftOffCard: View {

    let routine: Routine
    /// The step the runner was on, counted from zero.
    let stepIndex: Int
    /// When the user stepped away from it.
    let leftAt: Date
    let onNotNow: () -> Void

    private var step: RoutineStep? {
        guard !routine.steps.isEmpty else { return nil }
        let safeIndex = min(max(0, stepIndex), routine.steps.count - 1)
        return routine.steps[safeIndex]
    }

    private var stepNumber: Int {
        min(max(0, stepIndex) + 1, max(1, routine.steps.count))
    }

    var body: some View {
        VStack(spacing: 0) {
            NavigationLink(value: HomeRoute.run(routine.id)) {
                VStack(alignment: .leading, spacing: 14) {
                    eyebrow
                    heading
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Pick up \(routine.name) at step \(stepNumber)")

            Divider()
                .padding(.horizontal, 18)

            footer
        }
        .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color.inkSoft.opacity(0.14), lineWidth: 1)
        )
        .shadow(color: Color.ink.opacity(0.05), radius: 8, y: 3)
    }

    private var eyebrow: some View {
        HStack(spacing: 6) {
            Image(systemName: "bookmark")
                .font(.caption2.weight(.bold))
            Text("Where you left off")
                .font(.caption2.weight(.bold))
                .kerning(0.6)
                .textCase(.uppercase)
        }
        .foregroundStyle(Color.inkSoft)
    }

    private var heading: some View {
        HStack(spacing: 13) {
            Image(systemName: routine.symbolName)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color.terra)
                .frame(width: 42, height: 42)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 5) {
                Text(routine.name)
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Color.ink)

                HStack(spacing: 7) {
                    Text("Step \(stepNumber) of \(routine.steps.count)")
                        .font(.caption)
                        .foregroundStyle(Color.inkSoft)

                    if let step {
                        phasePill(step.phase)
                    }
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.inkSoft.opacity(0.5))
        }
    }

    private func phasePill(_ phase: LoopPhase) -> some View {
        HStack(spacing: 4) {
            Image(systemName: phase.symbolName)
                .font(.system(size: 9, weight: .semibold))
            Text(phase.rawValue)
                .font(.caption2.weight(.semibold))
        }
        .foregroundStyle(phase.tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(phase.tint.opacity(0.10), in: Capsule())
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Text(FriendlyDay.string(for: leftAt))
                .font(.caption2)
                .foregroundStyle(Color.inkSoft)

            Spacer(minLength: 0)

            Button(action: onNotNow) {
                Text("Not now")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.inkSoft)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.inkSoft.opacity(0.08), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Not now, put this loop away")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }
}
