//
//  OpenF1MeetingListProvider.swift
//  RadioLap
//

import Foundation

nonisolated struct OpenF1MeetingListProvider: MeetingListRepository {
    private let client: OpenF1Client
    private let decoder = OpenF1MeetingDecoder()

    init(client: OpenF1Client) {
        self.client = client
    }

    @concurrent
    func fetchMeetings(year: Int) async throws -> [Meeting] {
        do {
            let responses = try await requestResponses(year: year)
            try Task.checkCancellation()
            let meetings = try decoder.decode(meetings: responses.meetings, sessions: responses.sessions)
            try Task.checkCancellation()
            return meetings
        } catch {
            throw cancellationPrioritized(error)
        }
    }

    /// 시즌의 대회와 모든 세션 자료를 순차 요청한다.
    private func requestResponses(year: Int) async throws -> (meetings: Data, sessions: Data) {
        let query = SeasonQuery(year: year)
        let meetings = try await client.request(OpenF1Request(path: .meetings, query: query))
        let sessions = try await client.request(OpenF1Request(path: .sessions, query: query))
        return (meetings, sessions)
    }

    /// 취소된 작업은 다른 오류보다 취소를 우선하고, 전송 계층의 취소도 CancellationError로 통일한다.
    private func cancellationPrioritized(_ error: any Error) -> any Error {
        let isCancellation = error is CancellationError || (error as? URLError)?.code == .cancelled
        return Task.isCancelled || isCancellation ? CancellationError() : error
    }
}

private nonisolated struct SeasonQuery: Encodable, Sendable {
    let year: Int
}
