//
//  RoutineRecordView.swift
//  Untitled17
//
//  One routine's own record, kept quietly. Never a score.
//

import SwiftUI

struct RoutineRecordView: View {

    let routine: Routine

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss

    private var record: RoutineRecord { store.record(for: routine) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                topBar
                identity

                if record.hasRun {
                    lastDoneCard
                    countsRow
                    phasesSection
                } else {
                    invitationCard
                }

                footerNote
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 34)
        }
        .background(Color.cream.ignoresSafeArea())
        .scrollBounceBehavior(.basedOnSize)
        .presentationDragIndicator(.hidden)
    }

    // MARK: - Header

    private var topBar: some View {
        HStack {
            Text("Routine record")
                .font(.caption2.weight(.bold))
                .kerning(0.6)
                .foregroundStyle(Color.inkSoft)

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.inkSoft)
                    .frame(width: 30, height: 30)
                    .background(Color.inkSoft.opacity(0.10), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close routine record")
        }
    }

    private var identity: some View {
        HStack(spacing: 14) {
            Image(systemName: routine.symbolName)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(Color.terra)
                .frame(width: 56, height: 56)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 3) {
                Text(routine.name)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.ink)

                if !routine.tagline.isEmpty {
                    Text(routine.tagline)
                        .font(.caption)
                        .foregroundStyle(Color.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - What it has done

    private var lastDoneCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.terra)
                .frame(width: 44, height: 44)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text("Last done")
                    .font(.caption2.weight(.bold))
                    .kerning(0.5)
                    .foregroundStyle(Color.inkSoft)

                Text(record.lastDone.map { FriendlyDate.string(for: $0) } ?? "Not yet")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.ink.opacity(0.04), radius: 8, y: 3)
    }

    private var countsRow: some View {
        HStack(spacing: 12) {
            countCard(
                eyebrow: "This month",
                value: record.thisMonth,
                caption: record.thisMonthText
            )
            countCard(
                eyebrow: "In all",
                value: record.total,
                caption: record.totalText
            )
        }
    }

    private func countCard(eyebrow: String, value: Int, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(eyebrow.uppercased())
                .font(.caption2.weight(.bold))
                .kerning(0.6)
                .foregroundStyle(Color.inkSoft)

            Text("\(value)")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(value > 0 ? Color.terra : Color.inkSoft.opacity(0.7))

            Text(caption)
                .font(.caption)
                .foregroundStyle(Color.inkSoft)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.ink.opacity(0.04), radius: 8, y: 3)
    }

    // MARK: - What tends to slip

    private var phasesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What tends to slip")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)

            Text("Which phases this loop tends to pass over. Noticed, never graded.")
                .font(.caption)
                .foregroundStyle(Color.inkSoft)

            if record.phaseTallies.isEmpty {
                noSlipsCard
            } else {
                VStack(spacing: 0) {
                    ForEach(record.phaseTallies.indices, id: \.self) { index in
                        let tally = record.phaseTallies[index]
                        phaseRow(tally, rank: index)
                        if index != record.phaseTallies.count - 1 {
                            Divider().padding(.leading, 72)
                        }
                    }
                }
                .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
                .shadow(color: Color.ink.opacity(0.04), radius: 8, y: 3)
            }
        }
    }

    private func phaseRow(_ tally: RoutineRecord.PhaseTally, rank: Int) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: tally.phase.symbolName)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(tally.phase.tint)
                .frame(width: 42, height: 42)
                .background(tally.phase.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text(tally.wording(rank: rank))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)

                Text(tally.countText)
                    .font(.caption2)
                    .foregroundStyle(Color.inkSoft)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var noSlipsCard: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "sparkles")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.terra)
                .frame(width: 44, height: 44)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text("No step seems to slip")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)

                Text("Every phase has had its turn on this loop so far. Skipping stays allowed the times it happens.")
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

    // MARK: - Never run yet

    private var invitationCard: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.terraSoft)
                    .frame(width: 96, height: 96)
                Image(systemName: "book")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(Color.terra)
            }

            VStack(spacing: 8) {
                Text("No record yet — a fine place to start")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)

                Text("\(routine.name) hasn't been through a full loop yet. Whenever it suits you, its first record starts here.")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 4)
    }

    // MARK: - Footer

    private var footerNote: some View {
        Text("A record, not a score. No goals, no comparing.")
            .font(.caption2)
            .foregroundStyle(Color.inkSoft)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
    }
}

#Preview {
    RoutineRecordView(routine: RoutineLibrary.routines[0])
}
