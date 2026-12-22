//
//  OpenF1RaceCandidateDecoder.swift
//  RadioLap
//

import Foundation

/// OpenF1 형식의 대회·세션 응답을 해석하고 연결해 정제 전 후보로 변환한다.
nonisolated struct OpenF1RaceCandidateDecoder: Sendable {
    /// 해석할 수 없는 값이 하나라도 있으면 오류를 던진다. 누락·null은 nil로 두고 후보를 유지한다.
    func decode(meetings: Data, sessions: Data) throws -> [RaceCandidate] {
        let decoded = try decodeResponses(meetingsData: meetings, sessionsData: sessions)
        let meetingsByID = groupMeetingsByID(decoded.meetings)
        return mapCandidates(decoded.sessions, meetingsByID: meetingsByID)
    }

    private func decodeResponses(
        meetingsData: Data, sessionsData: Data
    ) throws -> (meetings: [OpenF1MeetingDTO], sessions: [OpenF1SessionDTO]) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { try decodeISO8601Date(from: $0) }
        let meetings = try decoder.decode([OpenF1MeetingDTO].self, from: meetingsData)
        let sessions = try decoder.decode([OpenF1SessionDTO].self, from: sessionsData)
        return (meetings, sessions)
    }

    /// 시차를 포함한 ISO 8601 날짜를 소수 초가 있는 형식, 없는 형식 순서로 해석한다.
    private func decodeISO8601Date(from decoder: any Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        let formatter = ISO8601DateFormatter()
        let formats: [ISO8601DateFormatter.Options] = [
            [.withInternetDateTime, .withFractionalSeconds], [.withInternetDateTime]
        ]
        for format in formats {
            formatter.formatOptions = format
            if let date = formatter.date(from: text) { return date }
        }
        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "시차를 포함한 ISO 8601 날짜가 필요합니다."
        )
    }

    /// 같은 연결 키의 대회 정보를 모두 보존한다.
    private func groupMeetingsByID(_ meetings: [OpenF1MeetingDTO]) -> [Int: [RaceMeetingCandidate]] {
        var meetingsByID: [Int: [RaceMeetingCandidate]] = [:]
        for meeting in meetings {
            guard let key = meeting.meetingKey else { continue }
            meetingsByID[key, default: []].append(meetingCandidate(from: meeting))
        }
        return meetingsByID
    }

    private func meetingCandidate(from meeting: OpenF1MeetingDTO) -> RaceMeetingCandidate {
        RaceMeetingCandidate(name: meeting.meetingName, season: meeting.year, isCancelled: meeting.isCancelled)
    }

    /// 대회 연결이 없거나 정보가 불완전한 세션도 후보로 보존한다.
    private func mapCandidates(
        _ sessions: [OpenF1SessionDTO], meetingsByID: [Int: [RaceMeetingCandidate]]
    ) -> [RaceCandidate] {
        sessions.map { session in
            let linkedMeetings = session.meetingKey.flatMap { meetingsByID[$0] } ?? []
            return raceCandidate(from: session, linkedMeetings: linkedMeetings)
        }
    }

    /// 세션의 값을 그대로 옮기고, 종류는 도메인 값으로 바꾸며 빈 장소는 nil로 정규화한다.
    private func raceCandidate(
        from session: OpenF1SessionDTO, linkedMeetings: [RaceMeetingCandidate]
    ) -> RaceCandidate {
        RaceCandidate(
            sessionID: session.sessionKey,
            season: session.year,
            kind: sessionKind(session.sessionName),
            isCancelled: session.isCancelled,
            startsAt: session.dateStart,
            endsAt: session.dateEnd,
            location: session.location == "" ? nil : session.location,
            linkedMeetings: linkedMeetings
        )
    }

    private func sessionKind(_ name: String?) -> RaceSessionKind? {
        switch name {
        case "Race": .race
        case "Practice 1", "Practice 2", "Practice 3", "Qualifying", "Sprint",
             "Sprint Qualifying", "Sprint Shootout": .other
        default: nil
        }
    }
}
