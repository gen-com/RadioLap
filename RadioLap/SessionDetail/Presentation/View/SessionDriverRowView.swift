//
//  SessionDriverRowView.swift
//  RadioLap
//

import SwiftUI

struct SessionDriverRowView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric private var positionWidth = 32

    let driver: SessionDriver

    var body: some View {
        HStack(spacing: 12) {
            contentLayout {
                HStack(spacing: 12) {
                    Text(driver.result?.position.map(String.init) ?? "—")
                        .font(.title2.weight(.medium))
                        .monospacedDigit()
                        .frame(minWidth: positionWidth)
                    if let acronym = driver.acronym {
                        SessionDriverAcronymView(acronym: acronym)
                    }
                }
                SessionDriverSummaryView(name: driver.name, teamName: teamName, statusLabels: statusLabels)
            }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(([positionLabel, driver.name, teamName] + statusLabels).joined(separator: ", "))
        .accessibilityIdentifier("sessionDetail.driver.\(driver.driverNumber)")
    }

    /// 글자가 아주 크면 이름이 좁은 폭에서 끊기지 않도록 순위 아래에 둔다.
    private var contentLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    private var teamName: String {
        driver.teamName ?? "팀 정보 없음"
    }

    private var positionLabel: String {
        guard let result = driver.result else { return "결과 미제공" }
        return result.position.map { "\($0)위" } ?? "순위 없음"
    }

    private var statusLabels: [String] {
        guard let result = driver.result else { return [] }
        return [
            result.didNotFinish ? "DNF · 미완주" : nil,
            result.didNotStart ? "DNS · 미출발" : nil,
            result.isDisqualified ? "DSQ · 실격" : nil
        ].compactMap { $0 }
    }
}

private struct SessionDriverAcronymView: View {
    @ScaledMetric private var size = 42

    let acronym: String

    var body: some View {
        Text(acronym)
            .font(.caption)
            .padding(8)
            .frame(minWidth: size, minHeight: size)
            .background(Color(.secondarySystemBackground), in: Capsule())
    }
}

private struct SessionDriverSummaryView: View {
    let name: String
    let teamName: String
    let statusLabels: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(name).font(.body.weight(.medium))
            Text(teamName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !statusLabels.isEmpty {
                Text(statusLabels.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}
