//
//  SessionRowView.swift
//  RadioLap
//

import SwiftUI

struct SessionRowView: View {
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone

    let session: Session

    var body: some View {
        let start = MeetingDateLabels(timeZone: timeZone, locale: locale).start(of: session)
        HStack(spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    SessionTitleView(kind: session.kind)
                    Spacer(minLength: 12)
                    SessionStartView(text: start)
                }
                VStack(alignment: .leading, spacing: 4) {
                    SessionTitleView(kind: session.kind)
                    SessionStartView(text: start)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(Color(.tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("session.\(session.id)")
    }
}

private struct SessionTitleView: View {
    let kind: SessionKind

    var body: some View {
        Text(kind.title).font(.subheadline.weight(.medium))
    }
}

private struct SessionStartView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}
