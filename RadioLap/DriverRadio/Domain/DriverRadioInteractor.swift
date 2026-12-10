//
//  DriverRadioInteractor.swift
//  RadioLap
//

import Foundation

/// 조회 자료의 중복·충돌을 정리하고 기록 시각 주변의 상황을 연결한다.
/// 비동기 조회·정리는 호출자의 액터를 벗어나며 상황 연결은 호출 위치에서 동기 계산한다.
nonisolated struct DriverRadioInteractor: DriverRadioUseCase {
    private let repository: any DriverRadioRepository

    init(repository: any DriverRadioRepository) {
        self.repository = repository
    }

    @concurrent
    func fetchRadioRecords(sessionID: Int, driverNumber: Int) async throws -> [RadioRecord] {
        try await query {
            try await repository.fetchRadioRecords(sessionID: sessionID, driverNumber: driverNumber)
        } normalize: { sortRadioRecords(removeDuplicateRadioRecords($0)) }
    }

    @concurrent
    func fetchLaps(sessionID: Int, driverNumber: Int) async throws -> [DriverLap] {
        try await query {
            try await repository.fetchLaps(sessionID: sessionID, driverNumber: driverNumber)
        } normalize: { try mergeDuplicates($0, by: \.number) }
    }

    @concurrent
    func fetchPositions(sessionID: Int, driverNumber: Int) async throws -> [DriverPosition] {
        try await query {
            try await repository.fetchPositions(sessionID: sessionID, driverNumber: driverNumber)
        } normalize: { try mergeDuplicates($0, by: \.recordedAt) }
    }

    @concurrent
    func fetchStints(sessionID: Int, driverNumber: Int) async throws -> [DriverStint] {
        try await query {
            try await repository.fetchStints(sessionID: sessionID, driverNumber: driverNumber)
        } normalize: { removeDuplicateStints($0.map(normalizeCompound)) }
    }

    func resolveContext(recordedAt: Date, laps: [DriverLap]?, positions: [DriverPosition]?,
                        stints: [DriverStint]?) -> RadioContext {
        let lap = resolveLap(at: recordedAt, laps: laps)
        return RadioContext(lap: lap, position: resolvePosition(at: recordedAt, positions: positions),
                            tyre: resolveTyre(lap: lap, stints: stints))
    }

    private func query<Value: Sendable>(load: () async throws -> [Value],
                                       normalize: ([Value]) throws -> [Value]) async throws -> [Value] {
        do {
            try Task.checkCancellation()
            let records = try await load()
            try Task.checkCancellation()
            let result = try normalize(records)
            try Task.checkCancellation()
            return result
        } catch {
            try Task.checkCancellation()
            throw error
        }
    }

    /// 기록 시각과 URL이 모두 같은 교신을 하나만 남긴다.
    private func removeDuplicateRadioRecords(_ records: [RadioRecord]) -> [RadioRecord] {
        var seen: Set<RadioRecordID> = []
        return records.filter { seen.insert($0.id).inserted }
    }

    /// 기록 시각순으로, 시각이 같으면 URL 문자열순으로 정렬한다.
    private func sortRadioRecords(_ records: [RadioRecord]) -> [RadioRecord] {
        records.sorted {
            if $0.recordedAt != $1.recordedAt { return $0.recordedAt < $1.recordedAt }
            return $0.recordingURL.absoluteString < $1.recordingURL.absoluteString
        }
    }

    private enum RadioError: Error {
        case conflictingRecord
    }

    /// 같은 키의 레코드가 모두 같으면 하나로 합친다. 값이 다른 레코드가 있으면 실패한다.
    private func mergeDuplicates<Key: Hashable, Record: Equatable>(
        _ records: [Record], by key: KeyPath<Record, Key>
    ) throws -> [Record] {
        var merged: [Key: Record] = [:]
        for record in records {
            if let previous = merged[record[keyPath: key]], previous != record {
                throw RadioError.conflictingRecord
            }
            merged[record[keyPath: key]] = record
        }
        return Array(merged.values)
    }

    /// 컴파운드의 앞뒤 공백을 지운다. 지운 뒤 비어 있으면 정보 없음으로 둔다.
    private func normalizeCompound(_ stint: DriverStint) -> DriverStint {
        let compound = stint.compound?.trimmingCharacters(in: .whitespacesAndNewlines)
        return DriverStint(startLap: stint.startLap, endLap: stint.endLap,
                           compound: compound?.isEmpty == true ? nil : compound)
    }

    /// 값이 모두 같은 스틴트를 하나만 남기고 처음 나온 순서를 유지한다.
    private func removeDuplicateStints(_ stints: [DriverStint]) -> [DriverStint] {
        var unique: [DriverStint] = []
        for stint in stints where !unique.contains(stint) { unique.append(stint) }
        return unique
    }

    /// 기록 시각 이전 또는 같은 시각의 가장 최근 순위를 연결한다.
    private func resolvePosition(at date: Date, positions: [DriverPosition]?) -> PositionContext {
        guard let positions else { return .notLoaded }
        let recorded = positions.filter { $0.recordedAt <= date }
        guard let latest = recorded.max(by: { $0.recordedAt < $1.recordedAt }) else { return .unavailable }
        return .recorded(position: latest.position, recordedAt: latest.recordedAt)
    }

    private func resolveLap(at date: Date, laps: [DriverLap]?) -> LapContext {
        guard let laps else { return .notLoaded }
        let intervals = lapIntervals(laps)
        return currentLap(at: date, in: intervals) ?? lastCompletedLap(at: date, in: intervals) ?? .unavailable
    }

    /// 시작과 종료 시각을 구성할 수 있는 랩의 구간.
    private struct LapInterval {
        let number: Int
        let start: Date
        let end: Date
    }

    /// 시작 시각과 0보다 큰 소요 시간이 있는 랩만 구간으로 만든다.
    private func lapIntervals(_ laps: [DriverLap]) -> [LapInterval] {
        laps.compactMap { lap in
            guard let start = lap.startsAt, let duration = lap.duration, duration > 0 else { return nil }
            let end = start.addingTimeInterval(duration)
            guard end.timeIntervalSinceReferenceDate.isFinite else { return nil }
            return LapInterval(number: lap.number, start: start, end: end)
        }
    }

    /// 기록 시각이 시작 이상·종료 미만인 랩. 여럿이면 충돌이고 없으면 nil이다.
    private func currentLap(at date: Date, in intervals: [LapInterval]) -> LapContext? {
        let current = intervals.filter { $0.start <= date && date < $0.end }
        guard let lap = current.first else { return nil }
        guard current.count == 1 else { return .conflicting }
        return .current(number: lap.number, startsAt: lap.start, endsAt: lap.end)
    }

    /// 기록 시각 이전 또는 같은 시각에 끝난 가장 최근 랩. 종료 시각이 같은 랩이 여럿이면 충돌이고 없으면 nil이다.
    private func lastCompletedLap(at date: Date, in intervals: [LapInterval]) -> LapContext? {
        let completed = intervals.filter { $0.end <= date }
        guard let latestEnd = completed.map(\.end).max() else { return nil }
        let latest = completed.filter { $0.end == latestEnd }
        guard latest.count == 1 else { return .conflicting }
        return .lastCompleted(number: latest[0].number, endsAt: latestEnd)
    }

    private func resolveTyre(lap: LapContext, stints: [DriverStint]?) -> TyreContext {
        let number: Int
        let isCurrent: Bool
        switch lap {
        case .current(let value, _, _): number = value; isCurrent = true
        case .lastCompleted(let value, _): number = value; isCurrent = false
        case .notLoaded, .unavailable, .conflicting: return .lapUnavailable
        }
        guard let stints else { return .stintsNotLoaded }
        let covering = stints.filter { covers($0, lap: number) }
        let compounds = Set(covering.compactMap(\.compound))
        if compounds.count > 1 { return .conflicting }
        if covering.contains(where: { $0.compound == nil }) { return .incomplete }
        guard let compound = compounds.first else { return .unavailable }
        return isCurrent ? .current(compound: compound) : .lastCompleted(compound: compound)
    }

    /// 시작·종료 랩이 모두 있고 역전되지 않은 스틴트가 해당 랩을 포함하는지 확인한다.
    private func covers(_ stint: DriverStint, lap number: Int) -> Bool {
        guard let start = stint.startLap, let end = stint.endLap else { return false }
        return start <= end && start <= number && number <= end
    }
}
