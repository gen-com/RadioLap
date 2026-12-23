//
//  Meeting.swift
//  RadioLap
//

import Foundation

/// 여러 세션으로 이루어진 그랑프리 주말. 목록의 한 항목이다.
nonisolated struct Meeting: Identifiable, Hashable, Sendable {
    /// 대회의 고유 식별자. 이름이 같은 대회도 구분한다.
    let id: Int

    /// 목록에 표시할 대회 이름.
    let name: String

    /// 대회가 열리는 장소.
    let location: String

    /// 대회가 시작하는 절대 시각. 최신순 정렬의 기준이며, 표시할 때 기기 시간대를 적용한다.
    let startsAt: Date

    /// 대회가 끝나는 절대 시각. 표시할 때 기기 시간대를 적용한다.
    let endsAt: Date

    /// 대회에 속한 세션. Repository의 결과에서는 순서를 보장하지 않고, UseCase의 결과에서는 진행 순이다.
    let sessions: [Session]
}
