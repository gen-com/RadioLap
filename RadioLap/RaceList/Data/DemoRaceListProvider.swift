//
//  DemoRaceListProvider.swift
//  RadioLap
//

import Foundation

/// 저장된 JSON 또는 주입된 자료를 정제 전 후보로 변환한다.
nonisolated struct DemoRaceListProvider: RaceListRepository {
    enum ResourceError: Error, Equatable {
        case missingFile(String)
    }

    private let loadResponses: @Sendable (Int) async throws -> (meetings: Data, sessions: Data)
    private let decoder = OpenF1RaceCandidateDecoder()

    /// 요청 시즌에 맞는 원본 자료 공급 함수를 주입한다.
    init(loadResponses: @escaping @Sendable (Int) async throws -> (meetings: Data, sessions: Data)) {
        self.loadResponses = loadResponses
    }

    /// 요청 시즌과 무관하게 번들의 고정 데모 자료를 사용한다.
    init(bundle: Bundle) {
        let meetings = bundle.url(forResource: "meetings", withExtension: "json")
        let sessions = bundle.url(forResource: "sessions", withExtension: "json")
        self.init { _ in
            guard let meetings else { throw ResourceError.missingFile("meetings.json") }
            guard let sessions else { throw ResourceError.missingFile("sessions.json") }
            let meetingsData = try Data(contentsOf: meetings)
            try Task.checkCancellation()
            return (meetingsData, try Data(contentsOf: sessions))
        }
    }

    /// 요청 시즌을 자료 공급 함수에 전달하고, 응답을 연결해 정제 전 후보로 변환한다.
    @concurrent
    func fetchRaceCandidates(year: Int) async throws -> [RaceCandidate] {
        do {
            try Task.checkCancellation()
            let responses = try await loadResponses(year)
            try Task.checkCancellation()
            let candidates = try decoder.decode(meetings: responses.meetings, sessions: responses.sessions)
            try Task.checkCancellation()
            return candidates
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
