//
//  NewRoutineView.swift
//  Untitled17
//
//  Start a routine from scratch: name it, pick a symbol, then write the steps.
//

import SwiftUI

struct NewRoutineView: View {

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss

    /// Hands the fresh routine back so the home screen can open its editor.
    let onCreate: (Routine) -> Void

    @State private var name = ""
    @State private var symbolName = RoutineSymbols.choices.first ?? "house"
    @State private var tagline = ""

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedTagline: String {
        tagline.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canCreate: Bool {
        !trimmedName.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    intro
                    nameField
                    symbolPicker
                    taglineField
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color.cream.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { createButton }
            .navigationTitle("New routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.inkSoft)
                }
            }
        }
    }

    private var intro: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.terraSoft)
                    .frame(width: 64, height: 64)
                Image(systemName: symbolName)
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(Color.terra)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("A loop of your own")
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.ink)
                Text("Name it, pick a symbol, then write the steps.")
                    .font(.footnote)
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 6)
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldLabel("Name")
            TextField("e.g. Bathroom Reset", text: $name)
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.ink)
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.card, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var symbolPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            fieldLabel("Symbol")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 46), spacing: 10)], spacing: 10) {
                ForEach(RoutineSymbols.choices, id: \.self) { symbol in
                    symbolButton(symbol)
                }
            }
        }
    }

    private func symbolButton(_ symbol: String) -> some View {
        let isSelected = symbolName == symbol
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                symbolName = symbol
            }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(isSelected ? Color.white : Color.ink.opacity(0.7))
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    isSelected ? Color.ink : Color.card,
                    in: RoundedRectangle(cornerRadius: 14)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.ink.opacity(isSelected ? 0 : 0.12), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(symbol)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var taglineField: some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldLabel("Tagline (optional)")
            TextField("A line to remember it by", text: $tagline)
                .font(.subheadline)
                .foregroundStyle(Color.ink)
                .submitLabel(.done)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.card, in: RoundedRectangle(cornerRadius: 16))

            Text("Shows under the name on the home screen.")
                .font(.caption2)
                .foregroundStyle(Color.inkSoft)
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.caption2.weight(.bold))
            .kerning(0.6)
            .foregroundStyle(Color.inkSoft)
    }

    private var createButton: some View {
        Button {
            create()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.pencil")
                    .font(.footnote.weight(.semibold))
                Text("Write the steps")
                    .font(.headline)
            }
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                canCreate ? Color.terra : Color.terra.opacity(0.4),
                in: RoundedRectangle(cornerRadius: 16)
            )
        }
        .disabled(!canCreate)
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .background(Color.cream)
    }

    private func create() {
        guard canCreate else { return }
        let routine = store.createRoutine(
            name: trimmedName,
            symbolName: symbolName,
            tagline: trimmedTagline
        )
        onCreate(routine)
    }
}
