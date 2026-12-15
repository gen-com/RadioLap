//
//  RaceDetailUseCase.swift
//  RadioLap
//

import Foundation

/// 정제 전 후보를 검증·정리하여 선택한 한 레이스의 상세를 제공한다.
nonisolated protocol RaceDetailUseCase: Sendable {
    /// 선택한 레이스의 참가자를 정규화하고 같은 번호의 중복을 합쳐 상세로 제공한다.
    /// 참가자와 결과가 어긋나거나 값이 충돌하면 일부만 반환하지 않고 실패한다.
    ///
    /// - Parameter race: 목록에서 선택한 레이스. 반환하는 상세에 그대로 담는다.
    /// - Returns: 입력 레이스와 번호가 중복되지 않는 참가자. 참가자의 순서는 보장하지 않는다.
    ///   참가자와 결과가 모두 없으면 참가자가 빈 상세이다.
    /// - Throws: 미연결 결과, 필수 이름 부재, 값 충돌이 있으면 오류를 던진다.
    ///   Repository의 오류는 그대로 전달하고, 취소는 `CancellationError`로 전달한다.
    func fetchRaceDetail(race: Race) async throws -> RaceDetail
}
