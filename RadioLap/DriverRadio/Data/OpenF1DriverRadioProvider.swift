//
//  OpenF1DriverRadioProvider.swift
//  RadioLap
//

import Foundation

nonisolated struct OpenF1DriverRadioProvider: DriverRadioRepository {
    private let client: OpenF1Client

    init(client: OpenF1Client) {
        self.client = client
    }

    @concurrent
    func fetchRadioRecords(sessionID: Int, driverNumber: Int) async throws -> [RadioRecord] {
        try await records(OpenF1TeamRadioDTO.self, sessionID: sessionID, driverNumber: driverNumber, path: .teamRadio)
    }

    @concurrent
    func fetchLaps(sessionID: Int, driverNumber: Int) async throws -> [DriverLap] {
        try await records(OpenF1LapDTO.self, sessionID: sessionID, driverNumber: driverNumber, path: .laps)
    }

    @concurrent
    func fetchPositions(sessionID: Int, driverNumber: Int) async throws -> [DriverPosition] {
        try await records(OpenF1PositionDTO.self, sessionID: sessionID, driverNumber: driverNumber, path: .position)
    }

    @concurrent
    func fetchStints(sessionID: Int, driverNumber: Int) async throws -> [DriverStint] {
        try await records(OpenF1StintDTO.self, sessionID: sessionID, driverNumber: driverNumber, path: .stints)
    }

    private func records<Record: OpenF1DriverRecordDTO>(
        _ type: Record.Type,
        sessionID: Int,
        driverNumber: Int,
        path: OpenF1Request.Path
    ) async throws -> [Record.DomainValue] {
        do {
            let data = try await request(path, sessionID: sessionID, driverNumber: driverNumber)
            try Task.checkCancellation()
            let records = try decodeRecords(Record.self, from: data)
            try validateRequestTarget(records, sessionID: sessionID, driverNumber: driverNumber)
            let result = records.map(\.domainValue)
            try Task.checkCancellation()
            return result
        } catch {
            throw cancellationPrioritized(error)
        }
    }

    /// 요청 세션·드라이버로 걸러 해당 자료를 요청한다.
    private func request(_ path: OpenF1Request.Path, sessionID: Int, driverNumber: Int) async throws -> Data {
        let query = DriverQuery(sessionKey: sessionID, driverNumber: driverNumber)
        return try await client.request(OpenF1Request(path: path, query: query))
    }

    /// 응답의 사용 필드를 DTO로 해석한다.
    private func decodeRecords<Record: Decodable>(_ type: Record.Type, from data: Data) throws -> [Record] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([Record].self, from: data)
    }

    /// 요청한 세션·드라이버와 다른 레코드가 하나라도 있으면 실패한다.
    private func validateRequestTarget<Record: OpenF1DriverRecordDTO>(
        _ records: [Record],
        sessionID: Int,
        driverNumber: Int
    ) throws {
        let matches = records.allSatisfy { $0.sessionKey == sessionID && $0.driverNumber == driverNumber }
        guard matches else { throw URLError(.badServerResponse) }
    }

    /// 취소된 작업은 다른 오류보다 취소를 우선하고, 전송 계층의 취소도 CancellationError로 통일한다.
    private func cancellationPrioritized(_ error: any Error) -> any Error {
        let isCancellation = error is CancellationError || (error as? URLError)?.code == .cancelled
        return Task.isCancelled || isCancellation ? CancellationError() : error
    }
}

private nonisolated struct DriverQuery: Encodable, Sendable {
    let sessionKey: Int
    let driverNumber: Int

    private enum CodingKeys: String, CodingKey {
        case sessionKey = "session_key"
        case driverNumber = "driver_number"
    }
}
