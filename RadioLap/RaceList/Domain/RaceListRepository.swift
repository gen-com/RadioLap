//
//  RaceListRepository.swift
//  RadioLap
//

import Foundation

/// 외부 자료를 조회·해석·연결하여 정제 전 후보를 제공한다.
/// 목록의 선별·정제·정렬은 UseCase가 담당한다.
nonisolated protocol RaceListRepository: Sendable {
    /// 지정한 시즌의 세션을 연결된 대회 정보와 함께 정제 전 후보로 제공한다.
    /// 정보가 누락되거나 중복·충돌하는 후보도 버리지 않고 그대로 전달한다.
    ///
    /// - Parameter year: 자료를 요청할 시즌 연도.
    /// - Returns: 순서를 보장하지 않는 후보 배열. 제공할 후보가 없으면 빈 배열이다.
    /// - Throws: 조회에 실패하거나 응답에 해석할 수 없는 값이 하나라도 있으면 오류를 던지며, 빈 배열로 바꾸지 않는다.
    ///   취소는 `CancellationError`로 전달한다.
    func fetchRaceCandidates(year: Int) async throws -> [RaceCandidate]
}
