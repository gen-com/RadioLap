//
//  DemoRaceDetailProvider.swift
//  RadioLap
//

import Foundation

/// 요청 세션의 참가자·결과 저장 자료를 연결하여 정제 전 상세 후보로 변환한다.
nonisolated struct DemoRaceDetailProvider: RaceDetailRepository {
    private let loadResponses: @Sendable (Int) async throws -> (drivers: Data, results: Data)

    /// 요청 세션에 맞는 원본 자료 공급 함수를 주입한다.
    init(loadResponses: @escaping @Sendable (Int) async throws -> (drivers: Data, results: Data)) {
        self.loadResponses = loadResponses
    }

    /// 세션별 리소스 이름으로 번들의 참가자·결과 자료를 읽는다. 초기화 자체로 조회하지 않는다.
    init(bundle: Bundle, sessionResources: [Int: (drivers: String, results: String)]) {
        self.init { sessionID in
            guard let names = sessionResources[sessionID],
                  let drivers = bundle.url(forResource: names.drivers, withExtension: "json"),
                  let results = bundle.url(forResource: names.results, withExtension: "json")
            else { throw CocoaError(.fileNoSuchFile) }
            let driversData = try Data(contentsOf: drivers)
            try Task.checkCancellation()
            return (driversData, try Data(contentsOf: results))
        }
    }

    /// 요청 세션의 자료를 해석하고 중복과 연결 부재를 보존한 후보를 반환한다.
    /// - Parameter sessionID: 목록에서 선택한 세션 식별자.
    /// - Returns: 정제 전 참가자와 미연결 결과. 반환 순서는 보장하지 않는다.
    /// - Throws: 자료 읽기·해석·연결 오류 또는 CancellationError.
    @concurrent
    func fetchRaceDetailCandidate(sessionID: Int) async throws -> RaceDetailCandidate {
        do {
            try Task.checkCancellation()
            let responses = try await loadResponses(sessionID)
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
