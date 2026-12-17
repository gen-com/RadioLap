//
//  RadioContextView.swift
//  RadioLap
//

import SwiftUI

struct RadioContextView: View {
    @Environment(\.timeZone) private var timeZone

    let context: RadioContext
    let recordedAt: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("기록 시각 주변의 상황").font(.headline).accessibilityAddTraits(.isHeader)
            Text("라디오 기록 시각은 실제 발화 시각과 다를 수 있습니다.")
                .font(.caption).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 16) {
                contextItem("랩", value: lapSummary)
                contextItem("순위", value: positionSummary)
                contextItem("타이어", value: tyreSummary)
            }
        }
    }

    private func contextItem(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.body)
        }
        .accessibilityElement(children: .combine)
    }

    private var lapSummary: String {
        switch context.lap {
        case .current(let number, _, _): "\(number)랩"
        case .lastCompleted(let number, let end):
            "마지막 확인 · \(number)랩\n종료 후 \(Duration.seconds(recordedAt.timeIntervalSince(end)).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated))) 경과"
        case .unavailable: "연결할 정보 없음"
        case .conflicting: "정보를 확정할 수 없음 · 랩 구간 충돌"
        case .notLoaded: "랩 자료 미준비"
        }
    }

    private var positionSummary: String {
        switch context.position {
        case .recorded(let position, let date): "\(position)위 · \(timestamp(date)) 기록"
        case .unavailable: "연결할 정보 없음"
        case .notLoaded: "순위 자료 미준비"
        }
    }

    private var tyreSummary: String {
        switch context.tyre {
        case .current(let compound): compound
        case .lastCompleted(let compound): "마지막 확인 · \(compound)"
        case .unavailable: "연결할 정보 없음"
        case .conflicting: "정보를 확정할 수 없음 · 컴파운드 충돌"
        case .incomplete: "정보를 확정할 수 없음 · 컴파운드 누락"
        case .lapUnavailable: "타이어를 연결하려면 랩 정보가 필요합니다"
        case .stintsNotLoaded: "타이어 자료 미준비"
        }
    }

    private func timestamp(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .numeric, time: .standard, timeZone: timeZone))
    }
}
