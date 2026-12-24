//
//  SessionDetailState.swift
//  RadioLap
//

/// 세션의 기본 정보와 별도로 표시하는 드라이버 영역의 조회 상태.
enum SessionDetailState: Equatable {
    /// 최초 조회 전 또는 조회 취소 후.
    case idle
    /// 유효한 조회가 진행 중.
    case loading
    /// 표시 순서대로 나눈 비어 있지 않은 그룹 목록.
    case content([SessionDriverGroup])
    /// 정상 조회했으나 드라이버가 없음.
    case empty
    /// 조회 실패와 사용자 안내.
    case failed(message: String)
}
