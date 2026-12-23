//
//  MeetingListRepositoryStub.swift
//  RadioLapTests
//

import Foundation

/// 대회 목록 또는 오류만 공급한다. 선별·정렬 정책은 포함하지 않는다.
nonisolated struct MeetingListRepositoryStub: MeetingListRepository {
    let load: @Sendable (Int) async throws -> [Meeting]

    func fetchMeetings(year: Int) async throws -> [Meeting] {
        try await load(year)
    }
}
