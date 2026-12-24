//
//  SessionDetailHeaderView.swift
//  RadioLap
//

import SwiftUI

struct SessionDetailHeaderView: View {
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone

    let session: Session

    var body: some View {
        let dateStyle = Date.FormatStyle(locale: locale, timeZone: timeZone).month().day()
        VStack(alignment: .leading, spacing: 16) {
            Text("\(String(session.season)) · \(session.kind.title)")
                .font(.subheadline)
            Text(session.meetingName)
                .font(.largeTitle.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 4) {
                Text(session.startsAt.formatted(dateStyle))
                    .font(.title3)
                Text(session.location)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityIdentifier("sessionDetail.header")
    }
}
