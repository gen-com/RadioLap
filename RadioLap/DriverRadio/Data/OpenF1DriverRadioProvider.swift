//
//  OpenF1DriverRadioProvider.swift
//  RadioLap
//

import Foundation

/// 요청 세션·드라이버의 자료를 실제 API에서 독립적으로 조회한다.
nonisolated struct OpenF1DriverRadioProvider: DriverRadioRepository {
    private let client: OpenF1Client

    init(client: OpenF1Client) {
        self.client = client
    }

    @concurrent
    func fetchRadioRecords(sessionID: Int, driverNumber: Int) async throws -> [RadioRecord] {
        try await records(OpenF1TeamRadioDTO.self, sessionID: sessionID, driverNumber: driverNumber, path: .teamRadio) { record in
            RadioRecord(recordedAt: record.date, recordingURL: record.recordingURL)
        }
    }

    @concurrent
    func fetchLaps(sessionID: Int, driverNumber: Int) async throws -> [DriverLap] {
        try await records(OpenF1LapDTO.self, sessionID: sessionID, driverNumber: driverNumber, path: .laps) { record in
            DriverLap(number: record.lapNumber, startsAt: record.dateStart, duration: record.lapDuration)
        }
    }

    @concurrent
    func fetchPositions(sessionID: Int, driverNumber: Int) async throws -> [DriverPosition] {
        try await records(OpenF1PositionDTO.self, sessionID: sessionID, driverNumber: driverNumber, path: .position) { record in
            DriverPosition(recordedAt: record.date, position: record.position)
        }
    }

    @concurrent
    func fetchStints(sessionID: Int, driverNumber: Int) async throws -> [DriverStint] {
        try await records(OpenF1StintDTO.self, sessionID: sessionID, driverNumber: driverNumber, path: .stints) { record in
            DriverStint(startLap: record.lapStart, endLap: record.lapEnd, compound: record.compound)
        }
    }

    private func records<Record: OpenF1DriverRecordDTO, Value: Sendable>(
        _ type: Record.Type, sessionID: Int, driverNumber: Int, path: OpenF1Request.Path,
        transform: (Record) -> Value
    ) async throws -> [Value] {
        do {
            try Task.checkCancellation()
            let data = try await request(path, sessionID: sessionID, driverNumber: driverNumber)
            try Task.checkCancellation()
            let records = try JSONDecoder.driverRadioResponses().decode([Record].self, from: data)
            try validateRequestTarget(records, sessionID: sessionID, driverNumber: driverNumber)
            let result = records.map(transform)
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

    /// 요청한 세션·드라이버와 다른 레코드가 하나라도 있으면 실패한다.
    private func validateRequestTarget<Record: OpenF1DriverRecordDTO>(
        _ records: [Record], sessionID: Int, driverNumber: Int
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
