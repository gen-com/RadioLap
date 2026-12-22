//
//  OpenF1SessionDTO.swift
//  RadioLap
//

import Foundation

/// OpenF1 세션 자료. 사용 필드의 누락·null은 nil로 보존하고, 타입 오류는 디코딩 실패로 전달한다.
nonisolated struct OpenF1SessionDTO: Decodable, Equatable, Sendable {
    let sessionKey: Int?
    let meetingKey: Int?
    let sessionName: String?
    let year: Int?
    let isCancelled: Bool?
    let dateStart: Date?
    let dateEnd: Date?
    let location: String?

    private enum CodingKeys: String, CodingKey {
        case sessionKey = "session_key"
        case meetingKey = "meeting_key"
        case sessionName = "session_name"
        case year = "year"
        case isCancelled = "is_cancelled"
        case dateStart = "date_start"
        case dateEnd = "date_end"
        case location = "location"
    }
}
