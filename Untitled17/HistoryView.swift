//
//  HistoryView.swift
//  Untitled17
//
//  Every loop ever closed, month by month. A record, never a score.
//

import SwiftUI

struct HistoryView: View {

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss

    private var months: [HistoryMonth] { store.historyMonths }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if months.isEmpty {
                    emptyState
                } else {
                    intro
                    ForEach(months) { month in
                        monthSection(month)
                    }
                    footerNote
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .background(Color.cream.ignoresSafeArea())
        .scrollBounceBehavior(.basedOnSize)
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Sections

    private var intro: some View {
        HStack(spacing: 14) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.terra)
                .frame(width: 44, height: 44)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text("Every loop you closed")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text("Kept here, month by month. Nothing to keep up with.")
                    .font(.caption)
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private func monthSection(_ month: HistoryMonth) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(month.title.uppercased())
                    .font(.caption2.weight(.bold))
                    .kerning(0.6)
                    .foregroundStyle(Color.inkSoft)

                Spacer(minLength: 8)

                Text(month.countLabel)
                    .font(.caption2)
                    .foregroundStyle(Color.inkSoft.opacity(0.85))
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(month.records) { record in
                    HistoryLoopRow(record: record)
                    if record.id != month.records.last?.id {
                        Divider().padding(.leading, 72)
                    }
                }
            }
            .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
            .shadow(color: Color.ink.opacity(0.04), radius: 8, y: 3)
        }
    }

    private var footerNote: some View {
        Text("No streaks, no scores, no comparing months. Just the loops you saw through.")
            .font(.caption2)
            .foregroundStyle(Color.inkSoft)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 18) {
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(Color.terraSoft)
                        .frame(width: 112, height: 112)
                    Image(systemName: "rectangle.stack")
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(Color.terra)
                }

                VStack(spacing: 8) {
                    Text("Your first loop goes here")
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .multilineTextAlignment(.center)
                    Text("Finish a routine start to finish and it lands here — forgotten steps and all. Nothing to catch up on until then.")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSoft)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    dismiss()
                } label: {
                    Text("Pick a routine")
                        .font(.headline)
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.terra, in: RoundedRectangle(cornerRadius: 16))
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 28)
            .frame(maxWidth: .infinity)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
            .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 4)

            Text("No streaks, no scores. Just the loops you saw through.")
                .font(.caption2)
                .foregroundStyle(Color.inkSoft)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(.top, 8)
    }
}

// MARK: - Row

private struct HistoryLoopRow: View {

    let record: CompletionRecord

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: record.symbolName)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Color.terra)
                .frame(width: 42, height: 42)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text(record.routineName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)

                HStack(spacing: 5) {
                    Text(FriendlyDate.string(for: record.finishedAt))
                    if let duration = record.duration {
                        Text("·")
                            .foregroundStyle(Color.inkSoft.opacity(0.5))
                        Text(LoopDuration.aboutText(duration))
                    }
                }
                .font(.caption)
                .foregroundStyle(Color.inkSoft)

                if let note = Self.skipNote(for: record.skippedPhases.count) {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(Color.inkSoft.opacity(0.8))
                }
            }

            Spacer(minLength: 8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private static let spelledCounts = [
        "One", "Two", "Three", "Four", "Five", "Six",
        "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve"
    ]

    /// A quiet note about the steps passed over, e.g. "Two steps skipped".
    static func skipNote(for count: Int) -> String? {
        guard count > 0 else { return nil }
        let word = spelledCounts.indices.contains(count - 1) ? spelledCounts[count - 1] : "\(count)"
        return "\(word) \(count == 1 ? "step" : "steps") skipped"
    }
}

#Preview {
    NavigationStack {
        HistoryView()
    }
}
