//
//  OpenF1RaceDetailProvider.swift
//  RadioLap
//

import Foundation

nonisolated struct OpenF1RaceDetailProvider: RaceDetailRepository {
    private let client: OpenF1Client
    private let decoder = OpenF1RaceDetailCandidateDecoder()

    init(client: OpenF1Client) {
        self.client = client
    }

    @concurrent
    func fetchRaceDetailCandidate(sessionID: Int) async throws -> RaceDetailCandidate {
        do {
            try Task.checkCancellation()
            let responses = try await requestResponses(sessionID: sessionID)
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

    /// 참가자와 결과 자료를 순차 요청한다.
    private func requestResponses(sessionID: Int) async throws -> (drivers: Data, results: Data) {
        let query = SessionQuery(sessionKey: sessionID)
        let drivers = try await client.request(OpenF1Request(path: .drivers, query: query))
        let results = try await client.request(OpenF1Request(path: .sessionResult, query: query))
        return (drivers, results)
    }

    /// 취소된 작업은 다른 오류보다 취소를 우선하고, 전송 계층의 취소도 CancellationError로 통일한다.
    private func cancellationPrioritized(_ error: any Error) -> any Error {
        let isCancellation = error is CancellationError || (error as? URLError)?.code == .cancelled
        return Task.isCancelled || isCancellation ? CancellationError() : error
    }
}

private nonisolated struct SessionQuery: Encodable, Sendable {
    let sessionKey: Int

    private enum CodingKeys: String, CodingKey {
        case sessionKey = "session_key"
    }
}
