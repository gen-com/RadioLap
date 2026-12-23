//
//  MeetingListInteractor.swift
//  RadioLap
//

import Foundation

nonisolated struct MeetingListInteractor: MeetingListUseCase {
    private let repository: any MeetingListRepository

    init(repository: any MeetingListRepository) {
        self.repository = repository
    }

    @concurrent
    func fetchMeetings(year: Int, endedBefore: Date) async throws -> [Meeting] {
        let meetings = try await repository.fetchMeetings(year: year)
        try Task.checkCancellation()

        let listed = meetings.compactMap { selectSessions(of: $0, endedBefore: endedBefore) }
        let sorted = sortedLatestFirst(listed)
        try Task.checkCancellation()
        return sorted
    }

    /// 보여 줄 세션만 진행 순으로 담은 대회. 남은 세션이 없으면 nil이다.
    private func selectSessions(of meeting: Meeting, endedBefore: Date) -> Meeting? {
        let sessions = meeting.sessions.filter { !$0.isCancelled && $0.endsAt < endedBefore }
        guard !sessions.isEmpty else { return nil }
        return meeting.replacingSessions(with: sortedEarliestFirst(sessions))
    }

    /// 시작 시각이 최근인 순서로, 같으면 식별자 오름차순으로 정렬한다.
    private func sortedLatestFirst(_ meetings: [Meeting]) -> [Meeting] {
        meetings.sorted { lhs, rhs in
            if lhs.startsAt == rhs.startsAt { return lhs.id < rhs.id }
            return lhs.startsAt > rhs.startsAt
        }
    }

    /// 시작 시각이 이른 순서로, 같으면 식별자 오름차순으로 정렬한다.
    private func sortedEarliestFirst(_ sessions: [Session]) -> [Session] {
        sessions.sorted { lhs, rhs in
            if lhs.startsAt == rhs.startsAt { return lhs.id < rhs.id }
            return lhs.startsAt < rhs.startsAt
        }
    }
}

private nonisolated extension Meeting {
    /// 세션만 바꾸고 나머지 값은 그대로 둔 대회.
    func replacingSessions(with sessions: [Session]) -> Meeting {
        Meeting(
            id: id,
            name: name,
            location: location,
            startsAt: startsAt,
            endsAt: endsAt,
            sessions: sessions
        )
    }
}
