//
//  ContentView.swift
//  Untitled17
//
//  Home screen: routine library, loop phases, and history.
//

import SwiftUI

enum HomeRoute: Hashable {
    case run(UUID)
    case edit(UUID)
    case weekly
    case history
    case restock
    case supplies
}

/// The one sheet the home screen opens at a time: a routine's record, or that
/// routine written out for sharing.
private enum HomeSheet: Identifiable {
    case record(Routine)
    case share(Routine)

    var id: String {
        switch self {
        case .record(let routine): return "record-\(routine.id.uuidString)"
        case .share(let routine): return "share-\(routine.id.uuidString)"
        }
    }
}

struct ContentView: View {

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var path = NavigationPath()
    @State private var isCreatingRoutine = false
    @State private var isPastingRoutine = false
    @State private var createdRoutineID: UUID?
    @State private var suggestionOffset = 0
    @State private var searchText = ""
    @State private var isArchiveExpanded = false
    @State private var activeSheet: HomeSheet?
    @FocusState private var searchFocused: Bool

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header
                    todayLoopSection
                    leftOffSection
                    phaseChips
                    keptOnTopSection
                    routineLibrary
                    newRoutineButtons
                    historySection
                    archivedSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(Color.cream.ignoresSafeArea())
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .record(let routine):
                    RoutineRecordView(routine: routine)
                case .share(let routine):
                    RoutineShareView(text: RoutineShareText.text(for: routine)) {
                        activeSheet = nil
                    }
                }
            }
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .run(let id):
                    if let routine = store.routine(withID: id) {
                        RoutineRunnerView(routine: routine)
                    }
                case .edit(let id):
                    if let routine = store.routine(withID: id) {
                        RoutineEditorView(routine: routine)
                    }
                case .weekly:
                    WeeklyRecapView()
                case .history:
                    HistoryView()
                case .restock:
                    RestockListView()
                case .supplies:
                    SuppliesView()
                }
            }
        }
        .sheet(isPresented: $isCreatingRoutine, onDismiss: openEditorForNewRoutine) {
            NewRoutineView { routine in
                createdRoutineID = routine.id
                isCreatingRoutine = false
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // A reminder waved past for today picks its repeat back up the
            // next day, the first time the app is here to do it.
            if phase == .active {
                store.refreshSkippedReminders()
            }
        }
    }

    private func openEditorForNewRoutine() {
        guard let id = createdRoutineID else { return }
        createdRoutineID = nil
        path.append(HomeRoute.edit(id))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Own the Loop")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.ink)
                Text("Notice it. Plan it. Do it. Finish it.")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSoft)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    quickLink("This week", symbol: "calendar", route: .weekly)
                    quickLink("History", symbol: "rectangle.stack", route: .history)
                    quickLink("Restock list", symbol: "cart", route: .restock)
                    quickLink("Supplies", symbol: "shippingbox", route: .supplies)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(.top, 12)
    }

    private func quickLink(_ title: String, symbol: String, route: HomeRoute) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.caption2.weight(.semibold))
                Text(title)
                    .font(.caption.weight(.semibold))
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.terra.opacity(0.6))
            }
            .foregroundStyle(Color.terra)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(Color.terraSoft, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    /// A single, calm offer — never a nudge about what's overdue.
    @ViewBuilder
    private var todayLoopSection: some View {
        let suggestions = store.todaysLoopSuggestions

        if !suggestions.isEmpty {
            let index = suggestionOffset % suggestions.count
            let suggested = suggestions[index]

            TodayLoopCard(
                suggestion: suggested,
                reminder: store.reminderDueToday(for: suggested.id),
                canShowAnother: suggestions.count > 1,
                onShowAnother: {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        suggestionOffset = (index + 1) % suggestions.count
                    }
                }
            )
        }
    }

    /// One unfinished loop, offered back just as it was left. A quiet offer:
    /// it can be put away with "Not now", and it goes by itself once the loop
    /// is closed or its routine is set aside.
    @ViewBuilder
    private var leftOffSection: some View {
        if let progress = store.whereYouLeftOff,
           let routine = store.routine(withID: progress.routineID) {
            LeftOffCard(
                routine: routine,
                stepIndex: progress.stepIndex,
                leftAt: progress.savedAt,
                onNotNow: {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        store.dismissLeftOff()
                    }
                }
            )
            .transition(.opacity)
        }
    }

    private var phaseChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LoopPhase.allCases) { phase in
                    HStack(spacing: 5) {
                        Image(systemName: phase.symbolName)
                            .font(.caption2.weight(.semibold))
                        Text(phase.rawValue)
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(phase.tint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(phase.tint.opacity(0.10), in: Capsule())
                }
            }
        }
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool {
        !trimmedSearch.isEmpty
    }

    /// The routines the user keeps on top: a quiet group of its own above the
    /// search field, in the order they were kept, each still a tap from its
    /// runner. Nothing in it repeats down in the library.
    @ViewBuilder
    private var keptOnTopSection: some View {
        let kept = store.keptOnTopRoutines

        if !kept.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "pin")
                        .font(.caption2.weight(.semibold))
                    Text("Kept on top")
                        .font(.footnote.weight(.semibold))
                }
                .foregroundStyle(Color.inkSoft)

                ForEach(kept) { routine in
                    NavigationLink(value: route(for: routine)) {
                        RoutineCard(
                            routine: routine,
                            lastDone: store.lastCompletion(for: routine.id)?.finishedAt,
                            typicalDuration: store.typicalDuration(for: routine.id)
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu { routineActions(for: routine) }
                }
            }
            .transition(.opacity)
        }
    }

    /// What a routine's card offers, the same wherever the card is shown.
    @ViewBuilder
    private func routineActions(for routine: Routine) -> some View {
        let isPinned = store.isPinned(routine.id)

        Button {
            withAnimation(.easeInOut(duration: 0.22)) {
                store.setPinned(routine, pinned: !isPinned)
            }
        } label: {
            Label(
                isPinned ? "Take off top" : "Keep on top",
                systemImage: isPinned ? "pin.slash" : "pin"
            )
        }
        Button {
            activeSheet = .record(routine)
        } label: {
            Label("Routine record", systemImage: "book")
        }
        Button {
            path.append(HomeRoute.edit(routine.id))
        } label: {
            Label("Edit routine", systemImage: "slider.horizontal.3")
        }
        Button {
            let copy = store.duplicate(routine)
            path.append(HomeRoute.edit(copy.id))
        } label: {
            Label("Duplicate as starting point", systemImage: "plus.square.on.square")
        }
        Button {
            activeSheet = .share(routine)
        } label: {
            Label("Share routine", systemImage: "square.and.arrow.up")
        }
        Button {
            withAnimation(.easeInOut(duration: 0.22)) {
                store.archive(routine)
            }
        } label: {
            Label("Archive routine", systemImage: "archivebox")
        }
    }

    /// The library, with a quiet field above it that narrows the cards in place.
    /// Whatever is kept on top sits above the field, so it never repeats here.
    private var routineLibrary: some View {
        VStack(alignment: .leading, spacing: 12) {
            searchField

            let matches = store.routines(matching: searchText)
            let libraryMatches = matches.filter { !store.isPinned($0.id) }

            if matches.isEmpty {
                if isSearching {
                    noMatchesState
                }
            } else {
                ForEach(libraryMatches) { routine in
                    NavigationLink(value: route(for: routine)) {
                        RoutineCard(
                            routine: routine,
                            lastDone: store.lastCompletion(for: routine.id)?.finishedAt,
                            typicalDuration: store.typicalDuration(for: routine.id)
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu { routineActions(for: routine) }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: searchFocused)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inkSoft)

                TextField("Search routines and steps", text: $searchText)
                    .font(.subheadline)
                    .foregroundStyle(Color.ink)
                    .tint(Color.terra)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                    .focused($searchFocused)

                if !searchText.isEmpty {
                    Button {
                        clearSearch()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.footnote)
                            .foregroundStyle(Color.inkSoft.opacity(0.65))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(
                        Color.terra.opacity(searchFocused ? 0.45 : 0.14),
                        lineWidth: 1
                    )
            )

            if searchFocused || isSearching {
                Button {
                    clearSearch()
                } label: {
                    Text("Cancel")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.terra)
                }
                .buttonStyle(.plain)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
    }

    private var noMatchesState: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color.inkSoft.opacity(0.5))

            Text("Nothing matches \"\(trimmedSearch)\"")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)

            Text("Try another word — a routine, a tagline, or a step you remember.")
                .font(.caption)
                .foregroundStyle(Color.inkSoft)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .padding(.horizontal, 20)
        .background(Color.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 18))
    }

    private func clearSearch() {
        withAnimation(.easeInOut(duration: 0.2)) {
            searchText = ""
            searchFocused = false
        }
    }

    /// Two ways to own more content: start a loop from nothing, or take in one
    /// someone sent.
    private var newRoutineButtons: some View {
        HStack(spacing: 12) {
            newRoutineCard(
                title: "New routine",
                subtitle: "Start a loop from scratch",
                symbol: "plus",
                action: { isCreatingRoutine = true }
            )
            newRoutineCard(
                title: "Paste a routine",
                subtitle: "Bring one in from a message",
                symbol: "doc.on.clipboard",
                action: { isPastingRoutine = true }
            )
        }
        .sheet(isPresented: $isPastingRoutine) {
            PasteRoutineView()
        }
    }

    private func newRoutineCard(
        title: String,
        subtitle: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: symbol)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 26, height: 26)
                    .background(Color.terra, in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.ink)
                        .multilineTextAlignment(.leading)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(Color.inkSoft)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color.card.opacity(0.5), in: RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(
                        Color.terra.opacity(0.35),
                        style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    /// A routine with no steps yet opens straight into the editor.
    private func route(for routine: Routine) -> HomeRoute {
        routine.steps.isEmpty ? .edit(routine.id) : .run(routine.id)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recently handled")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)

            let recent = store.recentCompletions
            if recent.isEmpty {
                Text("Nothing yet. When you close a loop, it shows up here.")
                    .font(.footnote)
                    .foregroundStyle(Color.inkSoft)
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity)
                    .background(Color.card, in: RoundedRectangle(cornerRadius: 16))
            } else {
                VStack(spacing: 0) {
                    ForEach(recent) { record in
                        HistoryRow(record: record)
                        if record.id != recent.last?.id {
                            Divider().padding(.leading, 52)
                        }
                    }
                }
                .background(Color.card, in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    /// The routines that were retired. Folded away at the bottom, out of the
    /// library and out of today's loop, but kept whole and one tap from coming
    /// back.
    @ViewBuilder
    private var archivedSection: some View {
        let archived = store.archivedRoutines

        if !archived.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        isArchiveExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "archivebox")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.inkSoft)

                        Text("Archived")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.ink)

                        Text("\(archived.count)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.inkSoft)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color.inkSoft.opacity(0.12), in: Capsule())

                        Spacer()

                        Image(systemName: isArchiveExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.inkSoft.opacity(0.7))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isArchiveExpanded ? "Hide archived routines" : "Show archived routines")

                if isArchiveExpanded {
                    VStack(spacing: 0) {
                        ForEach(archived) { routine in
                            Divider().padding(.leading, 16)
                            ArchivedRoutineRow(
                                routine: routine,
                                onRestore: {
                                    withAnimation(.easeInOut(duration: 0.22)) {
                                        store.restore(routine)
                                    }
                                },
                                onShare: {
                                    activeSheet = .share(routine)
                                }
                            )
                        }
                    }
                    .transition(.opacity)
                }
            }
            .background(Color.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 18))
        }
    }
}

