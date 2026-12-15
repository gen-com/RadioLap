//
//  OpenF1RaceDetailCandidateDecoder.swift
//  RadioLap
//

import Foundation

/// OpenF1 형식의 참가자·결과 응답을 해석하고 연결해 정제 전 후보로 변환한다.
nonisolated struct OpenF1RaceDetailCandidateDecoder: Sendable {
    /// 응답을 해석할 수 없거나 요청한 세션과 다른 레코드가 있으면 오류를 던진다.
    func decode(drivers: Data, results: Data, sessionID: Int) throws -> RaceDetailCandidate {
        let decoded = try decodeResponses(driversData: drivers, resultsData: results)
        try validateSessionKeys(sessionID: sessionID, drivers: decoded.drivers, results: decoded.results)
        return mapCandidate(drivers: decoded.drivers, results: decoded.results)
    }

    private func decodeResponses(
        driversData: Data, resultsData: Data
    ) throws -> (drivers: [OpenF1DriverDTO], results: [OpenF1SessionResultDTO]) {
        let decoder = JSONDecoder()
        let drivers = try decoder.decode([OpenF1DriverDTO].self, from: driversData)
        let results = try decoder.decode([OpenF1SessionResultDTO].self, from: resultsData)
        return (drivers, results)
    }

    /// 요청한 세션과 다른 session_key의 레코드가 하나라도 있으면 실패한다.
    private func validateSessionKeys(
        sessionID: Int, drivers: [OpenF1DriverDTO], results: [OpenF1SessionResultDTO]
    ) throws {
        let sessionKeys = drivers.map(\.sessionKey) + results.map(\.sessionKey)
        guard sessionKeys.allSatisfy({ $0 == sessionID }) else { throw URLError(.badServerResponse) }
    }

    /// 결과를 드라이버 번호로 참가자에 연결하고, 참가자가 없는 결과는 미연결로 보존한다.
    private func mapCandidate(
        drivers: [OpenF1DriverDTO], results: [OpenF1SessionResultDTO]
    ) -> RaceDetailCandidate {
        let driverNumbers = Set(drivers.map(\.driverNumber))
        let resultsByNumber = Dictionary(grouping: results, by: \.driverNumber)
            .mapValues { $0.map(raceResult(from:)) }
        // 같은 번호의 참가자가 중복되어도 각각에 모든 결과를 연결한다.
        let participants = drivers.map { driver in
            RaceDetailCandidate.Driver(
                driverNumber: driver.driverNumber,
                name: driver.fullName,
                acronym: driver.nameAcronym,
                teamName: driver.teamName,
                results: resultsByNumber[driver.driverNumber] ?? []
            )
        }
        let unmatched = results.filter { !driverNumbers.contains($0.driverNumber) }.map {
            RaceDetailCandidate.UnmatchedResult(driverNumber: $0.driverNumber, result: raceResult(from: $0))
        }
        return RaceDetailCandidate(drivers: participants, unmatchedResults: unmatched)
    }

    private func raceResult(from result: OpenF1SessionResultDTO) -> RaceResult {
        RaceResult(
            position: result.position,
            didNotFinish: result.dnf,
            didNotStart: result.dns,
            isDisqualified: result.dsq
        )
    }
}
