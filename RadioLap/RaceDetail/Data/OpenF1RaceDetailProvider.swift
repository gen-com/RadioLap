//
//  OpenF1RaceDetailProvider.swift
//  RadioLap
//

import Foundation

/// 실제 API에서 자료를 조회하여 Repository 계약에 맞게 반환한다.
nonisolated struct OpenF1RaceDetailProvider: RaceDetailRepository {
    private let client: OpenF1Client

    init(client: OpenF1Client) {
        self.client = client
    }

    @concurrent
    func fetchRaceDetailCandidate(sessionID: Int) async throws -> RaceDetailCandidate {
        do {
            try Task.checkCancellation()
            let responses = try await requestResponses(sessionID: sessionID)
            try Task.checkCancellation()
            let drivers = try Self.decodeRecords(OpenF1DriverDTO.self, from: responses.drivers)
            let results = try Self.decodeRecords(OpenF1SessionResultDTO.self, from: responses.results)
            try validateSessionKeys(sessionID: sessionID, drivers: drivers, results: results)
            let candidate = mapCandidate(drivers: drivers, results: results)
            try Task.checkCancellation()
            return candidate
        } catch {
            throw cancellationPrioritized(error)
        }
    }

    /// 참가자와 결과 자료를 순차 요청한다.
    private func requestResponses(sessionID: Int) async throws -> (drivers: Data, results: Data) {
        let query = SessionQuery(sessionKey: sessionID)
        let drivers = try await client.request(OpenF1Request(path: .drivers, query: query))
        let results = try await client.request(OpenF1Request(path: .sessionResult, query: query))
        return (drivers, results)
    }

    /// 취소된 작업은 다른 오류보다 취소를 우선하고, 전송 계층의 취소도 CancellationError로 통일한다.
    private func cancellationPrioritized(_ error: any Error) -> any Error {
        let isCancellation = error is CancellationError || (error as? URLError)?.code == .cancelled
        return Task.isCancelled || isCancellation ? CancellationError() : error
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
            RaceDetailCandidate.Driver(driverNumber: driver.driverNumber, name: driver.fullName,
                                       acronym: driver.nameAcronym, teamName: driver.teamName,
                                       results: resultsByNumber[driver.driverNumber] ?? [])
        }
        let unmatched = results.filter { !driverNumbers.contains($0.driverNumber) }.map {
            RaceDetailCandidate.UnmatchedResult(driverNumber: $0.driverNumber, result: raceResult(from: $0))
        }
        return RaceDetailCandidate(drivers: participants, unmatchedResults: unmatched)
    }

    private func raceResult(from result: OpenF1SessionResultDTO) -> RaceResult {
        RaceResult(position: result.position, didNotFinish: result.dnf,
                   didNotStart: result.dns, isDisqualified: result.dsq)
    }

    private static func decodeRecords<Record: Decodable>(
        _ type: Record.Type, from data: Data
    ) throws -> [Record] {
        try JSONDecoder().decode([Record].self, from: data)
    }
}

private nonisolated struct SessionQuery: Encodable, Sendable {
    let sessionKey: Int

    private enum CodingKeys: String, CodingKey {
        case sessionKey = "session_key"
    }
}
