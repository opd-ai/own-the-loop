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
    @Environment(\.scenePhase) private var scenePhase
    @State private var index = 0
    @State private var finished = false
    @State private var skippedPhases: [LoopPhase] = []
    @State private var showQuitConfirm = false
    @State private var showReminders = false
    /// The map of the whole loop, opened from the header to look ahead.
    @State private var showStepMap = false
    /// When this loop was started, kept so the header can say how long it has
    /// been going — a quiet clock, never a countdown.
    @State private var startedAt = Date()
    @State private var finishedDuration: TimeInterval?
    /// The steps this run is walking. A step written down along the way goes
    /// into the routine itself for next time, never into the loop in progress.
    @State private var steps: [RoutineStep]
    /// How far this run's steps sit from the routine's own list, once a step
    /// was tucked in behind the place the user had reached.
    @State private var stepOffset = 0
    /// The short form for a step noticed while running.
    @State private var showAddStep = false
    /// The quiet word that follows a step being written down.
    @State private var addedForNextTime = false

    /// Opens the runner where the user left it: on the step they had reached,
    /// with the steps already ticked still ticked. A routine with nothing
    /// half-finished starts at its first step.
    init(routine: Routine) {
        self.routine = routine
        let progress = RoutineStore.shared.progress(for: routine.id)
        _index = State(initialValue: progress?.stepIndex ?? 0)
        _skippedPhases = State(initialValue: progress?.skippedPhases ?? [])
        _steps = State(initialValue: routine.steps)
    }

    private var stepCount: Int { steps.count }
    private var currentStep: RoutineStep? {
        steps.indices.contains(index) ? steps[index] : nil
    }

    /// The loop as this run is walking it, so a look ahead shows exactly the
    /// steps the runner will reach.
    private var loopRoutine: Routine {
        var copy = routine
        copy.steps = steps
        return copy
    }

    var body: some View {
        ZStack {
            Color.cream.ignoresSafeArea()

            if finished {
                CompletionView(
                    routine: routine,
                    duration: finishedDuration,
                    onDone: { dismiss() }
                )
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
        .sheet(isPresented: $showReminders) {
            RemindersView(routine: routine)
        }
        .sheet(isPresented: $showAddStep) {
            AddStepSheet(defaultPhase: currentStep?.phase ?? .notice) { step in
                writeDown(step)
                showAddStep = false
            }
        }
        // Stepping away — from the app or from the runner — keeps the place
        // the user had reached, so it can be offered back on home.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                rememberPlace()
            }
        }
        .onDisappear {
            rememberPlace()
        }
    }

    private var runnerContent: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)

            progressHeader

            RemindersSectionRow(routine: routine) {
                showReminders = true
            }
            .padding(.bottom, 16)

            if let step = currentStep {
                StepCard(
                    step: step,
                    stepNumber: index + 1,
                    isOnRestockList: isOnRestockList(step),
                    onToggleRestock: { toggleRestock(step) }
                )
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
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Step \(index + 1) of \(stepCount)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.inkSoft)
                    elapsedClock
                }
                Spacer()
                Image(systemName: routine.symbolName)
                    .foregroundStyle(Color.terra)
            }
            ProgressView(value: Double(index), total: Double(stepCount))
                .tint(Color.terra)

            if !steps.isEmpty {
                seeAllStepsLink
            }
        }
        .padding(.bottom, 28)
    }

    /// The one quiet way to look at the whole loop before getting into it.
    private var seeAllStepsLink: some View {
        Button {
            showStepMap = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "eye")
                    .font(.system(size: 10, weight: .semibold))
                Text("See all steps")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(Color.terra.opacity(0.9))
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("See all steps in \(routine.name)")
        .sheet(isPresented: $showStepMap) {
            RoutineMapView(routine: loopRoutine, currentIndex: index) { chosen in
                withAnimation { index = chosen }
            }
        }
    }

    /// How long this loop has been going, said quietly. It only ever counts up
    /// and never asks anything of anyone.
    private var elapsedClock: some View {
        TimelineView(.periodic(from: startedAt, by: 20)) { context in
            let elapsed = context.date.timeIntervalSince(startedAt)
            HStack(spacing: 5) {
                Image(systemName: "clock")
                    .font(.system(size: 9, weight: .semibold))
                Text(LoopDuration.elapsedText(elapsed))
                    .font(.caption2)
            }
            .foregroundStyle(Color.inkSoft.opacity(0.8))
            .accessibilityLabel("Time so far: \(LoopDuration.elapsedText(elapsed))")
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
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

            if currentStep != nil {
                HStack(spacing: 10) {
                    Button {
                        skipCurrentStep()
                    } label: {
                        Text("Skip this one")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Color.inkSoft)
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                    }
                    .buttonStyle(.plain)

                    if addedForNextTime {
                        HStack(spacing: 5) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Added for next time.")
                                .font(.footnote.weight(.medium))
                        }
                        .foregroundStyle(Color.sage)
                        .frame(maxWidth: .infinity)
                        .frame(height: 30)
                        .transition(.opacity)
                        .accessibilityLabel("Added for next time")
                        .task {
                            try? await Task.sleep(nanoseconds: 4_000_000_000)
                            withAnimation(.easeInOut(duration: 0.3)) {
                                addedForNextTime = false
                            }
                        }
                    } else {
                        Button {
                            showAddStep = true
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "plus")
                                    .font(.system(size: 10, weight: .semibold))
                                Text("Add a step")
                                    .font(.footnote.weight(.medium))
                            }
                            .foregroundStyle(Color.inkSoft.opacity(0.9))
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Saves a step you noticed for the next time you run this loop")
                    }
                }
            }
        }
        .padding(.bottom, 8)
    }

    /// Writes a step noticed while running into the routine itself, at the end
    /// of its phase. This loop keeps walking the steps it started with, so the
    /// user stays exactly where they were, and nothing is written into the
    /// history.
    private func writeDown(_ step: RoutineStep) {
        guard let insertAt = store.addStep(step, to: routine.id) else { return }

        // A step tucked in behind the place the user had reached moves the
        // same step of the routine one further along, so picking the loop up
        // later lands on the step they were actually on.
        if insertAt <= index + stepOffset {
            stepOffset += 1
        }

        withAnimation(.easeInOut(duration: 0.25)) {
            addedForNextTime = true
        }
    }

    private func skipCurrentStep() {
        guard let step = currentStep else { return }
        skippedPhases.append(step.phase)
        advance()
    }

    /// Whether the restock list already holds the line this step contributes.
    private func isOnRestockList(_ step: RoutineStep) -> Bool {
        guard step.phase == .restock else { return false }
        return store.isRestockStepListed(routineID: routine.id, stepID: step.id)
    }

    /// Notes a low supply the moment it is seen: the step's own line goes on
    /// the restock list, or comes off it again if it is already there. The
    /// runner stays exactly where it is.
    private func toggleRestock(_ step: RoutineStep) {
        let listed = isOnRestockList(step)
        withAnimation(.easeInOut(duration: 0.22)) {
            store.setRestockStep(step, in: routine, listed: !listed)
        }
    }

    private func advance() {
        if index == stepCount - 1 {
            let duration = Date().timeIntervalSince(startedAt)
            finishedDuration = duration
            store.recordCompletion(for: routine, skippedPhases: skippedPhases, duration: duration)
            withAnimation { finished = true }
        } else {
            withAnimation { index += 1 }
        }
    }

    /// Keeps the place the user had reached so home can offer the loop back,
    /// or lets it go when the loop was closed. A loop left half-finished is
    /// never written into the history.
    private func rememberPlace() {
        if finished {
            store.clearLoopProgress(for: routine.id)
        } else {
            store.saveLoopProgress(
                for: routine,
                stepIndex: index + stepOffset,
                skippedPhases: skippedPhases
            )
        }
    }
}

