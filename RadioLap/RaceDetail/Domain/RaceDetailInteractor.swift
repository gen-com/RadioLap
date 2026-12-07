//
//  RaceDetailInteractor.swift
//  RadioLap
//

import Foundation

/// 한 레이스의 후보를 검증·정규화하고 충돌 없는 상세를 구성한다.
/// 조회와 검증·정규화·중복 처리는 호출자의 액터를 벗어나 실행한다.
nonisolated struct RaceDetailInteractor: RaceDetailUseCase {
    private let repository: any RaceDetailRepository

    init(repository: any RaceDetailRepository) {
        self.repository = repository
    }

    /// 요청한 레이스의 모든 후보를 확인한 뒤 상세를 반환한다.
    /// - Parameter race: 기본 정보를 보존할 선택 레이스. sessionID를 그대로 Repository에 전달한다.
    /// - Returns: 동일 중복을 합친 상세. 참가자는 비어 있을 수 있으며 순서는 보장하지 않는다.
    /// - Throws: 미연결 결과·필수 이름 부재·값 충돌·조회 오류 또는 CancellationError.
    @concurrent
    func fetchRaceDetail(race: Race) async throws -> RaceDetail {
        do {
            try Task.checkCancellation()
            let candidate = try await repository.fetchRaceDetailCandidate(sessionID: race.sessionID)
            try Task.checkCancellation()
            guard candidate.unmatchedResults.isEmpty else { throw DetailError.unmatchedResults }
            let drivers = try resolveDrivers(candidate.drivers)
            let detail = RaceDetail(race: race, drivers: drivers)
            try Task.checkCancellation()
            return detail
        } catch {
            try Task.checkCancellation()
            throw error
        }
    }

    private enum DetailError: Error {
        case emptyName
        case conflictingRecord(String)
        case unmatchedResults
    }

    /// 같은 드라이버 번호의 레코드를 모아 번호마다 참가자 하나를 구성한다.
    private func resolveDrivers(_ candidates: [RaceDetailCandidate.Driver]) throws -> [RaceDriver] {
        let recordsByNumber = Dictionary(grouping: candidates, by: \.driverNumber)
        return try recordsByNumber.values.compactMap { try mergeDriver($0) }
    }

    /// 같은 번호의 레코드들을 참가자 하나로 합친다. 정규화한 정보나 결과가 서로 다르면 실패한다.
    private func mergeDriver(_ records: [RaceDetailCandidate.Driver]) throws -> RaceDriver? {
        // 같은 번호의 여러 레코드에 나뉜 결과도 함께 비교한다. 빈 배열은 결과를 추가하지 않는다.
        let result = try agreedValue(of: records.flatMap(\.results), conflict: .conflictingRecord("results"))
        let drivers = try records.map { try normalizeDriver($0, result: result) }
        return try agreedValue(of: drivers, conflict: .conflictingRecord("drivers"))
    }

    /// 표시 문자열을 정규화한 참가자를 구성한다. 정규화한 이름이 비면 실패한다.
    private func normalizeDriver(_ record: RaceDetailCandidate.Driver, result: RaceResult?) throws -> RaceDriver {
        RaceDriver(driverNumber: record.driverNumber, name: try normalizedName(record.name),
                   acronym: normalizedOptional(record.acronym),
                   teamName: normalizedOptional(record.teamName), result: result)
    }

    /// 값이 모두 같으면 그 값, 비어 있으면 nil이다. 서로 다른 값이 있으면 실패한다.
    private func agreedValue<Value: Equatable>(of values: [Value], conflict: DetailError) throws -> Value? {
        guard let first = values.first else { return nil }
        guard values.allSatisfy({ $0 == first }) else { throw conflict }
        return first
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
