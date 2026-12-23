//
//  OpenF1MeetingDTO.swift
//  RadioLap
//

import Foundation

/// OpenF1 대회 자료. 사용 필드의 누락·null은 nil로 보존하고, 타입 오류는 디코딩 실패로 전달한다.
nonisolated struct OpenF1MeetingDTO: Decodable, Equatable, Sendable {
    let meetingKey: Int?
    let meetingName: String?
    let year: Int?
    let isCancelled: Bool?
    let location: String?
    let dateStart: Date?
    let dateEnd: Date?

    private enum CodingKeys: String, CodingKey {
        case meetingKey = "meeting_key"
        case meetingName = "meeting_name"
        case year = "year"
        case isCancelled = "is_cancelled"
        case location = "location"
        case dateStart = "date_start"
        case dateEnd = "date_end"
    }
}
