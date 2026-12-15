//
//  RaceListUseCase.swift
//  RadioLap
//

import Foundation

/// Repository의 후보를 선별·정제하여 최신순 레이스 목록을 제공하는 계약.
nonisolated protocol RaceListUseCase: Sendable {
    /// 지정한 시즌에서 취소되지 않고 기준 시각 전에 종료한 레이스를 조회한다.
    /// 정보가 부족하거나 값이 충돌하는 후보는 제외하며, 이를 조회 실패로 처리하지 않는다.
    ///
    /// - Parameters:
    ///   - year: 조회할 시즌 연도.
    ///   - endedBefore: 종료 판단 기준인 절대 시각. 이 시각에 종료한 레이스는 제외한다.
    /// - Returns: sessionID가 중복되지 않는 레이스 배열.
    ///   시작 시각 내림차순, 동률이면 sessionID 오름차순이다. 해당하는 레이스가 없으면 빈 배열이다.
    /// - Throws: Repository의 오류를 그대로 전달한다. 취소는 `CancellationError`로 전달한다.
    func fetchRaces(
        year: Int,
        endedBefore: Date
    ) async throws -> [Race]
}
