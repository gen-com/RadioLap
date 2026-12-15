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

    /// 세션별 리소스 이름으로 번들의 참가자·결과 자료를 읽는다. 초기화 자체로 조회하지 않는다.
    init(bundle: Bundle, sessionResources: [Int: (drivers: String, results: String)]) {
        self.init { sessionID in
            guard let names = sessionResources[sessionID],
                  let drivers = bundle.url(forResource: names.drivers, withExtension: "json"),
                  let results = bundle.url(forResource: names.results, withExtension: "json")
            else { throw CocoaError(.fileNoSuchFile) }
            let driversData = try Data(contentsOf: drivers)
            try Task.checkCancellation()
            return (driversData, try Data(contentsOf: results))
        }
    }

    /// 요청 세션의 자료를 해석하고 중복과 연결 부재를 보존한 후보를 반환한다.
    /// - Parameter sessionID: 목록에서 선택한 세션 식별자.
    /// - Returns: 정제 전 참가자와 미연결 결과. 반환 순서는 보장하지 않는다.
    /// - Throws: 자료 읽기·해석·연결 오류 또는 CancellationError.
    @concurrent
    func fetchRaceDetailCandidate(sessionID: Int) async throws -> RaceDetailCandidate {
        do {
            try Task.checkCancellation()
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
