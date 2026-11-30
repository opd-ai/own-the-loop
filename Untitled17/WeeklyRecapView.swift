//
//  WeeklyRecapView.swift
//  Untitled17
//
//  A calm look back at the week: what got handled, no scoring.
//

import SwiftUI

struct WeeklyRecapView: View {

    @ObservedObject private var store = RoutineStore.shared
    @Environment(\.dismiss) private var dismiss

    private var recap: WeeklyRecap { store.weeklyRecap }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if recap.isEmpty {
                    emptyState
                } else {
                    heroCard
                    routinesSection
                    skippedSection
                    footerNote
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .background(Color.cream.ignoresSafeArea())
        .scrollBounceBehavior(.basedOnSize)
        .navigationTitle("This week")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Sections

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(recap.rangeText.uppercased())
                    .font(.caption2.weight(.bold))
                    .kerning(0.6)
                    .foregroundStyle(Color.inkSoft)
                Spacer()
                Image(systemName: "calendar")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.terra)
            }

            VStack(alignment: .leading, spacing: 0) {
                Text("\(recap.loopsClosed)")
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.terra)
                Text(recap.loopsClosed == 1 ? "loop closed" : "loops closed")
                    .font(.headline)
                    .foregroundStyle(Color.ink)
            }

            Text(encouragement)
                .font(.subheadline)
                .foregroundStyle(Color.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color.ink.opacity(0.05), radius: 10, y: 4)
    }

    private var routinesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Routines you handled")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)

            Text("\(recap.routinesHandled) of your \(store.routines.count) routines, at least once.")
                .font(.caption)
                .foregroundStyle(Color.inkSoft)

            VStack(spacing: 0) {
                ForEach(recap.routineTallies) { tally in
                    tallyRow(tally)
                    if tally.id != recap.routineTallies.last?.id {
                        Divider().padding(.leading, 62)
                    }
                }
            }
            .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    private func tallyRow(_ tally: WeeklyRecap.RoutineTally) -> some View {
        HStack(spacing: 14) {
            Image(systemName: tally.symbolName)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Color.terra)
                .frame(width: 42, height: 42)
                .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text(tally.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text(tally.loops == 1 ? "Closed once" : "Closed \(tally.loops) times")
                    .font(.caption)
                    .foregroundStyle(Color.inkSoft)
            }

            Spacer(minLength: 8)

            Text(FriendlyDate.string(for: tally.lastDone))
                .font(.caption2)
                .foregroundStyle(Color.inkSoft)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var skippedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("The step that slips")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.ink)

            if let phase = recap.mostSkippedPhase {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: phase.symbolName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(phase.tint)
                        .frame(width: 44, height: 44)
                        .background(phase.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 5) {
                        Text("\(phase.rawValue) steps get skipped most")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(skipNote(for: phase, count: recap.mostSkippedCount))
                            .font(.caption)
                            .foregroundStyle(Color.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
            } else {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.terra)
                        .frame(width: 44, height: 44)
                        .background(Color.terraSoft, in: RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 5) {
                        Text("Nothing slipped past you")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.ink)
                        Text("Every step got a look this week. And skipping is allowed the weeks it isn't.")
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
        }
    }

    private var footerNote: some View {
        Text("No streaks, no scores, no comparing. Just a quiet look at what you handled.")
            .font(.caption2)
            .foregroundStyle(Color.inkSoft)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 18) {
            Text(recap.rangeText.uppercased())
                .font(.caption2.weight(.bold))
                .kerning(0.6)
                .foregroundStyle(Color.inkSoft)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(Color.terraSoft)
                        .frame(width: 112, height: 112)
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(Color.terra)
                }

                VStack(spacing: 8) {
                    Text("Your week is wide open")
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .multilineTextAlignment(.center)
                    Text("Nothing closed yet this week, and that's alright. Whenever you have a moment, one loop is enough to get it going.")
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

            Text("No streaks, no scores, no comparing. Just a quiet look at your week.")
                .font(.caption2)
                .foregroundStyle(Color.inkSoft)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(.top, 8)
    }

    // MARK: - Copy

    private var encouragement: String {
        switch recap.loopsClosed {
        case 1:
            return "One loop closed is one less thing waiting on you. That's a real dent."
        case 2...3:
            return "A few loops seen all the way through. Nothing piled up behind you this week."
        default:
            return "You saw these through to the end, forgotten steps and all. That's the whole point of a loop."
        }
    }

    private func skipNote(for phase: LoopPhase, count: Int) -> String {
        if count == 1 {
            return "One went by this week. Most people let this step go without noticing — now you've noticed."
        }
        return "\(count) went by this week. Not a problem to fix, just something worth noticing next time."
    }
}

#Preview {
    NavigationStack {
        WeeklyRecapView()
    }
}
