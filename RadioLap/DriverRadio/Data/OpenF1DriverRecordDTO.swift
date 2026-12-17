//
//  OpenF1DriverRecordDTO.swift
//  RadioLap
//

import Foundation

/// 드라이버별 응답의 레코드. 요청 대상을 확인할 식별자와 Domain 값으로의 변환을 제공한다.
nonisolated protocol OpenF1DriverRecordDTO: Decodable, Sendable {
    associatedtype DomainValue: Sendable

    var sessionKey: Int { get }
    var driverNumber: Int { get }
    /// 사용 필드를 고치지 않고 옮긴 Domain 값.
    var domainValue: DomainValue { get }
}

extension JSONDecoder {
    /// 라디오·랩·순위 DTO에 공통으로 적용하는 시차 포함 날짜 해석 설정이다.
    nonisolated static func driverRadioResponses() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: text) { return date }
            formatter.formatOptions = [.withInternetDateTime]
            guard let date = formatter.date(from: text)
            else { throw DecodingError.dataCorruptedError(in: container, debugDescription: "유효한 ISO 8601 날짜가 필요합니다.") }
            return date
        }
        return decoder
    }
}
