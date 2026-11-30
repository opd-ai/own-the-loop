//
//  RestockListView.swift
//  Untitled17
//
//  Every Restock step across the routines, gathered into one checkable list.
//

import SwiftUI

/// How the restock list is laid out. The choice is remembered between launches.
enum RestockGrouping: String, CaseIterable, Identifiable {
    case byRoutine
    case allTogether

    var id: String { rawValue }

    var title: String {
        switch self {
        case .byRoutine: return "By routine"
        case .allTogether: return "All together"
        }
    }
}

/// One quiet heading of the grouped list: the routine that flagged these
/// lines, the shelf they came from, or the things added by hand.
private struct RestockGroup: Identifiable {
    let id: String
    let title: String
    var items: [RestockItem]
}

struct RestockListView: View {

    @ObservedObject private var store = RoutineStore.shared
    @AppStorage("restockGrouping") private var groupingRaw = RestockGrouping.allTogether.rawValue
    @State private var newTitle = ""
    @State private var isSharing = false
    @State private var showsListClear = false
    @FocusState private var isAdding: Bool

    private var items: [RestockItem] { store.restockItems }
    private var openItems: [RestockItem] { items.filter { !$0.isChecked } }
    private var checkedItems: [RestockItem] { items.filter(\.isChecked) }

    private var grouping: RestockGrouping {
        RestockGrouping(rawValue: groupingRaw) ?? .allTogether
    }

    private var groupingBinding: Binding<RestockGrouping> {
        Binding(
            get: { RestockGrouping(rawValue: groupingRaw) ?? .allTogether },
            set: { choice in
                withAnimation(.easeInOut(duration: 0.25)) {
                    groupingRaw = choice.rawValue
                }
            }
        )
    }

    /// Open lines gathered under whatever flagged them. The headings keep the
    /// order of the flat list: the shelf first, then routines in library order,
    /// then whatever was added by hand.
    private var openGroups: [RestockGroup] {
        var groups: [RestockGroup] = []
        for item in openItems {
            let key = groupKey(for: item)
            if let index = groups.firstIndex(where: { $0.id == key }) {
                groups[index].items.append(item)
            } else {
                groups.append(RestockGroup(id: key, title: groupTitle(for: item), items: [item]))
            }
        }
        return groups
    }

    /// Headings are told apart by kind, so a routine that happens to be named
    /// "Added by you" still gets a heading of its own.
    private func groupKey(for item: RestockItem) -> String {
        if item.isFromSupply { return "shelf" }
        if let routineName = item.routineName { return "routine-\(routineName)" }
        return "manual"
    }

    private func groupTitle(for item: RestockItem) -> String {
        if item.isFromSupply { return "From your shelf" }
        if let routineName = item.routineName { return routineName }
        return "Added by you"
    }

