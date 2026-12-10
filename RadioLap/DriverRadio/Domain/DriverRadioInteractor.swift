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
        let position: PositionContext
        if let positions {
            if let latest = positions.filter({ $0.recordedAt <= recordedAt }).max(by: { $0.recordedAt < $1.recordedAt }) {
                position = .recorded(position: latest.position, recordedAt: latest.recordedAt)
            } else {
                position = .unavailable
            }
        } else {
            position = .notLoaded
        }
        return RadioContext(lap: lap, position: position, tyre: resolveTyre(lap: lap, stints: stints))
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

    /// 같은 키의 레코드가 모두 같으면 하나로 합친다. 값이 다른 레코드가 있으면 실패한다.
    private func mergeDuplicates<Key: Hashable, Record: Equatable>(
        _ records: [Record], by key: KeyPath<Record, Key>
    ) throws -> [Record] {
        var merged: [Key: Record] = [:]
        for record in records {
            if let previous = merged[record[keyPath: key]], previous != record {
                throw URLError(.badServerResponse)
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

    private func resolveLap(at date: Date, laps: [DriverLap]?) -> LapContext {
        guard let laps else { return .notLoaded }
        var current: [(number: Int, start: Date, end: Date)] = []
        var last: (number: Int, end: Date)?
        var lastIsConflicting = false
        for lap in laps {
            guard let start = lap.startsAt, let duration = lap.duration, duration > 0 else { continue }
            let end = start.addingTimeInterval(duration)
            guard end.timeIntervalSinceReferenceDate.isFinite else { continue }
            if start <= date, date < end { current.append((lap.number, start, end)) }
            guard end <= date else { continue }
            if let previous = last {
                if end == previous.end {
                    lastIsConflicting = true
                } else if end > previous.end {
                    last = (lap.number, end)
                    lastIsConflicting = false
                }
            } else {
                last = (lap.number, end)
            }
        }
        if current.count > 1 { return .conflicting }
        if let current = current.first {
            return .current(number: current.number, startsAt: current.start, endsAt: current.end)
        }
        if lastIsConflicting { return .conflicting }
        if let last { return .lastCompleted(number: last.number, endsAt: last.end) }
        return .unavailable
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
        var compounds: Set<String> = []
        var incomplete = false
        for stint in stints {
            guard let start = stint.startLap, let end = stint.endLap,
                  start <= end, start <= number, number <= end else { continue }
            if let compound = stint.compound { compounds.insert(compound) }
            else { incomplete = true }
        }
        if compounds.count > 1 { return .conflicting }
        if incomplete { return .incomplete }
        guard let compound = compounds.first else { return .unavailable }
        return isCurrent ? .current(compound: compound) : .lastCompleted(compound: compound)
    }
}
