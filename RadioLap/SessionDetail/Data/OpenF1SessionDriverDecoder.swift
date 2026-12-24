//
//  OpenF1SessionDriverDecoder.swift
//  RadioLap
//

import Foundation

/// OpenF1 형식의 드라이버·결과 응답을 해석하고 연결해 드라이버 목록으로 변환한다.
nonisolated struct OpenF1SessionDriverDecoder: Sendable {
    /// 해석할 수 없는 값이나 요청한 세션과 다른 자료가 하나라도 있으면 오류를 던진다.
    func decode(drivers: Data, results: Data, sessionID: Int) throws -> [SessionDriver] {
        let decoded = try decodeResponses(driversData: drivers, resultsData: results)
        let sessionKeys = decoded.drivers.map(\.sessionKey) + decoded.results.map(\.sessionKey)
        guard sessionKeys.allSatisfy({ $0 == sessionID }) else { throw URLError(.badServerResponse) }

        return decoded.drivers.map { driver in
            SessionDriver(driver, result: decoded.results.first { $0.driverNumber == driver.driverNumber })
        }
    }

    private func decodeResponses(
        driversData: Data,
        resultsData: Data
    ) throws -> (drivers: [OpenF1DriverDTO], results: [OpenF1SessionResultDTO]) {
        let decoder = JSONDecoder()
        let drivers = try decoder.decode([OpenF1DriverDTO].self, from: driversData)
        let results = try decoder.decode([OpenF1SessionResultDTO].self, from: resultsData)
        return (drivers, results)
    }
}

private nonisolated extension SessionDriver {
    init(_ dto: OpenF1DriverDTO, result: OpenF1SessionResultDTO?) {
        self.init(
            driverNumber: dto.driverNumber,
            name: dto.fullName,
            acronym: dto.nameAcronym,
            teamName: dto.teamName,
            result: result.map(SessionResult.init)
        )
    }
}

private nonisolated extension SessionResult {
    init(_ dto: OpenF1SessionResultDTO) {
        self.init(
            position: dto.position,
            didNotFinish: dto.dnf,
            didNotStart: dto.dns,
            isDisqualified: dto.dsq
        )
    }
}
