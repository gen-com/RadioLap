//
//  SessionDriverGroupsView.swift
//  RadioLap
//

import SwiftUI

struct SessionDriverGroupsView: View {
    let groups: [SessionDriverGroup]
    let sessionKind: SessionKind

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("드라이버 순위")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("\(rankingBasis) · \(driverCount)명")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(groups, id: \.kind) { group in
                    SessionDriverGroupView(group: group)
                }
            }
        }
    }

    private var driverCount: Int {
        groups.reduce(0) { $0 + $1.drivers.count }
    }

    /// 순위가 무엇의 순서인지 나타내는 문구.
    private var rankingBasis: String {
        switch sessionKind {
        case .race, .sprint: "도착 순서"
        case .practice1, .practice2, .practice3, .sprintQualifying, .qualifying: "랩 타임 순서"
        }
    }
}

private struct SessionDriverGroupView: View {
    let group: SessionDriverGroup

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch group.kind {
            case .ranked:
                EmptyView()
            case .unranked:
                SessionDriverGroupHeaderView(
                    title: "순위 없음 · \(group.drivers.count)명",
                    description: "제공된 순위가 없어 별도로 표시합니다."
                )
            case .resultsUnavailable:
                SessionDriverGroupHeaderView(
                    title: "결과 미제공 · \(group.drivers.count)명",
                    description: "아직 결과가 제공되지 않았습니다"
                )
            }
            ForEach(group.drivers) { driver in
                SessionDriverRowView(driver: driver)
                Divider()
            }
        }
    }
}

private struct SessionDriverGroupHeaderView: View {
    let title: String
    let description: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 28)
        .padding(.bottom, 8)
    }
}
