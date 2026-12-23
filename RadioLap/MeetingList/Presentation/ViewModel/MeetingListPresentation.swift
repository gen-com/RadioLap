//
//  MeetingListPresentation.swift
//  RadioLap
//

import Observation

/// 목록의 관찰 가능한 상태와 조회·취소 동작을 제공한다.
/// UseCase가 제공한 목록과 순서를 유지한다.
@MainActor
protocol MeetingListPresentation: AnyObject, Observable {
    /// 조회하고 표시하는 시즌. 2026으로 고정한다.
    var season: Int { get }

    /// 외부에서 읽기만 가능하며, 초기값은 idle이다.
    var state: MeetingListState { get }

    /// 모든 상태에서 이전 요청을 취소하고 즉시 loading으로 전환해 새로 조회한다.
    /// 마지막 유효 요청의 결과만 상태에 반영하며, 실패도 상태로 표현한다.
    func load()

    /// 진행 중인 요청을 취소하고 즉시 idle로 전환한다.
    /// 진행 중인 요청이 없으면 현재 상태를 유지한다.
    /// 취소된 요청의 늦은 결과는 반영하지 않으며 하위 작업의 즉시 종료를 보장하지 않는다.
    func cancel()
}
