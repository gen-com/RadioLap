//
//  MeetingListState.swift
//  RadioLap
//

/// 목록·로딩·오류를 중복 보관하지 않는 화면 조회 상태.
enum MeetingListState: Equatable {
    /// 최초 조회 전 또는 조회 취소 후.
    case idle
    /// 유효한 조회가 진행 중.
    case loading
    /// UseCase가 제공한 순서를 유지하는 비어 있지 않은 목록.
    case content([Meeting])
    /// 정상 조회했으나 표시할 대회가 없음.
    case empty
    /// 조회 실패와 사용자 안내.
    case failed(message: String)
}
