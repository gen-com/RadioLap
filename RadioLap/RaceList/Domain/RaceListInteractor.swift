//
//  RaceListInteractor.swift
//  RadioLap
//

import Foundation

/// 후보를 선별·정제하여 종료된 레이스를 최신순으로 제공한다.
/// 조회와 선별·정제·정렬은 호출자의 액터를 벗어나 실행한다.
nonisolated struct RaceListInteractor: RaceListUseCase {
    private let repository: any RaceListRepository

    init(repository: any RaceListRepository) {
        self.repository = repository
    }

    @concurrent
    func fetchRaces(year: Int, endedBefore: Date) async throws -> [Race] {
        try Task.checkCancellation()
        let candidates = try await repository.fetchRaceCandidates(year: year)
        try Task.checkCancellation()

        let groups = groupBySessionID(candidates)
        let races = groups.compactMap { id, group in
            selectRace(id: id, candidates: group, year: year, endedBefore: endedBefore)
        }
        let sorted = sortedLatestFirst(races)
        try Task.checkCancellation()
        return sorted
    }

    /// 식별자가 없는 후보를 제외하고 같은 식별자의 후보를 모은다.
    private func groupBySessionID(_ candidates: [RaceCandidate]) -> [Int: [RaceCandidate]] {
        var groups: [Int: [RaceCandidate]] = [:]
        for candidate in candidates {
            guard let id = candidate.sessionID else { continue }
            groups[id, default: []].append(candidate)
        }
        return groups
    }

    /// 시작 시각이 최근인 순서로, 같으면 식별자 오름차순으로 정렬한다.
    private func sortedLatestFirst(_ races: [Race]) -> [Race] {
        races.sorted { lhs, rhs in
            if lhs.startsAt == rhs.startsAt { return lhs.sessionID < rhs.sessionID }
            return lhs.startsAt > rhs.startsAt
        }
    }

    /// 같은 식별자의 후보들로 레이스 하나를 구성한다.
    /// 값이 충돌하거나 조건을 만족하는 후보가 없으면 nil이다.
    private func selectRace(
        id: Int, candidates: [RaceCandidate], year: Int, endedBefore: Date
    ) -> Race? {
        // 불완전하거나 표시 대상이 아닌 후보도 포함해, 확인 가능한 충돌을 제외보다 먼저 검사한다.
        guard !hasConflictingValues(candidates) else { return nil }

        // 한 후보와 그 후보에 연결된 대회만으로 구성하고, 다른 후보에서 필수 값을 보충하지 않는다.
        for candidate in candidates {
            guard let season = candidate.season, season == year,
                  candidate.kind == .race, candidate.isCancelled == false,
                  let start = candidate.startsAt, let end = candidate.endsAt,
                  end > start, end < endedBefore,
                  let name = meetingName(for: candidate, year: year)
            else { continue }
            return Race(sessionID: id, season: season, name: name, startsAt: start,
                        location: agreedLocation(of: candidates))
        }
        return nil
    }

    /// 세션과 연결된 대회의 같은 속성에 서로 다른 값이 있는지 확인한다.
    private func hasConflictingValues(_ candidates: [RaceCandidate]) -> Bool {
        let meetings = candidates.flatMap(\.linkedMeetings)
        return hasConflict(candidates.map(\.season))
            || hasConflict(candidates.map(\.kind))
            || hasConflict(candidates.map(\.isCancelled))
            || hasConflict(candidates.map(\.startsAt))
            || hasConflict(candidates.map(\.endsAt))
            || hasConflict(meetings.map { usableName($0.name) })
            || hasConflict(meetings.map(\.season))
            || hasConflict(meetings.map(\.isCancelled))
    }

    /// 후보에 연결된 대회 중 요청 시즌의 취소되지 않은 대회 이름. 없으면 nil이다.
    private func meetingName(for candidate: RaceCandidate, year: Int) -> String? {
        for meeting in candidate.linkedMeetings {
            guard meeting.season == year, meeting.isCancelled == false,
                  let name = usableName(meeting.name)
            else { continue }
            return name
        }
        return nil
    }

    /// 확인된 장소가 모두 같으면 그 장소, 없거나 서로 다르면 nil이다.
    private func agreedLocation(of candidates: [RaceCandidate]) -> String? {
        let locations = Set(candidates.compactMap(\.location))
        return locations.count == 1 ? locations.first : nil
    }

    private func usableName(_ value: String?) -> String? {
        guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }

    /// nil은 정보 부족으로 보고, 확인 가능한 값이 두 종류 이상일 때만 충돌로 판단한다.
    private func hasConflict<Value: Hashable>(_ values: [Value?]) -> Bool {
        Set(values.compactMap { $0 }).count > 1
    }
}
