//
//  MeetingListContentView.swift
//  RadioLap
//

import SwiftUI

struct MeetingListContentView: View {
    let state: MeetingListState
    let season: Int
    let expandedMeetingIDs: Set<Int>
    let onToggle: (Meeting) -> Void
    let onRetry: () -> Void

    var body: some View {
        switch state {
        case .idle:
            EmptyView()
        case .loading:
            MeetingListLoadingView()
        case .content(let meetings):
            MeetingListRowsView(
                meetings: meetings,
                expandedMeetingIDs: expandedMeetingIDs,
                onToggle: onToggle
            )
        case .empty:
            MeetingListMessageView(
                text: "\(String(season)) 시즌에 종료된 세션이 없습니다",
                symbol: "flag.checkered"
            )
        case .failed(let message):
            MeetingListFailureView(message: message, onRetry: onRetry)
        }
    }
}

private struct MeetingListLoadingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("대회를 불러오는 중입니다")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 64)
    }
}

private struct MeetingListRowsView: View {
    let meetings: [Meeting]
    let expandedMeetingIDs: Set<Int>
    let onToggle: (Meeting) -> Void

    var body: some View {
        LazyVStack(spacing: 12) {
            ForEach(meetings) { meeting in
                MeetingRowView(meeting: meeting, isExpanded: expandedMeetingIDs.contains(meeting.id)) {
                    onToggle(meeting)
                }
            }
        }
    }
}

private struct MeetingListFailureView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            MeetingListMessageView(text: message, symbol: "exclamationmark.circle")
            Button("다시 시도", action: onRetry)
                .buttonStyle(.borderedProminent)
                .tint(.primary)
                .accessibilityIdentifier("meetingList.retry")
        }
        .padding(.bottom, 32)
    }
}

private struct MeetingListMessageView: View {
    let text: String
    let symbol: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: symbol).font(.title).accessibilityHidden(true)
            Text(text).font(.subheadline).multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.top, 48)
        .padding(.bottom, 16)
    }
}
