//
//  RaceRowView.swift
//  RadioLap
//

import SwiftUI

struct RaceRowView: View {
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone

    let race: Race
    let onSelect: () -> Void

    var body: some View {
        let date = RaceDateLabels(date: race.startsAt, timeZone: timeZone, locale: locale)
        let location = race.location ?? "장소 정보 없음"
        Button(action: onSelect) {
            HStack(spacing: 14) {
                RaceDateBadgeView(month: date.month, day: date.day)
                RaceSummaryView(name: race.name, location: location, time: date.time)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .foregroundStyle(.primary)
            .padding(.vertical, 20)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(race.name), \(date.fullDate), \(location), 결승")
        .accessibilityHint("레이스 상세 화면으로 이동")
        .accessibilityIdentifier("race.\(race.sessionID)")
    }
}

private struct RaceDateBadgeView: View {
    @ScaledMetric private var width = 52

    let month: String
    let day: String

    var body: some View {
        VStack(spacing: 2) {
            Text(month).font(.caption)
            Text(day).font(.title2.weight(.medium))
        }
        .frame(width: width)
        .padding(.vertical, 6)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(uiColor: .separator), lineWidth: 0.5))
    }
}

private struct RaceSummaryView: View {
    let name: String
    let location: String
    let time: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(name).font(.body.weight(.medium))
            Text("\(location) · 결승")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(time).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
