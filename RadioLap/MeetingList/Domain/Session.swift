//
//  Session.swift
//  RadioLap
//

import Foundation

/// 대회에 속한 연습·예선·경주 한 번. 목록에서 대회를 펼쳤을 때의 항목이다.
nonisolated struct Session: Identifiable, Hashable, Sendable {
    /// 세션의 고유 식별자. 세션의 결과와 라디오를 조회할 때 사용한다.
    let id: Int

    /// 연습·예선·경주를 구분하는 종류.
    let kind: SessionKind

    /// 세션이 속한 대회의 이름.
    let meetingName: String

    /// 세션이 속한 대회의 장소.
    let location: String

    /// 세션 자료가 제공한 시즌 연도. 날짜에서 계산하지 않는다.
    let season: Int

    /// 세션 자체의 취소 여부.
    let isCancelled: Bool

    /// 세션이 시작하는 절대 시각. 표시할 때 기기 시간대를 적용한다.
    let startsAt: Date

    /// 세션이 끝나는 절대 시각. 종료 여부를 판단할 때 사용한다.
    let endsAt: Date
}
