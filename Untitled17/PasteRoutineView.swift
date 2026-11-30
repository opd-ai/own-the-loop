//
//  PasteRoutineView.swift
//  Untitled17
//
//  Bring a routine in from a message: paste it, see what was understood, then
//  add it as one of your own.
//

import SwiftUI

struct PasteRoutineView: View {

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @FocusState private var editorFocused: Bool

    /// What the pasted text was understood to be. Nothing exists until the
    /// user adds it.
    private var pasted: PastedRoutine? {
        RoutineTextImport.parse(text)
    }

    private var hasText: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            Color.cream.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    eyebrowRow
                    intro
                    pasteCard
                    preview
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom) { bottomBar }
        .presentationDragIndicator(.hidden)
    }

    private var eyebrowRow: some View {
        HStack {
            Text("PASTE A ROUTINE")
                .font(.caption2.weight(.bold))
                .kerning(1.1)
                .foregroundStyle(Color.inkSoft)

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 40, height: 40)
                    .background(Color.card, in: Circle())
                    .shadow(color: Color.ink.opacity(0.06), radius: 6, y: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .padding(.top, 4)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Bring in a routine")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)

            Text("Paste the text of a routine someone sent you. It becomes yours to edit.")
                .font(.subheadline)
                .foregroundStyle(Color.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var pasteCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Paste it here")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSoft.opacity(0.6))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 14)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $text)
                    .font(.subheadline)
                    .foregroundStyle(Color.ink)
                    .tint(Color.terra)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 178)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 6)
                    .focused($editorFocused)
                    .accessibilityLabel("The routine you were sent")
            }
            .background(Color.cream.opacity(0.55), in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.ink.opacity(0.10), lineWidth: 1)
            )

            Text("A name, then each step under Plan, Do, Reset and the rest.")
                .font(.caption)
                .foregroundStyle(Color.inkSoft)
                .padding(.horizontal, 2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 3)
    }

    /// What was understood, or a quiet note on the shape when nothing was.
    /// Never an error — nothing has gone wrong; the text just needs a name
    /// and a phase or two.
    @ViewBuilder
    private var preview: some View {
        if let pasted {
            VStack(alignment: .leading, spacing: 10) {
                Text("HERE’S WHAT I FOUND")
                    .font(.caption2.weight(.bold))
                    .kerning(1.1)
                    .foregroundStyle(Color.inkSoft)

                previewCard(for: pasted)
            }
            .transition(.opacity)
        } else if hasText {
            VStack(alignment: .leading, spacing: 6) {
                Text("Nothing to bring in yet")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)

                Text("A name on the first line, then a phase like Notice, Plan or Do, with each step on a line of its own starting with a dash.")
                    .font(.caption)
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Color.card.opacity(0.7), in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private func previewCard(for pasted: PastedRoutine) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: pasted.symbolName)
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(Color.white)
                .frame(width: 72, height: 72)
                .background(Color.terra, in: RoundedRectangle(cornerRadius: 20))

            VStack(alignment: .leading, spacing: 5) {
                Text(pasted.name)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(pasted.phaseCounts) { entry in
                    Text("\(entry.phase.rawValue) · \(entry.countText)")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSoft)
                }

                if let forgottenText = pasted.forgottenText {
                    Text(forgottenText)
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSoft)
                        .padding(.top, 10)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 3)
    }

    private var canAdd: Bool {
        pasted != nil
    }

    private var bottomBar: some View {
        VStack(spacing: 4) {
            Button {
                add()
            } label: {
                Text("Add routine")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(
                        canAdd ? Color.terra : Color.terra.opacity(0.35),
                        in: RoundedRectangle(cornerRadius: 20)
                    )
            }
            .buttonStyle(.plain)
            .disabled(!canAdd)

            Button {
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.terra)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .background(Color.cream)
    }

    private func add() {
        guard let pasted else { return }
        store.createRoutine(
            name: pasted.name,
            symbolName: pasted.symbolName,
            tagline: pasted.tagline,
            steps: pasted.steps
        )
        dismiss()
    }
}

#Preview {
    PasteRoutineView()
}
