//
//  SessionDetailRepositoryStub.swift
//  RadioLapTests
//

import Foundation

/// 드라이버 목록 또는 오류만 공급한다. 정렬 정책은 포함하지 않는다.
nonisolated struct SessionDetailRepositoryStub: SessionDetailRepository {
    let load: @Sendable (Int) async throws -> [SessionDriver]

    func fetchDrivers(sessionID: Int) async throws -> [SessionDriver] {
        try await load(sessionID)
    }
}
