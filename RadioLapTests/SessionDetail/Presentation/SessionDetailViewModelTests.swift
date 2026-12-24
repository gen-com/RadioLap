//
//  SessionDetailViewModelTests.swift
//  RadioLapTests
//

import Foundation
import Observation
import Testing

@MainActor
final class SessionDetailViewModelTests {

    // MARK: - 테스트: 초기 상태와 조회

    @Test("초기 상태는 idle이며 받은 세션을 제공하고 조회하지 않는다")
    func startsIdleWithoutRequest() async throws {
        try await withPresentation { presentation, repository in
            // Act / Assert
            #expect(presentation.session == session)
            #expect(presentation.state == .idle)
            #expect(await repository.requests.isEmpty)
        }
    }

    @Test("load는 관찰 가능한 loading으로 즉시 전환하고 세션 식별자로 조회한다")
    func startsLoading() async throws {
        try await withPresentation { presentation, repository in
            await confirmation("loading 변경 알림") { changed in
                withObservationTracking {
                    _ = presentation.state
                } onChange: { changed() }

                // Act
                presentation.load()

                // Assert
                #expect(presentation.state == .loading)
            }
            let request = try await repository.request(at: 0)
            #expect(request.sessionID == session.id)
        }
    }

    // MARK: - 테스트: 결과 반영

    @Test("정렬된 드라이버를 결과와 순위의 유무로 나누고 순서를 유지한다")
    func groupsDriversInOrder() async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            let first = driver(44, result(1))
            let second = driver(1, result(2, didNotFinish: true))
            let unranked = driver(3, result(nil))
            let unavailable = driver(2, nil)
            presentation.load()
            let request = try await repository.request(at: 0)

            // Act
            try await repository.complete(request, with: .success([unavailable, second, unranked, first]))

            // Assert
            try await waitForState(.content([
                SessionDriverGroup(kind: .ranked, drivers: [first, second]),
                SessionDriverGroup(kind: .unranked, drivers: [unranked]),
                SessionDriverGroup(kind: .resultsUnavailable, drivers: [unavailable])
            ]), in: presentation)
        }
    }

    @Test("드라이버가 없는 그룹은 만들지 않는다", arguments: GroupCase.allCases)
    func omitsEmptyGroups(groupCase: GroupCase) async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            let (member, kind): (SessionDriver, SessionDriverGroup.Kind) = switch groupCase {
            case .ranked: (driver(1, result(1)), .ranked)
            case .unranked: (driver(1, result(nil)), .unranked)
            case .resultsUnavailable: (driver(1, nil), .resultsUnavailable)
            }
            presentation.load()
            let request = try await repository.request(at: 0)

            // Act
            try await repository.complete(request, with: .success([member]))

            // Assert
            try await waitForState(.content([SessionDriverGroup(kind: kind, drivers: [member])]), in: presentation)
        }
    }

    @Test("드라이버가 없으면 content가 아닌 empty로 반영한다")
    func showsEmptyResult() async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            presentation.load()
            let request = try await repository.request(at: 0)

            // Act
            try await repository.complete(request, with: .success([]))

            // Assert
            try await waitForState(.empty, in: presentation)
        }
    }

    @Test("일반 오류는 안내가 있는 failed로 반영하고 다시 조회할 수 있다")
    func retriesAfterFailure() async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            presentation.load()
            let first = try await repository.request(at: 0)

            // Act
            try await repository.complete(first, with: .failure(URLError(.notConnectedToInternet)))

            // Assert
            try await waitForState(.failed(message: failureMessage), in: presentation)

            // Act
            presentation.load()

            // Assert
            #expect(presentation.state == .loading)
            let retry = try await repository.request(at: 1)
            #expect(retry.sessionID == session.id)
            try await repository.complete(retry, with: .success(sampleDrivers))
            try await waitForState(sampleContent, in: presentation)
        }
    }

    @Test("Repository의 CancellationError는 실패 안내 없이 idle로 반영한다")
    func showsCancellation() async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            presentation.load()
            let request = try await repository.request(at: 0)

            // Act
            try await repository.complete(request, with: .failure(CancellationError()))

            // Assert
            try await waitForState(.idle, in: presentation)
        }
    }

    // MARK: - 테스트: 취소와 최신 요청

    @Test("진행 중 요청을 취소하면 즉시 idle로 바뀌고 다시 조회할 수 있다")
    func cancelsAndLoadsAgain() async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            presentation.load()
            let first = try await repository.request(at: 0)

            // Act
            presentation.cancel()

            // Assert
            #expect(presentation.state == .idle)
            try await repository.waitForCancellation(of: first)
            // 취소된 작업의 실제 종료를 기다리지 않고 다음 조회를 시작한다.
            presentation.load()
            let next = try await repository.request(at: 1)
            try await repository.complete(next, with: .success(sampleDrivers))
            try await waitForState(sampleContent, in: presentation)
        }
    }

    @Test("취소한 요청의 늦은 성공·실패·취소는 idle을 변경하지 않는다", arguments: LateResponse.allCases)
    func ignoresCancelledResponse(response: LateResponse) async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            presentation.load()
            let request = try await repository.request(at: 0)
            presentation.cancel()

            // Act / Assert
            try await expectStateRemains(.idle, in: presentation) {
                try await repository.complete(request, with: result(response))
            }
        }
    }

    @Test("새 조회가 이전 요청을 취소하고 이전 응답은 최신 결과를 덮지 않는다", arguments: LateResponse.allCases)
    func keepsLatestResult(response: LateResponse) async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            presentation.load()
            let old = try await repository.request(at: 0)
            presentation.load()
            let latest = try await repository.request(at: 1)
            try await repository.waitForCancellation(of: old)
            try await repository.complete(latest, with: .success(sampleDrivers))
            try await waitForState(sampleContent, in: presentation)

            // Act / Assert
            try await expectStateRemains(sampleContent, in: presentation) {
                try await repository.complete(old, with: result(response))
            }
        }
    }

    @Test("이전 요청이 먼저 끝나도 최신 loading을 유지하고 현재 요청을 취소할 수 있다")
    func preservesCurrentRequestAfterOldResponse() async throws {
        try await withPresentation { presentation, repository in
            // Arrange
            presentation.load()
            let old = try await repository.request(at: 0)
            presentation.load()
            let latest = try await repository.request(at: 1)

            // Act / Assert
            try await expectStateRemains(.loading, in: presentation) {
                try await repository.complete(old, with: .success([]))
            }
            presentation.cancel()
            #expect(presentation.state == .idle)
            try await repository.waitForCancellation(of: latest)
        }
    }

    @Test("진행 중인 조회가 없으면 cancel은 상태를 유지한다")
    func keepsStateWithoutRequest() async throws {
        try await withPresentation { presentation, repository in
            // Act / Assert: 조회 전
            presentation.cancel()
            #expect(presentation.state == .idle)

            // Arrange
            presentation.load()
            let request = try await repository.request(at: 0)
            try await repository.complete(request, with: .success(sampleDrivers))
            try await waitForState(sampleContent, in: presentation)

            // Act
            presentation.cancel()

            // Assert: 조회 완료 후
            #expect(presentation.state == sampleContent)
        }
    }
}