private struct ArchivedRoutineRow: View {

    let routine: Routine
    let onRestore: () -> Void
    let onShare: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: routine.symbolName)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Color.inkSoft)
                .frame(width: 34, height: 34)
                .background(Color.inkSoft.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(routine.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)

                Text(routine.steps.isEmpty ? "Set aside" : "\(routine.steps.count) steps · set aside")
                    .font(.caption2)
                    .foregroundStyle(Color.inkSoft)
            }

            Spacer()

            Button(action: onRestore) {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 10, weight: .bold))
                    Text("Restore")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(Color.terra)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(Color.terraSoft, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Restore \(routine.name)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contextMenu {
            Button {
                onShare()
            } label: {
                Label("Share routine", systemImage: "square.and.arrow.up")
            }
        }
    }
}

private struct RoutineCard: View {

    let routine: Routine
    let lastDone: Date?
    /// The time this routine usually takes, once at least three of its loops
    /// have been timed. Nothing shows until then.
    var typicalDuration: TimeInterval? = nil

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: routine.symbolName)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Color.terra)
                .frame(width: 48, height: 48)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 3) {
                Text(routine.name)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                if !routine.tagline.isEmpty {
                    Text(routine.tagline)
                        .font(.caption)
                        .foregroundStyle(Color.inkSoft)
                        .lineLimit(2)
                }
                Text(routine.steps.isEmpty ? "No steps yet — open to write them" : "\(routine.steps.count) steps · full loop")
                    .font(.caption)
                    .foregroundStyle(Color.inkSoft)
                Text(lastDone.map { "Last done \(FriendlyDate.string(for: $0))" } ?? "Never yet — a fresh start")
                    .font(.caption2)
                    .foregroundStyle(lastDone == nil ? Color.terra : Color.inkSoft)
                if let typicalDuration {
                    Text(LoopDuration.typicalText(median: typicalDuration))
                        .font(.caption2)
                        .foregroundStyle(Color.inkSoft.opacity(0.85))
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.inkSoft.opacity(0.5))
        }
        .padding(16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.ink.opacity(0.05), radius: 8, y: 3)
    }
}

private struct HistoryRow: View {

    let record: CompletionRecord

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color.terra)
                .font(.system(size: 20))
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(record.routineName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text("Loop closed")
                    .font(.caption2)
                    .foregroundStyle(Color.inkSoft)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(FriendlyDate.string(for: record.finishedAt))
                    .font(.caption)
                    .foregroundStyle(Color.inkSoft)
                if let duration = record.duration {
                    Text(LoopDuration.aboutText(duration))
                        .font(.caption2)
                        .foregroundStyle(Color.inkSoft.opacity(0.8))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

#Preview {
    ContentView()
}