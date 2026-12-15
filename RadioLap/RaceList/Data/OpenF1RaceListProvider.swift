//
//  OpenF1RaceListProvider.swift
//  RadioLap
//

import Foundation

/// 실제 API에서 자료를 조회하여 Repository 계약에 맞게 반환한다.
nonisolated struct OpenF1RaceListProvider: RaceListRepository {
    private let client: OpenF1Client
    private let decoder = OpenF1RaceCandidateDecoder()

    init(client: OpenF1Client) {
        self.client = client
    }

    @concurrent
    func fetchRaceCandidates(year: Int) async throws -> [RaceCandidate] {
        do {
            try Task.checkCancellation()
            let responses = try await requestResponses(year: year)
            try Task.checkCancellation()
            let candidates = try decoder.decode(meetings: responses.meetings, sessions: responses.sessions)
            try Task.checkCancellation()
            return candidates
        } catch {
            throw cancellationPrioritized(error)
        }
    }

    /// 대회와 레이스 세션 자료를 순차 요청한다.
    private func requestResponses(year: Int) async throws -> (meetings: Data, sessions: Data) {
        let meetings = try await client.request(OpenF1Request(
            path: .meetings, query: MeetingsQuery(year: year)
        ))
        let sessions = try await client.request(OpenF1Request(
            path: .sessions, query: SessionsQuery(year: year, sessionName: "Race")
        ))
        return (meetings, sessions)
    }

    /// 취소된 작업은 다른 오류보다 취소를 우선하고, 전송 계층의 취소도 CancellationError로 통일한다.
    private func cancellationPrioritized(_ error: any Error) -> any Error {
        let isCancellation = error is CancellationError || (error as? URLError)?.code == .cancelled
        return Task.isCancelled || isCancellation ? CancellationError() : error
    }
}

private nonisolated struct MeetingsQuery: Encodable, Sendable {
    let year: Int
}

private nonisolated struct SessionsQuery: Encodable, Sendable {
    let year: Int
    let sessionName: String

    private enum CodingKeys: String, CodingKey {
        case year
        case sessionName = "session_name"
    }
}
