//
//  SessionResult.swift
//  RadioLap
//

import Foundation

/// 한 드라이버의 세션 결과. 순위와 세 상태는 독립적이며 한쪽으로 다른 쪽을 추정하지 않는다.
nonisolated struct SessionResult: Hashable, Sendable {
    /// 결과의 순위. 레이스와 스프린트는 도착 순서, 연습과 예선은 랩 타임 순서다.
    /// 순위가 없거나 정수가 아니면 nil이다.
    let position: Int?

    /// 세션을 끝까지 치르지 못했는지 여부. true여도 순위가 있을 수 있다.
    let didNotFinish: Bool

    /// 출발하지 않았는지 여부.
    let didNotStart: Bool

    /// 실격되었는지 여부.
    let isDisqualified: Bool
}