private struct StepCard: View {

    let step: RoutineStep
    let stepNumber: Int
    /// True while this step's line is somewhere on the restock list.
    var isOnRestockList: Bool = false
    var onToggleRestock: () -> Void = {}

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

            if !step.detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(step.detail)
                    .font(.body)
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if step.phase == .restock {
                restockButton
                    .padding(.top, 2)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(24)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 4)
        .padding(.vertical, 10)
    }

    /// The one quiet thing a Restock step carries: the same line the list
    /// gathers for it, put there or taken off again from here.
    private var restockButton: some View {
        Button(action: onToggleRestock) {
            HStack(spacing: 7) {
                Image(systemName: isOnRestockList ? "checkmark.circle.fill" : "cart.badge.plus")
                    .font(.footnote.weight(.semibold))
                Text(isOnRestockList ? "On the list." : "Add to the restock list")
                    .font(.footnote.weight(.semibold))
            }
            .foregroundStyle(isOnRestockList ? Color.terra : Color.inkSoft)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                isOnRestockList ? Color.terraSoft : Color.cream,
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        isOnRestockList ? Color.terra.opacity(0.35) : Color.inkSoft.opacity(0.22),
                        lineWidth: 1
                    )
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isOnRestockList ? "Take \(step.title) off the restock list" : "Add \(step.title) to the restock list")
    }
}

private struct CompletionView: View {

    let routine: Routine
    /// How long the loop took, said plainly under the completion message.
    var duration: TimeInterval? = nil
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

            if let duration {
                Text(LoopDuration.closedText(duration))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.inkSoft.opacity(0.85))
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

/// A step noticed in the middle of a loop, written down while it is fresh:
/// what needs doing, an optional note, and the phase it belongs to. It is
/// kept in the routine for next time, never in the loop being run.
private struct AddStepSheet: View {

    let onSave: (RoutineStep) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var detail = ""
    @State private var phase: LoopPhase

    init(defaultPhase: LoopPhase, onSave: @escaping (RoutineStep) -> Void) {
        self.onSave = onSave
        _phase = State(initialValue: defaultPhase)
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Step") {
                    TextField("What needs doing", text: $title)
                    TextField("A short, kind note", text: $detail, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    Picker("Phase", selection: $phase) {
                        ForEach(LoopPhase.allCases) { phase in
                            Text(phase.rawValue).tag(phase)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Loop phase")
                } footer: {
                    Text("It sits at the end of its phase, ready the next time you run this loop. This loop carries on as it is.")
                }
            }
            .navigationTitle("Add a step")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add step") {
                        onSave(RoutineStep(
                            title: trimmedTitle,
                            detail: detail.trimmingCharacters(in: .whitespacesAndNewlines),
                            phase: phase
                        ))
                    }
                    .disabled(trimmedTitle.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
