//
//  OpenF1MeetingDecoder.swift
//  RadioLap
//

import Foundation

/// OpenF1 형식의 대회·세션 응답을 해석하고 연결해 대회 목록으로 변환한다.
nonisolated struct OpenF1MeetingDecoder: Sendable {
    /// 해석할 수 없는 값이 하나라도 있으면 오류를 던진다. 필수 값이 누락·null인 대회와 세션은 제외한다.
    func decode(meetings: Data, sessions: Data) throws -> [Meeting] {
        let decoded = try decodeResponses(meetingsData: meetings, sessionsData: sessions)
        let sessionsByMeetingID = groupSessionsByMeetingID(decoded.sessions)
        return decoded.meetings.compactMap { Meeting($0, sessionsByMeetingID: sessionsByMeetingID) }
    }

    private func decodeResponses(
        meetingsData: Data,
        sessionsData: Data
    ) throws -> (meetings: [OpenF1MeetingDTO], sessions: [OpenF1SessionDTO]) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let meetings = try decoder.decode([OpenF1MeetingDTO].self, from: meetingsData)
        let sessions = try decoder.decode([OpenF1SessionDTO].self, from: sessionsData)
        return (meetings, sessions)
    }

    /// 연결 키가 없는 세션은 제외한다.
    private func groupSessionsByMeetingID(_ sessions: [OpenF1SessionDTO]) -> [Int: [OpenF1SessionDTO]] {
        var sessionsByMeetingID: [Int: [OpenF1SessionDTO]] = [:]
        for session in sessions {
            guard let meetingID = session.meetingKey else { continue }
            sessionsByMeetingID[meetingID, default: []].append(session)
        }
        return sessionsByMeetingID
    }
}

private nonisolated extension Meeting {
    /// 필수 값이 없으면 nil이다. 세션은 만들 수 있는 것만 담는다.
    init?(_ dto: OpenF1MeetingDTO, sessionsByMeetingID: [Int: [OpenF1SessionDTO]]) {
        guard let id = dto.meetingKey,
              let name = dto.meetingName?.nonBlank,
              let location = dto.location?.nonBlank,
              let startsAt = dto.dateStart,
              let endsAt = dto.dateEnd
        else { return nil }

        let sessions = sessionsByMeetingID[id] ?? []
        self.init(
            id: id,
            name: name,
            location: location,
            startsAt: startsAt,
            endsAt: endsAt,
            sessions: sessions.compactMap { Session($0, meetingName: name, location: location) }
        )
    }
}

private nonisolated extension Session {
    /// 필수 값이 없거나 앱이 다루지 않는 종류면 nil이다.
    init?(_ dto: OpenF1SessionDTO, meetingName: String, location: String) {
        guard let id = dto.sessionKey,
              let kind = dto.sessionName.flatMap(SessionKind.init(openF1Name:)),
              let season = dto.year,
              let isCancelled = dto.isCancelled,
              let startsAt = dto.dateStart,
              let endsAt = dto.dateEnd
        else { return nil }

        self.init(
            id: id,
            kind: kind,
            meetingName: meetingName,
            location: location,
            season: season,
            isCancelled: isCancelled,
            startsAt: startsAt,
            endsAt: endsAt
        )
    }
}

private nonisolated extension SessionKind {
    /// 앱이 다루지 않는 종류면 nil이다.
    init?(openF1Name: String) {
        switch openF1Name {
        case "Practice 1": self = .practice1
        case "Practice 2": self = .practice2
        case "Practice 3": self = .practice3
        case "Sprint Qualifying": self = .sprintQualifying
        case "Sprint": self = .sprint
        case "Qualifying": self = .qualifying
        case "Race": self = .race
        default: return nil
        }
    }
}

private nonisolated extension String {
    /// 비어 있거나 공백뿐이면 nil이다.
    var nonBlank: String? {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : self
    }
}
