//
//  SessionDetailUseCase.swift
//  RadioLap
//

import Foundation

/// 한 세션의 드라이버를 결과에 따른 순서로 제공하는 계약.
nonisolated protocol SessionDetailUseCase: Sendable {
    /// 지정한 세션의 드라이버를 정렬해 제공한다. 드라이버를 제외하거나 순위를 새로 매기지 않는다.
    ///
    /// - Parameter sessionID: 조회할 세션의 식별자.
    /// - Returns: 순위가 있는 드라이버, 순위가 없는 드라이버, 결과가 없는 드라이버의 순서로 놓인 배열.
    ///   순위가 있으면 순위 오름차순이고, 순위가 같거나 없으면 번호 오름차순이다. 드라이버가 없으면 빈 배열이다.
    /// - Throws: Repository의 오류를 그대로 전달한다. 취소는 `CancellationError`로 전달한다.
    func fetchDrivers(sessionID: Int) async throws -> [SessionDriver]
}
