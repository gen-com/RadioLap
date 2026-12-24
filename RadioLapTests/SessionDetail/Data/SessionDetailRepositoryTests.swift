//
//  SessionDetailRepositoryTests.swift
//  RadioLapTests
//

import Foundation
import Testing

@MainActor
final class SessionDetailRepositoryTests {

    // MARK: - 테스트: 요청과 연결

    @Test("세션의 드라이버와 결과를 한 번씩만 요청한다")
    func requestsDriversAndResultsOnce() async throws {
        // Arrange
        let log = RequestLog()
        let repository: any SessionDetailRepository = OpenF1SessionDetailProvider(client: OpenF1Client { request in
            await log.append(request)
            return httpResponse(to: request, data: Data("[]".utf8))
        })

        // Act
        let drivers = try await repository.fetchDrivers(sessionID: 11436)

        // Assert
        #expect(drivers.isEmpty)
        #expect(await log.urls.sorted() == [
            "https://api.openf1.org/v1/drivers?session_key=11436",
            "https://api.openf1.org/v1/session_result?session_key=11436"
        ])
    }

    @Test("결과를 번호가 같은 드라이버에 담고, 결과가 없는 드라이버도 남긴다")
    func linksResultsByDriverNumber() async throws {
        // Arrange: 두 응답의 순서를 다르게 두어 순서로 연결하는 오류를 잡는다.
        let repository = try repository(
            drivers: [driverRecord(number: 1), driverRecord(number: 4), driverRecord(number: 16)],
            results: [resultRecord(number: 16, position: 1), resultRecord(number: 1, position: 2)]
        )

        // Act
        let drivers = try await repository.fetchDrivers(sessionID: 1)

        // Assert
        #expect(sortedByNumber(drivers) == [
            driver(number: 1, result: result(position: 2)),
            driver(number: 4, result: nil),
            driver(number: 16, result: result(position: 1))
        ])
    }

    @Test("모든 결과가 없어도 드라이버를 제공한다")
    func keepsDriversWithoutResults() async throws {
        // Arrange
        let repository = try repository(drivers: [driverRecord()], results: [])

        // Act
        let drivers = try await repository.fetchDrivers(sessionID: 1)

        // Assert
        #expect(drivers == [driver(result: nil)])
    }

    @Test("순위와 세 상태를 서로 바꾸지 않고 각각 담는다", arguments: [
        (true, false, false), (false, true, false), (false, false, true), (true, true, true)
    ])
    func preservesPositionAndStatuses(dnf: Bool, dns: Bool, dsq: Bool) async throws {
        // Arrange
        var record = resultRecord(position: 9)
        record["dnf"] = dnf
        record["dns"] = dns
        record["dsq"] = dsq
        let repository = try repository(drivers: [driverRecord()], results: [record])
        let expected = SessionResult(position: 9, didNotFinish: dnf, didNotStart: dns, isDisqualified: dsq)

        // Act
        let drivers = try await repository.fetchDrivers(sessionID: 1)

        // Assert
        #expect(drivers == [driver(result: expected)])
    }

    // MARK: - 테스트: 선택 값

    @Test("약칭과 팀 이름이 누락·null이면 nil로 둔다", arguments: [true, false])
    func allowsMissingOptionalText(isNull: Bool) async throws {
        // Arrange
        var record = driverRecord()
        record["name_acronym"] = isNull ? NSNull() : nil
        record["team_name"] = isNull ? NSNull() : nil
        let repository = try repository(drivers: [record], results: [resultRecord()])

        // Act
        let drivers = try await repository.fetchDrivers(sessionID: 1)

        // Assert
        #expect(drivers == [
            SessionDriver(driverNumber: 1, name: "Test DRIVER", acronym: nil, teamName: nil, result: result(position: 1))
        ])
    }

    @Test("순위가 없거나 정수가 아니면 순위만 없애고 상태를 유지한다",
          arguments: [nil, "null", "1.5", "\"RT\"", "\"1\"", "9223372036854775808"])
    func removesOnlyInvalidPosition(position: String?) async throws {
        // Arrange: 숫자의 표기를 그대로 보내기 위해 JSON 문자열로 준비한다.
        let field = position.map { "\"position\": \($0)," } ?? ""
        let results = """
        [{"session_key": 1, "driver_number": 1, \(field) "dnf": true, "dns": false, "dsq": false}]
        """
        let repository = repository(drivers: try data([driverRecord()]), results: Data(results.utf8))
        let expected = SessionResult(position: nil, didNotFinish: true, didNotStart: false, isDisqualified: false)

        // Act
        let drivers = try await repository.fetchDrivers(sessionID: 1)

        // Assert
        #expect(drivers == [driver(result: expected)])
    }

    // MARK: - 테스트: 전체 실패

    @Test("드라이버의 필수 값이 누락·null이면 전체가 실패한다",
          arguments: ["session_key", "driver_number", "full_name"], [true, false])
    func rejectsIncompleteDriver(field: String, isNull: Bool) async throws {
        // Arrange
        var incomplete = driverRecord(number: 4)
        try #require(incomplete[field] != nil)
        incomplete[field] = isNull ? NSNull() : nil
        let repository = try repository(drivers: [driverRecord(), incomplete], results: [])

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("결과의 필수 값이 누락·null이면 전체가 실패한다",
          arguments: ["session_key", "driver_number", "dnf", "dns", "dsq"], [true, false])
    func rejectsIncompleteResult(field: String, isNull: Bool) async throws {
        // Arrange
        var incomplete = resultRecord(number: 4)
        try #require(incomplete[field] != nil)
        incomplete[field] = isNull ? NSNull() : nil
        let repository = try repository(
            drivers: [driverRecord(), driverRecord(number: 4)],
            results: [resultRecord(), incomplete]
        )

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("드라이버 필드의 타입이 맞지 않으면 전체가 실패한다",
          arguments: ["session_key", "driver_number", "full_name", "name_acronym", "team_name"])
    func rejectsInvalidDriverField(field: String) async throws {
        // Arrange
        var invalid = driverRecord(number: 4)
        invalid[field] = [1]
        let repository = try repository(drivers: [driverRecord(), invalid], results: [])

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("순위를 제외한 결과 필드의 타입이 맞지 않으면 전체가 실패한다",
          arguments: ["session_key", "driver_number", "dnf", "dns", "dsq"])
    func rejectsInvalidResultField(field: String) async throws {
        // Arrange
        var invalid = resultRecord(number: 4)
        invalid[field] = "invalid"
        let repository = try repository(
            drivers: [driverRecord(), driverRecord(number: 4)],
            results: [resultRecord(), invalid]
        )

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("다른 세션의 자료가 섞이면 전체가 실패한다", arguments: ["drivers", "session_result"])
    func rejectsOtherSession(path: String) async throws {
        // Arrange
        var otherDriver = driverRecord(number: 4)
        var otherResult = resultRecord(number: 4)
        if path == "drivers" { otherDriver["session_key"] = 2 } else { otherResult["session_key"] = 2 }
        let repository = try repository(
            drivers: [driverRecord(), otherDriver],
            results: [resultRecord(), otherResult]
        )

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("두 응답 중 하나라도 손상되었거나 배열이 아니거나 HTTP 오류면 실패한다",
          arguments: ["drivers", "session_result"], [("[", 200), ("{}", 200), ("[]", 503)])
    func rejectsInvalidResponse(path: String, invalid: (body: String, status: Int)) async throws {
        // Arrange
        let drivers = try data([driverRecord()])
        let results = try data([resultRecord()])
        let repository = OpenF1SessionDetailProvider(client: OpenF1Client { request in
            let requested = request.url!.lastPathComponent
            guard requested != path else {
                return httpResponse(to: request, status: invalid.status, data: Data(invalid.body.utf8))
            }
            return httpResponse(to: request, data: requested == "drivers" ? drivers : results)
        })

        // Act / Assert
        await expectFailure(of: repository)
    }

    @Test("전송이 취소되면 CancellationError를 전달한다")
    func forwardsCancellation() async {
        // Arrange
        let repository = OpenF1SessionDetailProvider(client: OpenF1Client { _ in throw URLError(.cancelled) })

        // Act / Assert
        await #expect(throws: CancellationError.self) { try await repository.fetchDrivers(sessionID: 1) }
    }
}

// MARK: - 입력 준비

private extension SessionDetailRepositoryTests {
    func repository(drivers: [[String: Any]], results: [[String: Any]]) throws -> any SessionDetailRepository {
        repository(drivers: try data(drivers), results: try data(results))
    }

    func repository(drivers: Data, results: Data) -> any SessionDetailRepository {
        OpenF1SessionDetailProvider(client: OpenF1Client { request in
            let isDrivers = request.url!.lastPathComponent == "drivers"
            return httpResponse(to: request, data: isDrivers ? drivers : results)
        })
    }

    func data(_ records: [[String: Any]]) throws -> Data {
        try JSONSerialization.data(withJSONObject: records)
    }

    func driverRecord(number: Int = 1) -> [String: Any] {
        [
            "session_key": 1,
            "driver_number": number,
            "full_name": "Test DRIVER",
            "name_acronym": "TST",
            "team_name": "Test Team"
        ]
    }

    func resultRecord(number: Int = 1, position: Int = 1) -> [String: Any] {
        [
            "session_key": 1,
            "driver_number": number,
            "position": position,
            "dnf": false,
            "dns": false,
            "dsq": false
        ]
    }
}

// MARK: - 기대값과 비교

private extension SessionDetailRepositoryTests {
    func driver(number: Int = 1, result: SessionResult?) -> SessionDriver {
        SessionDriver(
            driverNumber: number,
            name: "Test DRIVER",
            acronym: "TST",
            teamName: "Test Team",
            result: result
        )
    }

    func result(position: Int) -> SessionResult {
        SessionResult(position: position, didNotFinish: false, didNotStart: false, isDisqualified: false)
    }

    /// 계약이 순서를 보장하지 않으므로 번호 순으로 맞춰 비교한다.
    func sortedByNumber(_ drivers: [SessionDriver]) -> [SessionDriver] {
        drivers.sorted { $0.driverNumber < $1.driverNumber }
    }

    /// 취소가 아닌 오류로 끝나는지 확인한다. 오류의 구체 타입은 계약에 없다.
    func expectFailure(
        of repository: any SessionDetailRepository,
        sourceLocation: SourceLocation = #_sourceLocation
    ) async {
        await #expect(sourceLocation: sourceLocation) {
            try await repository.fetchDrivers(sessionID: 1)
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
