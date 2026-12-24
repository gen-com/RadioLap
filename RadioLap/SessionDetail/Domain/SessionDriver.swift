//
//  SessionDriver.swift
//  RadioLap
//

import Foundation

/// 한 세션에 참가한 드라이버와 그 결과. 다른 세션에서도 유지되는 드라이버 프로필이 아니다.
nonisolated struct SessionDriver: Identifiable, Hashable, Sendable {
    /// 드라이버 번호. 한 세션 안에서만 유일하므로 다른 화면에서 식별할 때는 세션의 id와 함께 쓴다.
    let driverNumber: Int

    /// 세션 자료가 제공한 이름.
    let name: String

    /// 이름의 약칭. 제공되지 않으면 nil이다.
    let acronym: String?

    /// 해당 세션의 팀 이름. 제공되지 않으면 nil이다.
    let teamName: String?

    /// 세션의 결과. 결과 자료가 없으면 nil이며, 결과는 있지만 순위가 없는 경우와 구분한다.
    let result: SessionResult?

    /// `Identifiable`이 사용하는 식별자. `driverNumber`와 같다.
    var id: Int { driverNumber }
}
