//
//  RaceDetailInteractor.swift
//  RadioLap
//

import Foundation

nonisolated struct RaceDetailInteractor: RaceDetailUseCase {
    private let repository: any RaceDetailRepository

    init(repository: any RaceDetailRepository) {
        self.repository = repository
    }

    @concurrent
    func fetchRaceDetail(race: Race) async throws -> RaceDetail {
        do {
            let candidate = try await repository.fetchRaceDetailCandidate(sessionID: race.sessionID)
            try Task.checkCancellation()

            guard candidate.unmatchedResults.isEmpty else { throw DetailError.unmatchedResults }
            let recordsByNumber = Dictionary(grouping: candidate.drivers, by: \.driverNumber)
            let drivers = try recordsByNumber.values.map(mergeRecords)

            try Task.checkCancellation()
            return RaceDetail(race: race, drivers: drivers)
        } catch {
            try Task.checkCancellation()
            throw error
        }
    }

    private enum DetailError: Error {
        case unmatchedResults
        case emptyName
        case conflictingResults
        case conflictingDrivers
    }

    /// 같은 번호의 레코드들을 참가자 하나로 합친다. 결과나 정규화한 정보가 레코드마다 다르면 실패한다.
    private func mergeRecords(_ records: [RaceDetailCandidate.Driver]) throws -> RaceDriver {
        // 결과는 같은 번호의 모든 레코드에서 모아 비교한다. 하나도 없으면 결과 미제공이다.
        let results = records.flatMap(\.results)
        guard allEqual(results) else { throw DetailError.conflictingResults }

        let drivers = try records.map { try normalizeDriver($0, result: results.first) }
        guard let driver = drivers.first, allEqual(drivers) else { throw DetailError.conflictingDrivers }
        return driver
    }

    /// 레코드 하나를 표시 문자열을 정규화한 참가자로 바꾼다. 정규화한 이름이 비면 실패한다.
    private func normalizeDriver(_ record: RaceDetailCandidate.Driver, result: RaceResult?) throws -> RaceDriver {
        RaceDriver(
            driverNumber: record.driverNumber,
            name: try normalizedName(record.name),
            acronym: normalizedOptional(record.acronym),
            teamName: normalizedOptional(record.teamName),
            result: result
        )
    }

    /// 서로 다른 값이 하나도 없으면 참이다. 비어 있어도 참이다.
    private func allEqual<Value: Equatable>(_ values: [Value]) -> Bool {
        values.allSatisfy { $0 == values.first }
    }

    private func normalizedName(_ value: String) throws -> String {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { throw DetailError.emptyName }
        return normalized
    }

    private func normalizedOptional(_ value: String?) -> String? {
        guard let value else { return nil }
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized.isEmpty ? nil : normalized
    }
}
