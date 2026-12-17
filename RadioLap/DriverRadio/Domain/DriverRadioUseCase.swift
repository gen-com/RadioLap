//
//  DriverRadioUseCase.swift
//  RadioLap
//

import Foundation

/// 한 드라이버의 라디오·랩·순위·스틴트 자료를 정리하고, 교신 무렵의 상황을 연결하는 계약.
nonisolated protocol DriverRadioUseCase: Sendable {
    /// 공개된 라디오 교신을 조회한다.
    ///
    /// - Parameters:
    ///   - sessionID: 선택한 레이스의 세션 식별자.
    ///   - driverNumber: 선택한 드라이버의 번호.
    /// - Returns: 중복되지 않는 교신. 기록 시각순이며, 시각이 같으면 URL 문자열순이다.
    ///   공개된 교신이 없으면 빈 배열이다.
    /// - Throws: Repository의 오류를 그대로 전달한다. 취소는 `CancellationError`로 전달한다.
    func fetchRadioRecords(sessionID: Int, driverNumber: Int) async throws -> [RadioRecord]

    /// 드라이버의 랩 기록을 조회한다.
    ///
    /// - Parameters:
    ///   - sessionID: 선택한 레이스의 세션 식별자.
    ///   - driverNumber: 선택한 드라이버의 번호.
    /// - Returns: 랩 번호가 중복되지 않는 기록. 시간이 불완전한 랩도 포함하며 순서는 보장하지 않는다.
    ///   기록이 없으면 빈 배열이다.
    /// - Throws: 같은 랩 번호의 값이 충돌하면 오류를 던진다.
    ///   Repository의 오류는 그대로 전달하고, 취소는 `CancellationError`로 전달한다.
    func fetchLaps(sessionID: Int, driverNumber: Int) async throws -> [DriverLap]

    /// 드라이버의 순위 변화 기록을 조회한다.
    ///
    /// - Parameters:
    ///   - sessionID: 선택한 레이스의 세션 식별자.
    ///   - driverNumber: 선택한 드라이버의 번호.
    /// - Returns: 기록 시각이 중복되지 않는 순위. 순서는 보장하지 않는다. 기록이 없으면 빈 배열이다.
    /// - Throws: 같은 시각의 순위가 충돌하면 오류를 던진다.
    ///   Repository의 오류는 그대로 전달하고, 취소는 `CancellationError`로 전달한다.
    func fetchPositions(sessionID: Int, driverNumber: Int) async throws -> [DriverPosition]

    /// 드라이버의 스틴트 기록을 조회한다.
    ///
    /// - Parameters:
    ///   - sessionID: 선택한 레이스의 세션 식별자.
    ///   - driverNumber: 선택한 드라이버의 번호.
    /// - Returns: 컴파운드의 공백을 정리한, 중복되지 않는 스틴트. 불완전하거나 겹치는 범위도 포함하며
    ///   순서는 보장하지 않는다. 기록이 없으면 빈 배열이다.
    /// - Throws: Repository의 오류를 그대로 전달한다. 취소는 `CancellationError`로 전달한다.
    func fetchStints(sessionID: Int, driverNumber: Int) async throws -> [DriverStint]

    /// 조회를 마친 자료만으로 라디오 기록 시각의 상황을 연결한다.
    /// 세 자료는 같은 세션·드라이버의 것이어야 한다. `nil`은 아직 성공한 자료가 없음을,
    /// 빈 배열은 조회했지만 기록이 없음을 뜻한다.
    ///
    /// - Parameters:
    ///   - recordedAt: 라디오 기록의 절대 시각. 실제 발화 시각과 다를 수 있다.
    ///   - laps: `fetchLaps`로 얻은 랩 기록.
    ///   - positions: `fetchPositions`로 얻은 순위 기록.
    ///   - stints: `fetchStints`로 얻은 스틴트 기록.
    /// - Returns: 랩·순위·타이어의 연결 결과. 입력 배열의 순서와 관계없이 같다.
    ///   연결하지 못한 항목은 오류를 던지지 않고 그 사유를 결과에 담는다.
    func resolveContext(
        recordedAt: Date,
        laps: [DriverLap]?,
        positions: [DriverPosition]?,
        stints: [DriverStint]?
    ) -> RadioContext
}
