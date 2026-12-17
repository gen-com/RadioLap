//
//  RadioContext.swift
//  RadioLap
//

import Foundation

/// 라디오 기록 시각 주변의 상황. 실제 발화 순간의 확정된 상황을 뜻하지 않는다.
nonisolated struct RadioContext: Equatable, Sendable {
    /// 기록 시각에 연결한 현재 랩 또는 마지막 완료 랩.
    let lap: LapContext
    /// 기록 시각 이전 또는 같은 시각의 최신 순위. 랩과 독립적이다.
    let position: PositionContext
    /// 결정된 랩에 연결한 타이어. 기준 랩과 시각은 lap을 함께 사용한다.
    let tyre: TyreContext
}

/// 기록 시각에 연결한 랩, 또는 연결하지 못한 사유.
/// `lastCompleted`는 기록 시각을 포함하는 랩이 없을 때의 가장 최근에 끝난 랩이다.
nonisolated enum LapContext: Equatable, Sendable {
    case current(number: Int)
    case lastCompleted(number: Int, endsAt: Date)
    case unavailable
    case conflicting
    case notLoaded
}

/// 기록 시각에 연결한 순위와 그 순위가 기록된 시각, 또는 연결하지 못한 사유.
nonisolated enum PositionContext: Equatable, Sendable {
    case recorded(position: Int, recordedAt: Date)
    case unavailable
    case notLoaded
}

/// 기준 랩에 연결한 타이어, 또는 연결하지 못한 사유.
/// `lapUnavailable`은 기준 랩을 정하지 못한 경우이고, `unavailable`은 기준 랩의 스틴트가 없는 경우이다.
nonisolated enum TyreContext: Equatable, Sendable {
    case current(compound: String)
    case lastCompleted(compound: String)
    case unavailable
    case conflicting
    case incomplete
    case lapUnavailable
    case stintsNotLoaded
}
