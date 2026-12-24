//
//  SessionDetailRepository.swift
//  RadioLap
//

import Foundation

/// 외부 자료를 조회·해석·연결하여 한 세션의 드라이버와 결과를 제공한다.
/// 보여 줄 순서는 UseCase가 담당한다.
nonisolated protocol SessionDetailRepository: Sendable {
    /// 지정한 세션의 드라이버를 결과와 함께 제공한다. 결과가 없는 드라이버도 포함한다.
    ///
    /// - Parameter sessionID: 자료를 요청할 세션의 식별자.
    /// - Returns: 순서를 보장하지 않는 배열. 드라이버가 없으면 빈 배열이다.
    /// - Throws: 조회에 실패하거나, 필수 값이 없거나, 해석할 수 없는 값 또는 다른 세션의 자료가 하나라도 있으면
    ///   오류를 던지며 일부 결과로 바꾸지 않는다. 취소는 `CancellationError`로 전달한다.
    func fetchDrivers(sessionID: Int) async throws -> [SessionDriver]
}
