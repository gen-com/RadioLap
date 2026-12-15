//
//  RaceDetailRepository.swift
//  RadioLap
//

import Foundation

/// 자료를 조회·해석·연결하여 상세 구성 전 후보를 제공한다.
nonisolated protocol RaceDetailRepository: Sendable {
    /// 요청한 세션의 참가자와 결과를 드라이버 번호로 연결해 정제 전 후보로 제공한다.
    /// 중복된 레코드와 정규화하지 않은 값을 버리거나 고치지 않고 그대로 전달한다.
    ///
    /// - Parameter sessionID: 목록에서 선택한 레이스의 세션 식별자.
    /// - Returns: 순서를 보장하지 않는 후보. 참가자가 없는 결과는 `unmatchedResults`에 담는다.
    ///   참가자와 결과가 모두 없으면 빈 후보이다.
    /// - Throws: 조회나 응답의 해석에 실패하거나 자료가 요청한 세션과 다르면 오류를 던진다.
    ///   취소는 `CancellationError`로 전달한다.
    func fetchRaceDetailCandidate(sessionID: Int) async throws -> RaceDetailCandidate
}
