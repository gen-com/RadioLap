//
//  MeetingListUseCaseTests.swift
//  RadioLapTests
//

import Foundation
import Testing

@MainActor
final class MeetingListUseCaseTests {
    private let cutoff = Date(timeIntervalSince1970: 10_000)

    // MARK: - 테스트: 조회와 선별

    @Test("요청 시즌으로 한 번 조회하고 끝난 세션이 있는 대회의 값을 그대로 반환한다")
    func returnsMeetingForRequestedYear() async throws {
        // Arrange
        let expected = meeting(id: 1, sessions: [session(id: 11)])
        try await confirmation("Repository 조회") { requested in
            let repository = MeetingListRepositoryStub { year in
                #expect(year == 2025)
                requested()
                return [expected]
            }
            let useCase: any MeetingListUseCase = MeetingListInteractor(repository: repository)

            // Act
            let meetings = try await useCase.fetchMeetings(year: 2025, endedBefore: cutoff)

            // Assert
            #expect(meetings == [expected])
        }
    }

    @Test("종료 시각이 전달받은 기준보다 이른 세션만 남긴다", arguments: [(-1.0, true), (0.0, false), (1.0, false)])
    func appliesEndBoundary(secondsAfterCutoff: Double, isIncluded: Bool) async throws {
        // Arrange
        let ended = session(id: 11, start: 1_000, end: 2_000)
        let boundary = session(id: 12, start: 3_000, end: 10_000 + secondsAfterCutoff)
        let useCase = useCase(returning: [meeting(id: 1, sessions: [ended, boundary])])

        // Act
        let meetings = try await useCase.fetchMeetings(year: 2026, endedBefore: cutoff)

        // Assert
        #expect(meetings == [meeting(id: 1, sessions: isIncluded ? [ended, boundary] : [ended])])
    }

    @Test("취소된 세션만 빼고 같은 대회의 다른 세션은 유지한다")
    func excludesCancelledSession() async throws {
        // Arrange
        let qualifying = session(id: 11, start: 1_000, end: 2_000)
        let cancelledRace = session(id: 12, isCancelled: true, start: 3_000, end: 4_000)
        let useCase = useCase(returning: [meeting(id: 1, sessions: [qualifying, cancelledRace])])

        // Act
        let meetings = try await useCase.fetchMeetings(year: 2026, endedBefore: cutoff)

        // Assert
        #expect(meetings == [meeting(id: 1, sessions: [qualifying])])
    }

    @Test("남은 세션이 없는 대회만 빼고 다른 대회는 유지한다")
    func excludesMeetingWithoutListedSession() async throws {
        // Arrange
        let listed = meeting(id: 1, sessions: [session(id: 11)])
        let useCase = useCase(returning: [
            meeting(id: 2, sessions: []),
            meeting(id: 3, sessions: [session(id: 31, isCancelled: true)]),
            meeting(id: 4, sessions: [session(id: 41, start: 9_000, end: 20_000)]),
            listed
        ])

        // Act
        let meetings = try await useCase.fetchMeetings(year: 2026, endedBefore: cutoff)

        // Assert
        #expect(meetings == [listed])
    }

    @Test("대회가 없거나 모두 빠지면 빈 배열을 반환한다", arguments: [true, false])
    func returnsEmptyList(hasMeeting: Bool) async throws {
        // Arrange
        let useCase = useCase(returning: hasMeeting ? [meeting(id: 1, sessions: [])] : [])

        // Act
        let meetings = try await useCase.fetchMeetings(year: 2026, endedBefore: cutoff)

        // Assert
        #expect(meetings.isEmpty)
    }

    // MARK: - 테스트: 정렬

    @Test("대회는 최신순, 세션은 진행 순으로 정렬하고 시각이 같으면 식별자 순으로 둔다", arguments: [false, true])
    func sortsMeetingsAndSessions(isReversed: Bool) async throws {
        // Arrange: 식별자 순서와 시각 순서를 다르게 두고, 입력 순서를 뒤집어도 결과가 같아야 한다.
        let sessions = [session(id: 13, start: 1_000), session(id: 11, start: 2_000), session(id: 12, start: 2_000)]
        let expected = [
            meeting(id: 2, start: 5_000, sessions: sessions),
            meeting(id: 1, start: 3_000, sessions: sessions),
            meeting(id: 3, start: 3_000, sessions: sessions)
        ]
        let shuffled = [2, 0, 1].map { index in
            meeting(id: expected[index].id, start: expected[index].startsAt.timeIntervalSince1970,
                    sessions: [sessions[1], sessions[2], sessions[0]])
        }
        let reversed = shuffled.reversed().map { source in
            meeting(id: source.id, start: source.startsAt.timeIntervalSince1970, sessions: source.sessions.reversed())
        }
        let useCase = useCase(returning: isReversed ? reversed : shuffled)

        // Act
        let meetings = try await useCase.fetchMeetings(year: 2026, endedBefore: cutoff)

        // Assert
        #expect(meetings == expected)
    }

    // MARK: - 테스트: 실패와 취소

    @Test("Repository의 오류를 그대로 전달한다")
    func forwardsFailure() async {
        // Arrange
        let useCase = MeetingListInteractor(repository: MeetingListRepositoryStub { _ in throw URLError(.timedOut) })

        // Act / Assert
        await #expect(throws: URLError(.timedOut)) {
            try await useCase.fetchMeetings(year: 2026, endedBefore: cutoff)
        }
    }

    @Test("Repository의 취소를 CancellationError로 전달한다")
    func forwardsCancellation() async {
        // Arrange
        let useCase = MeetingListInteractor(repository: MeetingListRepositoryStub { _ in throw CancellationError() })

        // Act / Assert
        await #expect(throws: CancellationError.self) {
            try await useCase.fetchMeetings(year: 2026, endedBefore: cutoff)
        }
    }

    @Test("취소된 작업은 Repository가 결과를 반환해도 CancellationError로 끝난다")
    func prioritizesCancellationOverResult() async {
        // Arrange
        let useCase = useCase(returning: [meeting(id: 1, sessions: [session(id: 11)])])
        let cutoff = cutoff
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await useCase.fetchMeetings(year: 2026, endedBefore: cutoff)
        }

        // Act / Assert
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}

// MARK: - 헬퍼

private extension MeetingListUseCaseTests {
    func useCase(returning meetings: [Meeting]) -> any MeetingListUseCase {
        MeetingListInteractor(repository: MeetingListRepositoryStub { _ in meetings })
    }

    func meeting(id: Int, start: TimeInterval = 1_000, sessions: [Session]) -> Meeting {
        Meeting(
            id: id,
            name: "Test Grand Prix",
            location: "Test Circuit",
            startsAt: Date(timeIntervalSince1970: start),
            endsAt: Date(timeIntervalSince1970: 9_000),
            sessions: sessions
        )
    }

    func session(
        id: Int,
        isCancelled: Bool = false,
        start: TimeInterval = 1_000,
        end: TimeInterval = 2_000
    ) -> Session {
        Session(
            id: id,
            kind: .race,
            meetingName: "Test Grand Prix",
            location: "Test Circuit",
            season: 2026,
            isCancelled: isCancelled,
            startsAt: Date(timeIntervalSince1970: start),
            endsAt: Date(timeIntervalSince1970: end)
        )
    }
}
