//
//  RoutineEditorView.swift
//  Untitled17
//
//  Edit a routine's name, icon, and its complete step sequence.
//

import SwiftUI

struct RoutineEditorView: View {

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var draft: Routine
    @State private var editingStep: StepDraft?
    @State private var showResetConfirm = false

    init(routine: Routine) {
        _draft = State(initialValue: routine)
    }

    static let iconChoices = [
        "washer", "fork.knife", "arrow.3.trianglepath", "bed.double",
        "house", "trash", "cart", "leaf", "lightbulb", "drop", "bolt", "bag"
    ]

    var body: some View {
        Form {
            Section("Routine") {
                TextField("Routine name", text: $draft.name)
                iconPicker
            }

            Section {
                ForEach(draft.steps) { step in
                    Button {
                        editingStep = StepDraft(
                            index: draft.steps.firstIndex(where: { $0.id == step.id }),
                            step: step
                        )
                    } label: {
                        stepRow(step)
                    }
                    .foregroundStyle(Color.ink)
                }
                .onMove(perform: moveSteps)
                .onDelete(perform: deleteSteps)

                Button {
                    editingStep = StepDraft(index: nil, step: RoutineStep(title: "", detail: "", phase: .doStep))
                } label: {
                    Label("Add step", systemImage: "plus")
                        .foregroundStyle(Color.terra)
                }
            } header: {
                Text("Steps")
            } footer: {
                Text("Tap a step to edit it. Use Edit to drag steps into the order you actually do them.")
            }

            if draft.isBuiltIn {
                Section {
                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label("Reset to default", systemImage: "arrow.counterclockwise")
                    }
                } footer: {
                    Text("Restores this routine's original name, icon, and steps. Your completion history stays.")
                }
            }
        }
        .navigationTitle("Edit routine")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                EditButton()
                Button("Save") {
                    store.update(draft)
                    dismiss()
                }
                .disabled(trimmedName.isEmpty)
            }
        }
        .sheet(item: $editingStep) { item in
            StepEditView(
                initial: item.step,
                isNew: item.index == nil
            ) { saved in
                if let index = item.index, draft.steps.indices.contains(index) {
                    draft.steps[index] = saved
                } else {
                    draft.steps.append(saved)
                }
                editingStep = nil
            }
        }
        .confirmationDialog(
            "Reset to default?",
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button("Reset", role: .destructive) {
                store.resetToDefault(routineID: draft.id)
                if let updated = store.routine(withID: draft.id) {
                    draft = updated
                }
            }
            Button("Keep my edits", role: .cancel) {}
        }
    }

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var iconPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Self.iconChoices, id: \.self) { symbol in
                    Button {
                        draft.symbolName = symbol
                    } label: {
                        Image(systemName: symbol)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(draft.symbolName == symbol ? Color.white : Color.terra)
                            .frame(width: 44, height: 44)
                            .background(
                                draft.symbolName == symbol ? Color.terra : Color.terraSoft,
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func stepRow(_ step: RoutineStep) -> some View {
        HStack(spacing: 10) {
            Image(systemName: step.phase.symbolName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(step.phase.tint)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(step.title.isEmpty ? "Untitled step" : step.title)
                    .font(.subheadline.weight(.medium))
                Text(step.phase.rawValue)
                    .font(.caption2)
                    .foregroundStyle(Color.inkSoft)
            }

            Spacer()

            if step.isForgotten {
                Text("Often forgotten")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.terra)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.terraSoft, in: Capsule())
            }
        }
        .padding(.vertical, 2)
    }

    private func moveSteps(from offsets: IndexSet, to destination: Int) {
        draft.steps.move(fromOffsets: offsets, toOffset: destination)
    }

    private func deleteSteps(at offsets: IndexSet) {
        draft.steps.remove(atOffsets: offsets)
    }
}

struct StepDraft: Identifiable {
    let id = UUID()
    let index: Int?
    let step: RoutineStep
}

private struct StepEditView: View {

    let initial: RoutineStep
    let isNew: Bool
    let onSave: (RoutineStep) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var detail: String
    @State private var phase: LoopPhase
    @State private var isForgotten: Bool

    init(initial: RoutineStep, isNew: Bool, onSave: @escaping (RoutineStep) -> Void) {
        self.initial = initial
        self.isNew = isNew
        self.onSave = onSave
        _title = State(initialValue: initial.title)
        _detail = State(initialValue: initial.detail)
        _phase = State(initialValue: initial.phase)
        _isForgotten = State(initialValue: initial.isForgotten)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Step") {
                    TextField("What needs doing", text: $title)
                    TextField("A short, kind note", text: $detail, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Loop phase") {
                    Picker("Phase", selection: $phase) {
                        ForEach(LoopPhase.allCases) { phase in
                            Text(phase.rawValue).tag(phase)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Toggle(isOn: $isForgotten) {
                        Label("Forgotten step", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(Color.ink)
                    }
                } footer: {
                    Text("Forgotten steps are the ones that usually get skipped — moving the wet laundry, drying the sink, bringing bins back in. They get a small tag so they're hard to miss.")
                }
            }
            .navigationTitle(isNew ? "Add step" : "Edit step")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save step") {
                        onSave(RoutineStep(
                            id: initial.id,
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            detail: detail.trimmingCharacters(in: .whitespacesAndNewlines),
                            phase: phase,
                            isForgotten: isForgotten
                        ))
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}