// MARK: - 테스트 입력

private extension SessionDetailViewModelTests {
    var failureMessage: String { "세션 정보를 불러오지 못했습니다. 다시 시도해주세요." }

    var session: Session {
        Session(
            id: 99,
            kind: .qualifying,
            meetingName: "Test Grand Prix",
            location: "Test Circuit",
            season: 2026,
            isCancelled: false,
            startsAt: Date(timeIntervalSince1970: 100),
            endsAt: Date(timeIntervalSince1970: 200)
        )
    }

    var sampleDrivers: [SessionDriver] { [driver(1, result(1))] }

    var sampleContent: SessionDetailState {
        .content([SessionDriverGroup(kind: .ranked, drivers: sampleDrivers)])
    }

    func driver(_ number: Int, _ result: SessionResult?) -> SessionDriver {
        SessionDriver(driverNumber: number, name: "Driver \(number)", acronym: nil, teamName: nil, result: result)
    }

    func result(_ position: Int?, didNotFinish: Bool = false) -> SessionResult {
        SessionResult(position: position, didNotFinish: didNotFinish, didNotStart: false, isDisqualified: false)
    }

    func result(_ response: LateResponse) -> Result<[SessionDriver], any Error> {
        switch response {
        case .success: .success([])
        case .failure: .failure(URLError(.timedOut))
        case .cancellation: .failure(CancellationError())
        }
    }
}

// MARK: - 준비와 정리

private extension SessionDetailViewModelTests {
    /// 각 테스트가 독립적인 대상과 대역을 사용하며, 중간 검증 실패 시에도 미완료 요청을 해제한다.
    func withPresentation(
        _ test: (any SessionDetailPresentation, SessionDetailRepositorySpy) async throws -> Void
    ) async throws {
        let repository = SessionDetailRepositorySpy()
        let presentation: any SessionDetailPresentation = SessionDetailViewModel(
            session: session,
            repository: repository
        )
        do {
            try await test(presentation, repository)
        } catch {
            presentation.cancel()
            await repository.close()
            throw error
        }
        presentation.cancel()
        await repository.close()
    }
}

// MARK: - 비동기 상태 확인

private extension SessionDetailViewModelTests {
    func waitForState(_ expected: SessionDetailState, in presentation: any SessionDetailPresentation) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while presentation.state != expected, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        try #require(presentation.state == expected, "예상 상태에 도달하지 않았습니다.")
    }

    /// 늦은 응답 전달 전 관찰을 시작해 200ms 동안 상태 변경이 없는지 확인한다.
    /// 이 제한된 관찰 구간은 내부 작업의 종료나 이후 모든 시점의 무변경을 보장하지 않는다.
    func expectStateRemains(
        _ expected: SessionDetailState,
        in presentation: any SessionDetailPresentation,
        after action: () async throws -> Void
    ) async throws {
        try #require(presentation.state == expected)
        try await confirmation("늦은 응답으로 상태가 변경되지 않는다", expectedCount: 0) { changed in
            withObservationTracking {
                _ = presentation.state
            } onChange: { changed() }
            try await action()
            try await Task.sleep(for: .milliseconds(200))
            #expect(presentation.state == expected)
        }
    }
}

// MARK: - 매개변수 사례

extension SessionDetailViewModelTests {
    enum LateResponse: CaseIterable, Sendable { case success, failure, cancellation }
    enum GroupCase: CaseIterable, Sendable { case ranked, unranked, resultsUnavailable }
}
