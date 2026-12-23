//
//  MeetingListRepository.swift
//  RadioLap
//

import Foundation

/// 외부 자료를 조회·해석·연결하여 대회와 세션을 제공한다.
/// 목록에 보여 줄 세션의 선별과 정렬은 UseCase가 담당한다.
nonisolated protocol MeetingListRepository: Sendable {
    /// 지정한 시즌의 대회를 세션과 함께 제공한다. 취소된 세션과 끝나지 않은 세션도 포함한다.
    /// 필수 값이 없거나 앱이 다루지 않는 종류여서 모델로 만들 수 없는 자료만 제외한다.
    ///
    /// - Parameter year: 자료를 요청할 시즌 연도.
    /// - Returns: 대회와 세션의 순서를 보장하지 않는 배열. 연결된 세션이 없는 대회는 빈 sessions를 가진다.
    ///   제공할 대회가 없으면 빈 배열이다.
    /// - Throws: 조회에 실패하거나 응답에 해석할 수 없는 값이 하나라도 있으면 오류를 던지며, 빈 배열로 바꾸지 않는다.
    ///   취소는 `CancellationError`로 전달한다.
    func fetchMeetings(year: Int) async throws -> [Meeting]
}
