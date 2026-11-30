//
//  RoutineMapView.swift
//  Untitled17
//
//  The whole loop, mapped before you start: every step under its phase
//  heading, with the place the runner has reached marked. A look ahead,
//  never a place to work from.
//

import SwiftUI

struct RoutineMapView: View {

    let routine: Routine
    /// The step the runner is on, counted from zero.
    let currentIndex: Int
    /// Moves the runner to the chosen step. Nothing is ticked from here.
    let onSelect: (Int) -> Void

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                routineCard

                if routine.steps.isEmpty {
                    emptyNote
                } else {
                    ForEach(phasesWithSteps) { phase in
                        phaseCard(phase)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .background(Color.cream.ignoresSafeArea())
        .scrollBounceBehavior(.basedOnSize)
        .presentationDragIndicator(.hidden)
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 44, height: 44)
                    .background(Color.card, in: Circle())
                    .shadow(color: Color.ink.opacity(0.06), radius: 6, y: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close the step map")

            Text("Before you start")
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.bottom, 2)
    }

    // MARK: - The routine

    private var routineCard: some View {
        HStack(spacing: 16) {
            Image(systemName: routine.symbolName)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(Color.white)
                .frame(width: 58, height: 58)
                .background(Color.terra, in: RoundedRectangle(cornerRadius: 15))

            VStack(alignment: .leading, spacing: 3) {
                Text(routine.name)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(Color.ink)

                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 4)
    }

    /// "All 12 steps · about 25 min" — the time only once the routine's own
    /// loops have been timed, never a guess.
    private var subtitle: String {
        let countText = routine.steps.count == 1
            ? "1 step"
            : "All \(routine.steps.count) steps"

        guard let typical = store.typicalDuration(for: routine.id) else {
            return countText
        }
        return "\(countText) · \(LoopDuration.aboutText(typical))"
    }

    private var emptyNote: some View {
        Text("This routine has no steps yet — nothing to look ahead to.")
            .font(.subheadline)
            .foregroundStyle(Color.inkSoft)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.vertical, 28)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
    }

    // MARK: - The loop, phase by phase

    /// Every phase that holds at least one step, in loop order.
    private var phasesWithSteps: [LoopPhase] {
        LoopPhase.allCases.filter { !mappedSteps(in: $0).isEmpty }
    }

    /// The phase's steps, kept in the order the loop runs them. Each carries
    /// its place in the loop so the map numbers match the runner.
    private func mappedSteps(in phase: LoopPhase) -> [MappedStep] {
        routine.steps.enumerated().compactMap { offset, step in
            step.phase == phase ? MappedStep(index: offset, step: step) : nil
        }
    }

    private func phaseCard(_ phase: LoopPhase) -> some View {
        let steps = mappedSteps(in: phase)

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: phase.symbolName)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(phase.tint)
                    .frame(width: 42, height: 42)
                    .background(phase.tint.opacity(0.12), in: Circle())

                Text(phase.rawValue.uppercased())
                    .font(.caption.weight(.bold))
                    .kerning(1.0)
                    .foregroundStyle(phase.tint)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            ForEach(steps) { mapped in
                stepRow(mapped)
                if mapped.id != steps.last?.id {
                    Divider()
                        .padding(.leading, 52)
                        .padding(.trailing, 16)
                }
            }
        }
        .padding(.bottom, 4)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 4)
    }

    private func stepRow(_ mapped: MappedStep) -> some View {
        let isCurrent = mapped.index == currentIndex

        return Button {
            onSelect(mapped.index)
            dismiss()
        } label: {
            HStack(alignment: .center, spacing: 12) {
                if isCurrent {
                    Circle()
                        .fill(Color.terra)
                        .frame(width: 9, height: 9)
                        .frame(width: 26)
                } else {
                    Text("\(mapped.index + 1)")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.inkSoft.opacity(0.85))
                        .frame(width: 26)
                }

                Text(mapped.step.title)
                    .font(.subheadline)
                    .foregroundStyle(isCurrent ? Color.ink : Color.ink.opacity(0.85))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 8)

                if isCurrent || mapped.step.isForgotten {
                    VStack(alignment: .trailing, spacing: 4) {
                        if isCurrent {
                            Text("You're here")
                                .font(.caption)
                                .foregroundStyle(Color.inkSoft)
                        }
                        if mapped.step.isForgotten {
                            forgottenTag
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel(for: mapped, isCurrent: isCurrent))
    }

    private var forgottenTag: some View {
        Text("Often forgotten")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(Color.terra)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Color.terraSoft, in: Capsule())
    }

    private func accessibilityLabel(for mapped: MappedStep, isCurrent: Bool) -> String {
        var parts = ["Step \(mapped.index + 1)", mapped.step.title, mapped.step.phase.rawValue]
        if mapped.step.isForgotten { parts.append("Often forgotten") }
        if isCurrent { parts.append("You're here") }
        return parts.joined(separator: ", ")
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 12) {
            Text("Just a look ahead — nothing to tick here.")
                .font(.caption)
                .foregroundStyle(Color.inkSoft)
                .multilineTextAlignment(.center)

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(Color.terra, in: RoundedRectangle(cornerRadius: 27))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close the step map")
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(Color.cream)
    }
}

/// One step of the map: the step itself, and where it sits in the loop.
private struct MappedStep: Identifiable {
    let index: Int
    let step: RoutineStep

    var id: UUID { step.id }
}

#Preview {
    RoutineMapView(
        routine: RoutineLibrary.routines[0],
        currentIndex: 5,
        onSelect: { _ in }
    )
}
