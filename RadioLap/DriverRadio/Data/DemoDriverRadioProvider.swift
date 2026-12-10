//
//  DemoDriverRadioProvider.swift
//  RadioLap
//

import Foundation

/// 저장된 세션 자료에서 지원 드라이버의 기록을 제공한다.
nonisolated struct DemoDriverRadioProvider: DriverRadioRepository {
    private let supportedDriversBySession: [Int: Set<Int>]
    private let loadRadioRecords: @Sendable (Int) async throws -> Data
    private let loadLaps: @Sendable (Int) async throws -> Data
    private let loadPositions: @Sendable (Int) async throws -> Data
    private let loadStints: @Sendable (Int) async throws -> Data

    init(supportedDriversBySession: [Int: Set<Int>],
         loadRadioRecords: @escaping @Sendable (Int) async throws -> Data,
         loadLaps: @escaping @Sendable (Int) async throws -> Data,
         loadPositions: @escaping @Sendable (Int) async throws -> Data,
         loadStints: @escaping @Sendable (Int) async throws -> Data) {
        self.supportedDriversBySession = supportedDriversBySession
        self.loadRadioRecords = loadRadioRecords
        self.loadLaps = loadLaps
        self.loadPositions = loadPositions
        self.loadStints = loadStints
    }

    /// 저장된 세션 전체 원본을 사용한다. 초기화 시 파일을 읽지 않는다.
    init(bundle: Bundle) {
        self.init(
            supportedDriversBySession: [11388: [1, 3, 5, 6, 10, 11, 12, 14, 16, 18, 23, 27, 30, 31, 41, 43, 44, 55, 63, 77, 81, 87]],
            loadRadioRecords: { try Self.read("team_radio-\($0)", bundle: bundle) },
            loadLaps: { try Self.read("laps-\($0)", bundle: bundle) },
            loadPositions: { try Self.read("position-\($0)", bundle: bundle) },
            loadStints: { try Self.read("stints-\($0)", bundle: bundle) })
    }

    @concurrent
    func fetchRadioRecords(sessionID: Int, driverNumber: Int) async throws -> [RadioRecord] {
        try await records(OpenF1TeamRadioDTO.self, sessionID: sessionID, driverNumber: driverNumber, load: loadRadioRecords) { record in
            RadioRecord(recordedAt: record.date, recordingURL: record.recordingURL)
        }
    }

    @concurrent
    func fetchLaps(sessionID: Int, driverNumber: Int) async throws -> [DriverLap] {
        try await records(OpenF1LapDTO.self, sessionID: sessionID, driverNumber: driverNumber, load: loadLaps) { record in
            DriverLap(number: record.lapNumber, startsAt: record.dateStart, duration: record.lapDuration)
        }
    }

    @concurrent
    func fetchPositions(sessionID: Int, driverNumber: Int) async throws -> [DriverPosition] {
        try await records(OpenF1PositionDTO.self, sessionID: sessionID, driverNumber: driverNumber, load: loadPositions) { record in
            DriverPosition(recordedAt: record.date, position: record.position)
        }
    }

    @concurrent
    func fetchStints(sessionID: Int, driverNumber: Int) async throws -> [DriverStint] {
        try await records(OpenF1StintDTO.self, sessionID: sessionID, driverNumber: driverNumber, load: loadStints) { record in
            DriverStint(startLap: record.lapStart, endLap: record.lapEnd, compound: record.compound)
        }
    }

    private func records<Record: OpenF1DriverRecordDTO, Value: Sendable>(
        _ type: Record.Type, sessionID: Int, driverNumber: Int, load: @Sendable (Int) async throws -> Data,
        transform: (Record) -> Value
    ) async throws -> [Value] {
        do {
            try Task.checkCancellation()
            try validateSupport(sessionID: sessionID, driverNumber: driverNumber)
            let data = try await load(sessionID)
            try Task.checkCancellation()
            let rows = try identifiedRows(in: data)
            try validateSessionKeys(rows, sessionID: sessionID)
            let selected = rows.filter { $0.identity.driverNumber == driverNumber }
            let result = try decodeRecords(Record.self, from: selected).map(transform)
            try Task.checkCancellation()
            return result
        } catch {
            throw cancellationPrioritized(error)
        }
    }

    /// 데모가 지원하지 않는 세션·드라이버는 자료 미지원으로 실패한다.
    private func validateSupport(sessionID: Int, driverNumber: Int) throws {
        guard supportedDriversBySession[sessionID]?.contains(driverNumber) == true
        else { throw URLError(.resourceUnavailable) }
    }

    /// 식별자를 해석한 레코드와 그 원본.
    private struct IdentifiedRow {
        let identity: RecordIdentity
        let data: Data
    }

    /// 파일 전체를 레코드로 나누고 각 레코드의 식별자를 해석한다. 사용 필드는 해석하지 않는다.
    private func identifiedRows(in data: Data) throws -> [IdentifiedRow] {
        guard let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        else { throw URLError(.badServerResponse) }
        let decoder = JSONDecoder.driverRadioResponses()
        return try rows.map { row in
            let rowData = try JSONSerialization.data(withJSONObject: row)
            return IdentifiedRow(identity: try decoder.decode(RecordIdentity.self, from: rowData), data: rowData)
        }
    }

    /// 요청한 세션과 다른 session_key의 레코드가 하나라도 있으면 실패한다.
    private func validateSessionKeys(_ rows: [IdentifiedRow], sessionID: Int) throws {
        guard rows.allSatisfy({ $0.identity.sessionKey == sessionID }) else { throw URLError(.badServerResponse) }
    }

    /// 선택한 레코드의 사용 필드를 DTO로 해석한다.
    private func decodeRecords<Record: Decodable>(
        _ type: Record.Type, from rows: [IdentifiedRow]
    ) throws -> [Record] {
        let decoder = JSONDecoder.driverRadioResponses()
        return try rows.map { try decoder.decode(Record.self, from: $0.data) }
    }

    /// 취소된 작업은 다른 오류보다 취소를 우선하고, 전송 계층의 취소도 CancellationError로 통일한다.
    private func cancellationPrioritized(_ error: any Error) -> any Error {
        let isCancellation = error is CancellationError || (error as? URLError)?.code == .cancelled
        return Task.isCancelled || isCancellation ? CancellationError() : error
    }

    private struct RecordIdentity: Decodable {
        let sessionKey: Int
        let driverNumber: Int

        private enum CodingKeys: String, CodingKey {
            case sessionKey = "session_key"
            case driverNumber = "driver_number"
        }
    }

    private static func read(_ name: String, bundle: Bundle) throws -> Data {
        guard let url = bundle.url(forResource: name, withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        return try Data(contentsOf: url)
    }
}