    var body: some View {
        List {
            introSection
            addSection

            if grouping == .byRoutine {
                ForEach(openGroups) { group in
                    Section {
                        ForEach(group.items) { item in
                            row(for: item, showsSourceNote: false)
                        }
                    } header: {
                        header(group.title, note: countLabel(group.items.count))
                    }
                }
            } else if !openItems.isEmpty {
                Section {
                    ForEach(openItems) { item in
                        row(for: item)
                    }
                } header: {
                    header("Still to get", note: countLabel(openItems.count))
                }
            }

            if !checkedItems.isEmpty {
                Section {
                    ForEach(checkedItems) { item in
                        row(for: item)
                    }
                    clearRow
                } header: {
                    header("In the basket", note: countLabel(checkedItems.count))
                }
            }

            if items.isEmpty {
                emptySection
            }

            shoppingReminderSection
            noteSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.cream.ignoresSafeArea())
        .navigationTitle("Restock list")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: shareList) {
                    Label("Share list", systemImage: "square.and.arrow.up")
                }
                .accessibilityLabel("Share list")
            }
        }
        .sheet(isPresented: $isSharing) {
            RestockShareView(text: shareText) {
                isSharing = false
            }
        }
        .alert("The list is clear", isPresented: $showsListClear) {
            Button("Okay", role: .cancel) {}
        } message: {
            Text("Everything on it is already in the basket. There's nothing to pass on just now.")
        }
    }

    // MARK: - Sections

    private var introSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: "cart")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.terra)
                        .frame(width: 44, height: 44)
                        .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Every restock, in one place")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.ink)
                        Text("Gathered from the Restock step of each routine, plus anything running low on your shelf. Check things off as you get them.")
                            .font(.caption)
                            .foregroundStyle(Color.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                if !items.isEmpty {
                    Picker("Grouping", selection: groupingBinding) {
                        ForEach(RestockGrouping.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("How to group the list")
                }
            }
            .padding(16)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
            .cardRow()
        }
    }

    private var addSection: some View {
        Section {
            HStack(spacing: 10) {
                TextField("Add something you need", text: $newTitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.ink)
                    .submitLabel(.done)
                    .focused($isAdding)
                    .onSubmit(addItem)
                Button(action: addItem) {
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
            Text("Anything your routines don't know about yet.")
        }
    }

    private var clearRow: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                store.clearCheckedRestockItems()
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle")
                    .font(.footnote.weight(.semibold))
                Text("Clear the checked ones")
                    .font(.footnote.weight(.semibold))
                Spacer(minLength: 0)
            }
            .foregroundStyle(Color.terra)
            .padding(.vertical, 2)
        }
        .listRowBackground(Color.card)
    }

    private var emptySection: some View {
        Section {
            VStack(spacing: 12) {
                Image(systemName: "cart")
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(Color.terra)
                    .frame(width: 82, height: 82)
                    .background(Color.terraSoft, in: Circle())

                Text("Nothing flagged yet")
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.ink)

                Text("Run a routine that ends with a Restock step and it shows up here — or add something above.")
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

    private var shoppingReminderSection: some View {
        Section {
            ShoppingReminderCard()
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
    }

    private var noteSection: some View {
        Section {
            Text("Nothing here is a nag. Get what you can, leave the rest for next time.")
                .font(.caption2)
                .foregroundStyle(Color.inkSoft)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
    }

    private func row(for item: RestockItem, showsSourceNote: Bool = true) -> some View {
        RestockRow(item: item, showsSourceNote: showsSourceNote) {
            withAnimation(.easeInOut(duration: 0.25)) {
                store.toggleRestockItem(item)
            }
        }
        .listRowBackground(Color.card)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                withAnimation(.easeInOut(duration: 0.25)) {
                    store.removeRestockItem(item)
                }
            } label: {
                Label("Remove", systemImage: "trash")
            }
        }
    }

    private func header(_ title: String, note: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.caption2.weight(.bold))
                .kerning(0.6)
                .foregroundStyle(Color.inkSoft)
            Spacer(minLength: 8)
            Text(note)
                .font(.caption2)
                .foregroundStyle(Color.inkSoft.opacity(0.85))
        }
    }

    private func countLabel(_ count: Int) -> String {
        count == 1 ? "1 item" : "\(count) items"
    }

    // MARK: - Adding by hand

    private var trimmedTitle: String {
        newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canAdd: Bool { !trimmedTitle.isEmpty }

    private func addItem() {
        guard canAdd else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            store.addRestockItem(title: trimmedTitle)
        }
        newTitle = ""
    }

    // MARK: - Sharing

    /// The plain text follows whichever grouping the list is showing.
    private var shareText: String {
        RestockShareText.text(for: items, groupedByRoutine: grouping == .byRoutine)
    }

    private func shareList() {
        guard RestockShareText.hasSomethingToSend(in: items) else {
            showsListClear = true
            return
        }
        isSharing = true
    }
}

// MARK: - Row

private struct RestockRow: View {

    let item: RestockItem
    /// Under a heading that already names the routine (or the shelf), the row
    /// doesn't need to say it again.
    var showsSourceNote: Bool = true
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                ZStack {
                    Circle()
                        .strokeBorder(
                            item.isChecked ? Color.terra : Color.inkSoft.opacity(0.4),
                            lineWidth: 1.6
                        )
                        .frame(width: 22, height: 22)

                    if item.isChecked {
                        Circle()
                            .fill(Color.terra)
                            .frame(width: 22, height: 22)
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.white)
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(.top, 1)
            .accessibilityLabel(item.isChecked ? "Uncheck \(item.title)" : "Check off \(item.title)")

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(item.isChecked ? Color.inkSoft : Color.ink)
                    .strikethrough(item.isChecked, color: Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)

                if item.isFromSupply {
                    HStack(spacing: 4) {
                        Image(systemName: "drop")
                            .font(.system(size: 9, weight: .semibold))
                        Text("Running low")
                    }
                    .font(.caption2)
                    .foregroundStyle(Color.terra.opacity(0.85))
                } else if showsSourceNote {
                    if let routineName = item.routineName {
                        HStack(spacing: 4) {
                            if let symbol = item.routineSymbol {
                                Image(systemName: symbol)
                                    .font(.system(size: 9, weight: .semibold))
                            }
                            Text("Flagged by \(routineName)")
                        }
                        .font(.caption2)
                        .foregroundStyle(Color.inkSoft)
                    } else {
                        Text("Added by you")
                            .font(.caption2)
                            .foregroundStyle(Color.inkSoft)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .opacity(item.isChecked ? 0.55 : 1)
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
        RestockListView()
    }
}
