//
//  SessionKind.swift
//  RadioLap
//

/// 앱이 다루는 세션 종류. 시즌 전 테스트처럼 여기에 없는 종류는 목록에 제공하지 않는다.
nonisolated enum SessionKind: Hashable, Sendable {
    /// 첫 번째 연습.
    case practice1
    /// 두 번째 연습. 스프린트 주말에는 없다.
    case practice2
    /// 세 번째 연습. 스프린트 주말에는 없다.
    case practice3
    /// 스프린트의 출발 순서를 정하는 예선.
    case sprintQualifying
    /// 레이스보다 짧은 거리로 겨루는 경주.
    case sprint
    /// 레이스의 출발 순서를 정하는 예선.
    case qualifying
    /// 대회의 본 경주.
    case race
}
