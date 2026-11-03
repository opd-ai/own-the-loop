//
//  RoutineRunnerView.swift
//  Untitled17
//
//  Step-by-step runner with a "done means done" finish state.
//

import SwiftUI

struct RoutineRunnerView: View {

    let routine: Routine

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var finished = false
    @State private var showQuitConfirm = false

    private var stepCount: Int { routine.steps.count }
    private var currentStep: RoutineStep? {
        routine.steps.indices.contains(index) ? routine.steps[index] : nil
    }

    var body: some View {
        ZStack {
            Color.cream.ignoresSafeArea()

            if finished {
                CompletionView(routine: routine, onDone: { dismiss() })
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                runnerContent
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: finished)
        .navigationTitle(routine.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Quit") { showQuitConfirm = true }
                    .foregroundStyle(Color.inkSoft)
            }
        }
        .confirmationDialog(
            "Leave without finishing?",
            isPresented: $showQuitConfirm,
            titleVisibility: .visible
        ) {
            Button("Leave for now", role: .destructive) { dismiss() }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("The loop only counts when it's finished. You can pick up where you left off anytime.")
        }
    }

    private var runnerContent: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)

            progressHeader

            if let step = currentStep {
                StepCard(step: step, stepNumber: index + 1)
                    .id(step.id)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
            }

            Spacer(minLength: 12)

            controls
        }
        .padding(.horizontal, 24)
        .animation(.spring(duration: 0.4), value: index)
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Step \(index + 1) of \(stepCount)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.inkSoft)
                Spacer()
                Image(systemName: routine.symbolName)
                    .foregroundStyle(Color.terra)
            }
            ProgressView(value: Double(index), total: Double(stepCount))
                .tint(Color.terra)
        }
        .padding(.bottom, 28)
    }

    private var controls: some View {
        HStack(spacing: 12) {
            if index > 0 {
                Button {
                    withAnimation { index -= 1 }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.ink)
                        .frame(width: 52, height: 52)
                        .background(Color.card, in: Circle())
                }
            }

            Button {
                advance()
            } label: {
                Text(index == stepCount - 1 ? "Finish the loop" : "Done with this step")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.terra, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .padding(.bottom, 8)
    }

    private func advance() {
        if index == stepCount - 1 {
            store.recordCompletion(for: routine)
            withAnimation { finished = true }
        } else {
            withAnimation { index += 1 }
        }
    }
}

private struct StepCard: View {

    let step: RoutineStep
    let stepNumber: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: step.phase.symbolName)
                        .font(.caption.weight(.semibold))
                    Text(step.phase.rawValue.uppercased())
                        .font(.caption.weight(.bold))
                        .kerning(0.5)
                }
                .foregroundStyle(step.phase.tint)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(step.phase.tint.opacity(0.10), in: Capsule())

                if step.isForgotten {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.caption2.weight(.semibold))
                        Text("Often forgotten")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(Color.terra)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.terraSoft, in: Capsule())
                }
            }

            Text(step.title)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)

            Text(step.detail)
                .font(.body)
                .foregroundStyle(Color.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(24)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 4)
        .padding(.vertical, 10)
    }
}

private struct CompletionView: View {

    let routine: Routine
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.terraSoft)
                    .frame(width: 132, height: 132)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 72, weight: .light))
                    .foregroundStyle(Color.terra)
            }

            VStack(spacing: 8) {
                Text("Done means done.")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.ink)
                Text("You closed the whole loop on \(routine.name).")
                    .font(.body)
                    .foregroundStyle(Color.inkSoft)
                    .multilineTextAlignment(.center)
            }

            Text("Notice · Plan · Do · Reset · Restock — all handled.")
                .font(.caption)
                .foregroundStyle(Color.terra)
                .multilineTextAlignment(.center)

            Spacer()

            Button(action: onDone) {
                Text("Back to home")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.terra, in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
    }
}