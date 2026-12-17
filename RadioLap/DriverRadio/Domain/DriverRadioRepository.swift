//
//  DriverRadioRepository.swift
//  RadioLap
//

import Foundation

/// 한 드라이버의 라디오·랩·순위·스틴트 자료를 외부에서 조회해 Domain 값으로 제공하는 계약.
/// 중복되거나 불완전한 값도 버리거나 고치지 않고 그대로 전달한다. 정리와 상황 연결은 UseCase가 담당한다.
nonisolated protocol DriverRadioRepository: Sendable {
    /// 공개된 라디오 교신을 조회한다. 오디오 주소에 접속하거나 재생할 수 있는지 확인하지 않는다.
    ///
    /// - Parameters:
    ///   - sessionID: 선택한 레이스의 세션 식별자.
    ///   - driverNumber: 선택한 드라이버의 번호.
    /// - Returns: 순서를 보장하지 않는 교신. 공개된 교신이 없으면 빈 배열이다.
    /// - Throws: 조회나 응답의 해석에 실패하거나 자료가 요청한 세션·드라이버와 다르면 오류를 던진다.
    ///   취소는 `CancellationError`로 전달한다.
    func fetchRadioRecords(sessionID: Int, driverNumber: Int) async throws -> [RadioRecord]

    /// 드라이버의 랩 기록을 조회한다.
    ///
    /// - Parameters:
    ///   - sessionID: 선택한 레이스의 세션 식별자.
    ///   - driverNumber: 선택한 드라이버의 번호.
    /// - Returns: 순서를 보장하지 않는 랩 기록. 시작 시각이나 소요 시간이 없는 랩도 포함한다.
    ///   기록이 없으면 빈 배열이다.
    /// - Throws: 조회나 응답의 해석에 실패하거나 자료가 요청한 세션·드라이버와 다르면 오류를 던진다.
    ///   취소는 `CancellationError`로 전달한다.
    func fetchLaps(sessionID: Int, driverNumber: Int) async throws -> [DriverLap]

    /// 드라이버의 순위 변화 기록을 조회한다.
    ///
    /// - Parameters:
    ///   - sessionID: 선택한 레이스의 세션 식별자.
    ///   - driverNumber: 선택한 드라이버의 번호.
    /// - Returns: 순서를 보장하지 않는 순위 기록. 기록이 없으면 빈 배열이다.
    /// - Throws: 조회나 응답의 해석에 실패하거나 자료가 요청한 세션·드라이버와 다르면 오류를 던진다.
    ///   취소는 `CancellationError`로 전달한다.
    func fetchPositions(sessionID: Int, driverNumber: Int) async throws -> [DriverPosition]

    /// 드라이버의 스틴트 기록을 조회한다.
    ///
    /// - Parameters:
    ///   - sessionID: 선택한 레이스의 세션 식별자.
    ///   - driverNumber: 선택한 드라이버의 번호.
    /// - Returns: 순서를 보장하지 않는 스틴트 기록. 랩 범위나 컴파운드가 없는 스틴트도 포함한다.
    ///   기록이 없으면 빈 배열이다.
    /// - Throws: 조회나 응답의 해석에 실패하거나 자료가 요청한 세션·드라이버와 다르면 오류를 던진다.
    ///   취소는 `CancellationError`로 전달한다.
    func fetchStints(sessionID: Int, driverNumber: Int) async throws -> [DriverStint]
}
