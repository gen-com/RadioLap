//
//  MeetingListView.swift
//  RadioLap
//

import SwiftUI

struct MeetingListView: View {
    @State private var viewModel: any MeetingListPresentation
    @State private var expandedMeetingIDs: Set<Int> = []

    init(component: MeetingListComponent) {
        _viewModel = State(initialValue: component.viewModel())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                MeetingListHeaderView()
                VStack(alignment: .leading, spacing: 12) {
                    MeetingListSeasonHeaderView(season: viewModel.season)
                    MeetingListContentView(
                        state: viewModel.state,
                        season: viewModel.season,
                        expandedMeetingIDs: expandedMeetingIDs,
                        onToggle: { meeting in
                            withAnimation(.snappy) { toggleExpansion(of: meeting) }
                        },
                        onRetry: { viewModel.load() }
                    )
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 32)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemBackground))
        .navigationTitle("대회")
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard viewModel.state == .idle else { return }
            viewModel.load()
        }
        .onDisappear { viewModel.cancel() }
    }

    private func toggleExpansion(of meeting: Meeting) {
        if expandedMeetingIDs.contains(meeting.id) {
            expandedMeetingIDs.remove(meeting.id)
        } else {
            expandedMeetingIDs.insert(meeting.id)
        }
    }
}

private struct MeetingListHeaderView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("RADIO LAP")
                .font(.caption.weight(.medium))
                .tracking(2)
                .foregroundStyle(.secondary)
            Text("대회")
                .font(.largeTitle.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("팀 라디오로 돌아보는 레이스")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct MeetingListSeasonHeaderView: View {
    let season: Int

    var body: some View {
        HStack(spacing: 8) {
            Text(String(season)).font(.headline)
            Text("최신순")
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 5))
        }
    }
}
