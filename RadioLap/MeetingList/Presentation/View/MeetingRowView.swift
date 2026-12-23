//
//  MeetingRowView.swift
//  RadioLap
//

import SwiftUI

/// 대회 카드. 펼치면 대회 정보 아래에 세션 카드를 표시한다.
struct MeetingRowView: View {
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone

    let meeting: Meeting
    let isExpanded: Bool
    let onToggle: () -> Void

    var body: some View {
        let period = MeetingDateLabels(timeZone: timeZone, locale: locale).period(of: meeting)
        DisclosureGroup(isExpanded: expansion) {
            MeetingSessionsView(sessions: meeting.sessions)
        } label: {
            MeetingSummaryView(name: meeting.name, location: meeting.location, period: period)
                .foregroundStyle(Color.primary)
                .padding(.vertical, 12)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("meeting.\(meeting.id)")
        }
        .padding(.horizontal, 16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var expansion: Binding<Bool> {
        Binding(
            get: { isExpanded },
            set: { _ in onToggle() }
        )
    }
}

private struct MeetingSummaryView: View {
    let name: String
    let location: String
    let period: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(name).font(.body.weight(.medium))
            Text(location).font(.caption).foregroundStyle(.secondary)
            Text(period).font(.caption).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MeetingSessionsView: View {
    let sessions: [Session]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(sessions) { session in
                SessionRowView(session: session)
            }
        }
        .padding(.bottom, 16)
    }
}
