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
}

struct ContentView: View {

    @ObservedObject private var store = RoutineStore.shared
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header
                    phaseChips
                    routineCards
                    historySection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(Color.cream.ignoresSafeArea())
            .scrollBounceBehavior(.basedOnSize)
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
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Own the Loop")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(Color.ink)
            Text("Notice it. Plan it. Do it. Finish it.")
                .font(.subheadline)
                .foregroundStyle(Color.inkSoft)
        }
        .padding(.top, 12)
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

    private var routineCards: some View {
        VStack(spacing: 12) {
            ForEach(store.routines) { routine in
                NavigationLink(value: HomeRoute.run(routine.id)) {
                    RoutineCard(
                        routine: routine,
                        lastDone: store.lastCompletion(for: routine.id)?.finishedAt
                    )
                }
                .buttonStyle(.plain)
                .contextMenu {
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
                }
            }
        }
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
}

private struct RoutineCard: View {

    let routine: Routine
    let lastDone: Date?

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
                Text("\(routine.steps.count) steps · full loop")
                    .font(.caption)
                    .foregroundStyle(Color.inkSoft)
                Text(lastDone.map { "Last done \(FriendlyDate.string(for: $0))" } ?? "Never yet — a fresh start")
                    .font(.caption2)
                    .foregroundStyle(lastDone == nil ? Color.terra : Color.inkSoft)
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
            Text(FriendlyDate.string(for: record.finishedAt))
                .font(.caption)
                .foregroundStyle(Color.inkSoft)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

#Preview {
    ContentView()
}