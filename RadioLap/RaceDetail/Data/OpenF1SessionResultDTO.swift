//
//  OpenF1SessionResultDTO.swift
//  RadioLap
//

import Foundation

/// OpenF1 세션 결과 자료. 순위 부재와 독립적인 경기 상태를 보존한다.
nonisolated struct OpenF1SessionResultDTO: Decodable, Sendable {
    let sessionKey: Int
    let driverNumber: Int
    let position: Int?
    let dnf: Bool
    let dns: Bool
    let dsq: Bool

    private enum CodingKeys: String, CodingKey {
        case sessionKey = "session_key"
        case driverNumber = "driver_number"
        case position, dnf, dns, dsq
    }

    /// 정수가 아닌 순위는 순위 없음으로 해석한다.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sessionKey = try container.decode(Int.self, forKey: .sessionKey)
        driverNumber = try container.decode(Int.self, forKey: .driverNumber)
        position = try? container.decode(Int.self, forKey: .position)
        dnf = try container.decode(Bool.self, forKey: .dnf)
        dns = try container.decode(Bool.self, forKey: .dns)
        dsq = try container.decode(Bool.self, forKey: .dsq)
    }
}
