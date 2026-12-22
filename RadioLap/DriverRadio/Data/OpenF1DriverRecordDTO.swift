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
