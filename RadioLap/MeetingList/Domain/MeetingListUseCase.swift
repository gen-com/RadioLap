//
//  MeetingListUseCase.swift
//  RadioLap
//

import Foundation

/// 끝난 세션이 있는 대회를 최신순으로 제공하는 계약.
nonisolated protocol MeetingListUseCase: Sendable {
    /// 지정한 시즌의 대회에서 취소되지 않고 기준 시각 전에 끝난 세션만 남겨 제공한다.
    /// 남은 세션이 없는 대회는 제외한다.
    ///
    /// - Parameters:
    ///   - year: 조회할 시즌 연도.
    ///   - endedBefore: 종료 판단 기준인 절대 시각. 이 시각에 끝난 세션은 제외한다.
    /// - Returns: 시작 시각 내림차순의 대회 배열. 각 대회의 세션은 하나 이상이며 시작 시각 오름차순이다.
    ///   시각이 같으면 모두 id 오름차순이다. 해당하는 대회가 없으면 빈 배열이다.
    /// - Throws: Repository의 오류를 그대로 전달한다. 취소는 `CancellationError`로 전달한다.
    func fetchMeetings(year: Int, endedBefore: Date) async throws -> [Meeting]
}
