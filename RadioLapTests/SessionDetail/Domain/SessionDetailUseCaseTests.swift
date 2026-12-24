//
//  SessionDetailUseCaseTests.swift
//  RadioLapTests
//

import Foundation
import Testing

@MainActor
final class SessionDetailUseCaseTests {

    // MARK: - 테스트: 조회

    @Test("세션 식별자를 그대로 전달해 한 번만 조회한다")
    func requestsSessionOnce() async throws {
        // Arrange
        let repository = SessionDetailRepositorySpy()
        let useCase = useCase(repository)

        // Act
        let task = Task { try await useCase.fetchDrivers(sessionID: -7) }
        let request = try await repository.request(at: 0)
        try await repository.complete(request, with: .success([]))
        let drivers = try await task.value

        // Assert
        #expect(drivers.isEmpty)
        #expect(await repository.requests.map(\.sessionID) == [-7])
    }

    // MARK: - 테스트: 정렬

    @Test("순위 있음, 순위 없음, 결과 없음의 순서로 놓고 입력 순서의 영향을 받지 않는다", arguments: [false, true])
    func sortsByResult(isReversed: Bool) async throws {
        // Arrange: 번호만으로 정렬하면 통과할 수 없도록 번호와 순위의 순서를 다르게 둔다.
        let expected = [
            driver(44, result(1)), driver(4, result(3)), driver(16, result(3)), driver(1, result(20)),
            driver(3, result(nil)), driver(81, result(nil)),
            driver(2, nil), driver(63, nil)
        ]
        let shuffled = [2, 81, 1, 16, 63, 44, 3, 4].compactMap { number in
            expected.first { $0.driverNumber == number }
        }
        try #require(shuffled.count == expected.count)
        let supplied = isReversed ? shuffled.reversed() : shuffled
        let useCase = useCase(SessionDetailRepositoryStub { _ in supplied })

        // Act
        let drivers = try await useCase.fetchDrivers(sessionID: 1)

        // Assert
        #expect(drivers == expected)
    }

    @Test("미완주·미출발·실격은 순위에 따른 자리를 바꾸지 않는다")
    func ignoresStatusWhenSorting() async throws {
        // Arrange
        let expected = [
            driver(9, result(1, didNotFinish: true)),
            driver(8, result(2, isDisqualified: true)),
            driver(7, result(3)),
            driver(5, result(nil)),
            driver(6, result(nil, didNotFinish: true, didNotStart: true))
        ]
        let useCase = useCase(SessionDetailRepositoryStub { _ in expected.reversed() })

        // Act
        let drivers = try await useCase.fetchDrivers(sessionID: 1)

        // Assert
        #expect(drivers == expected)
    }

    // MARK: - 테스트: 실패와 취소

    @Test("Repository의 오류를 그대로 전달한다")
    func forwardsFailure() async {
        // Arrange
        let useCase = useCase(SessionDetailRepositoryStub { _ in throw URLError(.timedOut) })

        // Act / Assert
        await #expect(throws: URLError(.timedOut)) { try await useCase.fetchDrivers(sessionID: 1) }
    }

    @Test("취소는 Repository에 전파하고 CancellationError로 전달한다")
    func forwardsCancellation() async throws {
        // Arrange: Repository가 취소를 무시하고 성공을 돌려주는 경우에도 성공으로 끝나지 않아야 한다.
        let repository = SessionDetailRepositorySpy()
        let useCase = useCase(repository)
        let task = Task { try await useCase.fetchDrivers(sessionID: 1) }
        let request = try await repository.request(at: 0)

        // Act
        task.cancel()
        try await repository.waitForCancellation(of: request)
        try await repository.complete(request, with: .success([]))

        // Assert
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}

// MARK: - 준비

private extension SessionDetailUseCaseTests {
    func useCase(_ repository: any SessionDetailRepository) -> any SessionDetailUseCase {
        let session = Session(
            id: 1,
            kind: .race,
            meetingName: "Test Grand Prix",
            location: "Test Circuit",
            season: 2026,
            isCancelled: false,
            startsAt: Date(timeIntervalSince1970: 100),
            endsAt: Date(timeIntervalSince1970: 200)
        )
        return SessionDetailViewModel(session: session, repository: repository)
    }

    func driver(_ number: Int, _ result: SessionResult?) -> SessionDriver {
        SessionDriver(driverNumber: number, name: "Driver \(number)", acronym: nil, teamName: nil, result: result)
    }

    func result(
        _ position: Int?,
        didNotFinish: Bool = false,
        didNotStart: Bool = false,
        isDisqualified: Bool = false
    ) -> SessionResult {
        SessionResult(
            position: position,
            didNotFinish: didNotFinish,
            didNotStart: didNotStart,
            isDisqualified: isDisqualified
        )
    }
}
