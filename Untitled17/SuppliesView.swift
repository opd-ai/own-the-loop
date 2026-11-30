//
//  SuppliesView.swift
//  Untitled17
//
//  The shelf: what the house keeps on hand, and what's running low.
//

import SwiftUI

struct SuppliesView: View {

    @ObservedObject private var store = RoutineStore.shared
    @State private var newName = ""
    @State private var supplyBeingRenamed: Supply?
    @State private var renameText = ""
    @FocusState private var isAdding: Bool

    private var runningLow: [Supply] { store.runningLowSupplies }
    private var inStock: [Supply] { store.suppliesInStock }

    var body: some View {
        List {
            introSection
            addSection

            if !runningLow.isEmpty {
                Section {
                    ForEach(runningLow) { supply in
                        row(for: supply)
                    }
                } header: {
                    header("Running low")
                } footer: {
                    Text("These lead the restock list while they last.")
                }
            }

            if !inStock.isEmpty {
                Section {
                    ForEach(inStock) { supply in
                        row(for: supply)
                    }
                } header: {
                    header("In the house")
                }
            }

            if store.supplies.isEmpty {
                emptySection
            }

            noteSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.cream.ignoresSafeArea())
        .navigationTitle("Supplies")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Rename supply", isPresented: isRenaming) {
            TextField("Name", text: $renameText)
            Button("Cancel", role: .cancel) {
                supplyBeingRenamed = nil
            }
            Button("Save") {
                commitRename()
            }
            .disabled(trimmedRename.isEmpty)
        }
    }

    // MARK: - Sections

    private var introSection: some View {
        Section {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "shippingbox")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.terra)
                    .frame(width: 44, height: 44)
                    .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Everything you keep on hand")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Text("Tap a supply to flip it between in stock and running low. Anything running low leads the restock list.")
                        .font(.caption)
                        .foregroundStyle(Color.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .padding(16)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
            .cardRow()
        }
    }

    private var addSection: some View {
        Section {
            HStack(spacing: 10) {
                TextField("Add a supply", text: $newName)
                    .font(.subheadline)
                    .foregroundStyle(Color.ink)
                    .submitLabel(.done)
                    .focused($isAdding)
                    .onSubmit(addSupply)
                Button(action: addSupply) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(canAdd ? Color.white : Color.inkSoft)
                        .frame(width: 30, height: 30)
                        .background(
                            canAdd ? Color.terra : Color.inkSoft.opacity(0.14),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canAdd)
            }
            .padding(.vertical, 2)
            .listRowBackground(Color.card)
        } footer: {
            Text("Swipe a supply to rename or remove it.")
        }
    }

    private var emptySection: some View {
        Section {
            VStack(spacing: 12) {
                Image(systemName: "shippingbox")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(Color.terra)
                    .frame(width: 82, height: 82)
                    .background(Color.terraSoft, in: Circle())

                Text("The shelf is empty")
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.ink)

                Text("Add what the house keeps — dish soap, sponges, paper towels. Nothing to count, nothing to date.")
                    .font(.caption)
                    .foregroundStyle(Color.inkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 18)
            .padding(.vertical, 22)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
            .cardRow()
        }
    }

    private var noteSection: some View {
        Section {
            Text("No counts, no dates. Just what's in the house.")
                .font(.caption2)
                .foregroundStyle(Color.inkSoft)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
    }

    // MARK: - Rows

    private func row(for supply: Supply) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                store.toggleSupply(supply)
            }
        } label: {
            SupplyRow(supply: supply)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(supply.name), \(supply.stateText)")
        .listRowBackground(Color.card)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                withAnimation(.easeInOut(duration: 0.25)) {
                    store.removeSupply(supply)
                }
            } label: {
                Label("Remove", systemImage: "trash")
            }

            Button {
                renameText = supply.name
                supplyBeingRenamed = supply
            } label: {
                Label("Rename", systemImage: "pencil")
            }
            .tint(Color.terra)
        }
    }

    private func header(_ title: String) -> some View {
        Text(title)
            .font(.caption2.weight(.bold))
            .kerning(0.6)
            .foregroundStyle(Color.inkSoft)
    }

    // MARK: - Adding and renaming

    private var trimmedName: String {
        newName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canAdd: Bool { !trimmedName.isEmpty }

    private func addSupply() {
        guard canAdd else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            store.addSupply(name: trimmedName)
        }
        newName = ""
    }

    private var trimmedRename: String {
        renameText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isRenaming: Binding<Bool> {
        Binding(
            get: { supplyBeingRenamed != nil },
            set: { isPresented in
                if !isPresented {
                    supplyBeingRenamed = nil
                }
            }
        )
    }

    private func commitRename() {
        guard let supply = supplyBeingRenamed, !trimmedRename.isEmpty else {
            supplyBeingRenamed = nil
            return
        }
        withAnimation(.easeInOut(duration: 0.25)) {
            store.renameSupply(supply, to: trimmedRename)
        }
        supplyBeingRenamed = nil
    }
}

// MARK: - Row

private struct SupplyRow: View {

    let supply: Supply

    private var tint: Color {
        supply.isRunningLow ? .terra : .sage
    }

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: "shippingbox")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))

            Text(supply.name)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 8)

            HStack(spacing: 4) {
                Image(systemName: supply.isRunningLow ? "exclamationmark" : "checkmark")
                    .font(.system(size: 9, weight: .bold))
                Text(supply.stateText)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(tint)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(tint.opacity(0.12), in: Capsule())
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Helpers

private extension View {
    /// A card that sits in a list without the list's own card behind it.
    func cardRow() -> some View {
        self
            .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

#Preview {
    NavigationStack {
        SuppliesView()
    }
}
