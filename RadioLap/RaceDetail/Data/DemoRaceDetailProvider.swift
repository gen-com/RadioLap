//
//  DemoRaceDetailProvider.swift
//  RadioLap
//

import Foundation

nonisolated struct DemoRaceDetailProvider: RaceDetailRepository {
    private let loadResponses: @Sendable (Int) async throws -> (drivers: Data, results: Data)
    private let decoder = OpenF1RaceDetailCandidateDecoder()

    /// 요청 세션에 맞는 원본 자료 공급 함수를 주입한다.
    init(loadResponses: @escaping @Sendable (Int) async throws -> (drivers: Data, results: Data)) {
        self.loadResponses = loadResponses
    }

    @concurrent
    func fetchRaceDetailCandidate(sessionID: Int) async throws -> RaceDetailCandidate {
        do {
            let responses = try await loadResponses(sessionID)
            try Task.checkCancellation()
            let candidate = try decoder.decode(
                drivers: responses.drivers,
                results: responses.results,
                sessionID: sessionID
            )
            try Task.checkCancellation()
            return candidate
        } catch {
            throw cancellationPrioritized(error)
        }
    }

    /// 취소된 작업은 다른 오류보다 취소를 우선하고, 전송 계층의 취소도 CancellationError로 통일한다.
    private func cancellationPrioritized(_ error: any Error) -> any Error {
        let isCancellation = error is CancellationError || (error as? URLError)?.code == .cancelled
        return Task.isCancelled || isCancellation ? CancellationError() : error
    }
}
