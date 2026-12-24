//
//  SessionDetailViewModel.swift
//  RadioLap
//

import Foundation
import Observation

@MainActor
@Observable
final class SessionDetailViewModel: SessionDetailPresentation, SessionDetailUseCase {
    let session: Session
    private(set) var state: SessionDetailState = .idle

    private let repository: any SessionDetailRepository

    @ObservationIgnored
    private var loadingTask: Task<Void, Never>?

    init(session: Session, repository: any SessionDetailRepository) {
        self.session = session
        self.repository = repository
    }

    func cancel() {
        guard let task = loadingTask else { return }

        task.cancel()
        loadingTask = nil
        state = .idle
    }

    func load() {
        loadingTask?.cancel()
        state = .loading

        loadingTask = Task {
            guard !Task.isCancelled else { return }

            let result: Result<[SessionDriver], any Error>
            do {
                let drivers = try await fetchDrivers(sessionID: session.id)
                result = .success(drivers)
            } catch {
                result = .failure(error)
            }

            guard !Task.isCancelled else { return }
            loadingTask = nil
            apply(result)
        }
    }

    func fetchDrivers(sessionID: Int) async throws -> [SessionDriver] {
        let drivers = try await repository.fetchDrivers(sessionID: sessionID)
        try Task.checkCancellation()
        return drivers.sorted { $0.sortKey < $1.sortKey }
    }

    private func apply(_ result: Result<[SessionDriver], any Error>) {
        switch result {
        case .success(let drivers):
            state = drivers.isEmpty ? .empty : .content(groups(of: drivers))
        case .failure(is CancellationError):
            state = .idle
        case .failure:
            state = .failed(message: "세션 정보를 불러오지 못했습니다. 다시 시도해주세요.")
        }
    }

    /// 받은 순서를 유지하며 나눈다. 드라이버가 없는 그룹은 만들지 않는다.
    private func groups(of drivers: [SessionDriver]) -> [SessionDriverGroup] {
        SessionDriverGroup.Kind.allCases.compactMap { kind in
            let members = drivers.filter { $0.groupKind == kind }
            return members.isEmpty ? nil : SessionDriverGroup(kind: kind, drivers: members)
        }
    }
}

private extension SessionDriver {
    var groupKind: SessionDriverGroup.Kind {
        guard let result else { return .resultsUnavailable }
        return result.position == nil ? .unranked : .ranked
    }

    /// 결과와 순위의 유무, 순위, 번호의 순서로 비교한다.
    nonisolated var sortKey: (group: Int, position: Int, driverNumber: Int) {
        guard let result else { return (2, 0, driverNumber) }
        guard let position = result.position else { return (1, 0, driverNumber) }
        return (0, position, driverNumber)
    }
}
