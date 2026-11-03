//
//  RoutineStore.swift
//  Untitled17
//

import Foundation

final class RoutineStore: ObservableObject {

    static let shared = RoutineStore()

    @Published private(set) var routines: [Routine] = []
    @Published private(set) var completions: [CompletionRecord] = []

    private var routinesURL: URL { fileURL("routines.json") }
    private var completionsURL: URL { fileURL("completions.json") }

    private init() {
        if let stored: [Routine] = load(routinesURL) {
            routines = stored
        } else {
            routines = RoutineLibrary.routines
            saveRoutines()
        }
        completions = load(completionsURL) ?? []
    }

    // MARK: - Routines

    func routine(withID id: UUID) -> Routine? {
        routines.first { $0.id == id }
    }

    func update(_ routine: Routine) {
        guard let index = routines.firstIndex(where: { $0.id == routine.id }) else { return }
        routines[index] = routine
        saveRoutines()
    }

    func duplicate(_ routine: Routine) -> Routine {
        var copy = routine
        copy.id = UUID()
        copy.stub = nil
        copy.isBuiltIn = false
        copy.name = routine.name + " copy"
        routines.append(copy)
        saveRoutines()
        return copy
    }

    func resetToDefault(routineID: UUID) {
        guard let index = routines.firstIndex(where: { $0.id == routineID }),
              let stub = routines[index].stub,
              let original = RoutineLibrary.routines.first(where: { $0.stub == stub }) else { return }
        var restored = original
        restored.id = routines[index].id
        restored.isBuiltIn = true
        routines[index] = restored
        saveRoutines()
    }

    // MARK: - Completions

    func recordCompletion(for routine: Routine) {
        let record = CompletionRecord(
            routineID: routine.id,
            routineName: routine.name,
            symbolName: routine.symbolName,
            finishedAt: Date()
        )
        completions.insert(record, at: 0)
        completions.sort { $0.finishedAt > $1.finishedAt }
        save(completions, to: completionsURL)
    }

    func lastCompletion(for routineID: UUID) -> CompletionRecord? {
        completions.first { $0.routineID == routineID }
    }

    var recentCompletions: [CompletionRecord] {
        Array(completions.prefix(10))
    }

    // MARK: - Persistence

    private func saveRoutines() {
        save(routines, to: routinesURL)
    }

    private func fileURL(_ name: String) -> URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent(name)
    }

    private func load<T: Decodable>(_ url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T, to url: URL) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }
}