//
//  MeetingListRepositoryTests.swift
//  RadioLapTests
//

import Foundation
import Testing

@MainActor
final class MeetingListRepositoryTests {

    // MARK: - 테스트: 요청과 연결

    @Test("시즌의 대회와 모든 세션을 한 번씩만 요청한다")
    func requestsMeetingsAndSessionsOnce() async throws {
        // Arrange
        let log = RequestLog()
        let repository: any MeetingListRepository = OpenF1MeetingListProvider(client: OpenF1Client { request in
            await log.append(request)
            return httpResponse(to: request, data: Data("[]".utf8))
        })

        // Act
        _ = try await repository.fetchMeetings(year: 2025)

        // Assert
        #expect(await log.urls.sorted() == [
            "https://api.openf1.org/v1/meetings?year=2025",
            "https://api.openf1.org/v1/sessions?year=2025"
        ])
    }

    @Test("세션을 키가 같은 대회에 담고, 대회의 이름과 장소를 사용한다")
    func linksSessionsByMeetingKey() async throws {
        // Arrange: 이름이 같은 두 대회로 이름이 아닌 키로 연결하는지 확인한다.
        var otherMeeting = meetingRecord(id: 20)
        otherMeeting["location"] = "Other Circuit"
        let repository = try repository(
            meetings: [meetingRecord(id: 10), otherMeeting],
            sessions: [sessionRecord(id: 201, meetingID: 20), sessionRecord(id: 101, meetingID: 10)]
        )

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(sortedByID(meetings) == [
            meeting(id: 10, sessions: [session(id: 101)]),
            meeting(id: 20, location: "Other Circuit", sessions: [session(id: 201, location: "Other Circuit")])
        ])
    }

    @Test("세션 이름을 앱의 세션 종류로 변환한다", arguments: [
        ("Practice 1", SessionKind.practice1), ("Practice 2", .practice2), ("Practice 3", .practice3),
        ("Sprint Qualifying", .sprintQualifying), ("Sprint", .sprint), ("Qualifying", .qualifying), ("Race", .race)
    ])
    func convertsSessionKind(name: String, kind: SessionKind) async throws {
        // Arrange
        var record = sessionRecord(id: 101)
        record["session_name"] = name
        let repository = try repository(meetings: [meetingRecord()], sessions: [record])

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(meetings == [meeting(sessions: [session(id: 101, kind: kind)])])
    }

    @Test("시차가 다르게 표기된 대회와 세션의 시각을 같은 절대 시각으로 해석한다")
    func convertsAbsoluteTimes() async throws {
        // Arrange: 기본 자료의 UTC 시각을 +09:00과 -05:00으로 표기한다.
        var meetingRecord = meetingRecord()
        meetingRecord["date_start"] = "2026-01-01T09:00:00+09:00"
        meetingRecord["date_end"] = "2026-01-02T19:00:00-05:00"
        var sessionRecord = sessionRecord(id: 101)
        sessionRecord["date_start"] = "2026-01-01T09:00:00+09:00"
        sessionRecord["date_end"] = "2025-12-31T21:00:00-05:00"
        let repository = try repository(meetings: [meetingRecord], sessions: [sessionRecord])

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(meetings == [meeting(sessions: [session(id: 101)])])
    }

    @Test("취소된 세션과 끝나지 않은 세션도 제공한다")
    func keepsCancelledAndUnfinishedSessions() async throws {
        // Arrange
        var cancelled = sessionRecord(id: 101)
        cancelled["is_cancelled"] = true
        var unfinished = sessionRecord(id: 102)
        unfinished["date_end"] = "2099-01-01T00:00:00+00:00"
        let repository = try repository(meetings: [meetingRecord()], sessions: [cancelled, unfinished])

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(sortedByID(meetings) == [meeting(sessions: [
            session(id: 101, isCancelled: true),
            session(id: 102, end: 4_070_908_800)
        ])])
    }

    // MARK: - 테스트: 변환할 수 없는 자료

    @Test("대회의 필수 값이 누락·null이면 그 대회와 세션만 제외한다",
          arguments: ["meeting_key", "meeting_name", "location", "date_start", "date_end"], [true, false])
    func excludesIncompleteMeeting(field: String, isNull: Bool) async throws {
        // Arrange
        var incomplete = meetingRecord(id: 20)
        try #require(incomplete[field] != nil)
        incomplete[field] = isNull ? NSNull() : nil
        let repository = try repository(
            meetings: [incomplete, meetingRecord(id: 10)],
            sessions: [sessionRecord(id: 201, meetingID: 20), sessionRecord(id: 101, meetingID: 10)]
        )

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(meetings == [meeting(id: 10, sessions: [session(id: 101)])])
    }

    @Test("이름이나 장소가 비어 있거나 공백뿐인 대회를 제외한다",
          arguments: ["meeting_name", "location"], ["", " \t\n"])
    func excludesBlankMeeting(field: String, blank: String) async throws {
        // Arrange
        var incomplete = meetingRecord(id: 20)
        incomplete[field] = blank
        let repository = try repository(meetings: [incomplete, meetingRecord(id: 10)], sessions: [])

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(meetings == [meeting(id: 10, sessions: [])])
    }

    @Test("세션의 필수 값이나 대회 키가 누락·null이면 그 세션만 제외한다", arguments: [
        "session_key", "session_name", "year", "is_cancelled", "date_start", "date_end", "meeting_key"
    ], [true, false])
    func excludesIncompleteSession(field: String, isNull: Bool) async throws {
        // Arrange
        var incomplete = sessionRecord(id: 102)
        try #require(incomplete[field] != nil)
        incomplete[field] = isNull ? NSNull() : nil
        let repository = try repository(meetings: [meetingRecord()], sessions: [incomplete, sessionRecord(id: 101)])

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(meetings == [meeting(sessions: [session(id: 101)])])
    }

    @Test("다루지 않는 종류의 세션과 연결할 대회가 없는 세션을 제외한다")
    func excludesUnsupportedAndUnlinkedSessions() async throws {
        // Arrange
        var testing = sessionRecord(id: 102)
        testing["session_name"] = "Day 1"
        let unlinked = sessionRecord(id: 103, meetingID: 99)
        let repository = try repository(
            meetings: [meetingRecord()],
            sessions: [testing, unlinked, sessionRecord(id: 101)]
        )

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(meetings == [meeting(sessions: [session(id: 101)])])
    }

    @Test("연결된 세션이 없는 대회를 빈 세션 목록으로 제공한다")
    func keepsMeetingWithoutSessions() async throws {
        // Arrange
        let repository = try repository(meetings: [meetingRecord()], sessions: [])

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(meetings == [meeting(sessions: [])])
    }

    @Test("대회 자료가 비어 있으면 빈 배열을 반환한다")
    func returnsEmptyMeetings() async throws {
        // Arrange
        let repository = try repository(meetings: [], sessions: [sessionRecord(id: 101)])

        // Act
        let meetings = try await repository.fetchMeetings(year: 2026)

        // Assert
        #expect(meetings.isEmpty)
    }

    // MARK: - 테스트: 실패와 취소

    @Test("대회 필드 하나라도 해석할 수 없으면 정상 자료가 있어도 전체가 실패한다", arguments: [
        ("meeting_key", "invalid"), ("date_start", "invalid"), ("date_end", "2026-01-03T00:00:00")
    ])
    func reportsUndecodableMeetingText(field: String, invalid: String) async throws {
        // Arrange
        var record = meetingRecord(id: 20)
        record[field] = invalid
        let repository = try repository(meetings: [meetingRecord(id: 10), record], sessions: [])

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("대회 문자열 필드가 숫자면 전체가 실패한다", arguments: ["meeting_name", "location"])
    func reportsNumericMeetingText(field: String) async throws {
        // Arrange
        var record = meetingRecord(id: 20)
        record[field] = 1
        let repository = try repository(meetings: [meetingRecord(id: 10), record], sessions: [])

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("세션 필드 하나라도 해석할 수 없으면 정상 자료가 있어도 전체가 실패한다", arguments: [
        ("session_key", "invalid"), ("meeting_key", "invalid"), ("year", "invalid"), ("is_cancelled", "invalid"),
        ("date_start", "invalid"), ("date_end", "2026-01-01T02:00:00")
    ])
    func reportsUndecodableSessionField(field: String, invalid: String) async throws {
        // Arrange
        var record = sessionRecord(id: 102)
        record[field] = invalid
        let repository = try repository(meetings: [meetingRecord()], sessions: [sessionRecord(id: 101), record])

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("세션 이름이 숫자면 전체가 실패한다")
    func reportsNumericSessionName() async throws {
        // Arrange
        var record = sessionRecord(id: 102)
        record["session_name"] = 1
        let repository = try repository(meetings: [meetingRecord()], sessions: [sessionRecord(id: 101), record])

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("두 응답 중 하나라도 손상되었거나 배열이 아니거나 HTTP 오류면 실패한다",
          arguments: ["meetings", "sessions"], [("[", 200), ("{}", 200), ("[]", 503)])
    func reportsInvalidResponse(path: String, invalid: (body: String, status: Int)) async throws {
        // Arrange
        let meetings = try data([meetingRecord()])
        let sessions = try data([sessionRecord(id: 101)])
        let repository = OpenF1MeetingListProvider(client: OpenF1Client { request in
            let requested = request.url!.lastPathComponent
            guard requested != path else {
                return httpResponse(to: request, status: invalid.status, data: Data(invalid.body.utf8))
            }
            return httpResponse(to: request, data: requested == "meetings" ? meetings : sessions)
        })

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("전송이 취소되면 CancellationError를 전달한다")
    func forwardsCancellation() async {
        // Arrange
        let repository = OpenF1MeetingListProvider(client: OpenF1Client { _ in throw URLError(.cancelled) })

        // Act / Assert
        await #expect(throws: CancellationError.self) { try await repository.fetchMeetings(year: 2026) }
    }
}

// MARK: - 입력 준비

private extension MeetingListRepositoryTests {
    func repository(meetings: [[String: Any]], sessions: [[String: Any]]) throws -> any MeetingListRepository {
        let meetingsData = try data(meetings)
        let sessionsData = try data(sessions)
        return OpenF1MeetingListProvider(client: OpenF1Client { request in
            let isMeetings = request.url!.lastPathComponent == "meetings"
            return httpResponse(to: request, data: isMeetings ? meetingsData : sessionsData)
        })
    }

    func data(_ records: [[String: Any]]) throws -> Data {
        try JSONSerialization.data(withJSONObject: records)
    }

    func meetingRecord(id: Int = 10) -> [String: Any] {
        [
            "meeting_key": id,
            "meeting_name": "Test Grand Prix",
            "location": "Test Circuit",
            "date_start": "2026-01-01T00:00:00+00:00",
            "date_end": "2026-01-03T00:00:00+00:00"
        ]
    }

    func sessionRecord(id: Int, meetingID: Int = 10) -> [String: Any] {
        [
            "session_key": id,
            "meeting_key": meetingID,
            "session_name": "Race",
            "year": 2026,
            "is_cancelled": false,
            "date_start": "2026-01-01T00:00:00+00:00",
            "date_end": "2026-01-01T02:00:00+00:00"
        ]
    }
}

// MARK: - 기대값과 비교

private extension MeetingListRepositoryTests {
    func meeting(id: Int = 10, location: String = "Test Circuit", sessions: [Session]) -> Meeting {
        Meeting(
            id: id,
            name: "Test Grand Prix",
            location: location,
            // 2026-01-01과 2026-01-03의 00:00:00 UTC.
            startsAt: Date(timeIntervalSince1970: 1_767_225_600),
            endsAt: Date(timeIntervalSince1970: 1_767_398_400),
            sessions: sessions
        )
    }

    func session(
        id: Int,
        kind: SessionKind = .race,
        location: String = "Test Circuit",
        isCancelled: Bool = false,
        end: TimeInterval = 1_767_232_800
    ) -> Session {
        Session(
            id: id,
            kind: kind,
            meetingName: "Test Grand Prix",
            location: location,
            season: 2026,
            isCancelled: isCancelled,
            startsAt: Date(timeIntervalSince1970: 1_767_225_600),
            endsAt: Date(timeIntervalSince1970: end)
        )
    }

    /// 계약이 순서를 보장하지 않으므로 대회와 세션을 식별자 순으로 맞춰 비교한다.
    func sortedByID(_ meetings: [Meeting]) -> [Meeting] {
        meetings.sorted { $0.id < $1.id }.map { meeting in
            Meeting(
                id: meeting.id,
                name: meeting.name,
                location: meeting.location,
                startsAt: meeting.startsAt,
                endsAt: meeting.endsAt,
                sessions: meeting.sessions.sorted { $0.id < $1.id }
            )
        }
    }

    /// 취소가 아닌 오류로 끝나는지 확인한다. 오류의 구체 타입은 계약에 없다.
    func expectFailure(
        of repository: any MeetingListRepository,
        sourceLocation: SourceLocation = #_sourceLocation
    ) async {
        await #expect(sourceLocation: sourceLocation) {
            try await repository.fetchMeetings(year: 2026)
        } throws: { !($0 is CancellationError) }
    }
}

private nonisolated func httpResponse(to request: URLRequest, status: Int = 200, data: Data) -> (Data, URLResponse) {
    (data, HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
}

private actor RequestLog {
    private(set) var urls: [String] = []

    func append(_ request: URLRequest) {
        urls.append(request.url!.absoluteString)
    }
}
