//
//  DriverRadioPresentation.swift
//  RadioLap
//

import Foundation
import Observation

/// 선택한 레이스·드라이버와 자료별 조회·교신 선택·재생의 관찰 가능한 상태를 제공한다.
@MainActor
protocol DriverRadioPresentation: AnyObject, Observable {
    /// 상세에서 전달받아 화면 수명 동안 보존하는 레이스.
    var race: Race { get }
    /// 상세에서 선택한 참가자.
    var driver: RaceDriver { get }
    /// 공개 교신 조회 상태. UseCase가 제공한 순서를 유지한다.
    var radioState: RadioLoadState<[RadioRecord]> { get }
    /// 랩 조회 상태.
    var lapsState: RadioLoadState<[DriverLap]> { get }
    /// 순위 조회 상태.
    var positionsState: RadioLoadState<[DriverPosition]> { get }
    /// 스틴트 조회 상태.
    var stintsState: RadioLoadState<[DriverStint]> { get }
    /// 펼친 교신 하나의 식별자. 최초에는 nil이며 자동 선택하지 않는다.
    var selectedRadioID: RadioRecordID? { get }
    /// 재생 담당 객체가 제공하는 현재 상태.
    var playbackState: RadioPlaybackState { get }
    /// 확인된 재생 경과 시간(초). 모르면 nil이다.
    var playbackPosition: TimeInterval? { get }
    /// 확인된 전체 길이(초). 모르면 nil이다.
    var playbackDuration: TimeInterval? { get }

    /// idle인 자료만 조회를 시작한다. 자료마다 독립적으로 조회한다.
    func load()
    /// 실패한 지정 자료만 재요청하고 다른 자료·선택·재생은 유지한다.
    func retry(_ data: RadioDataKind)
    /// 같은 교신은 접고 다른 교신은 선택하며 기존 재생을 중지·초기화한다.
    /// 목록에 없는 식별자는 무시하고 자동 재생하지 않는다.
    func selectRadio(_ id: RadioRecordID)
    /// 선택한 교신을 재생한다. 일시정지는 재개하고 실패·종료는 처음부터 시작한다.
    /// 선택 없음·준비 중·재생 중에는 요청하지 않는다.
    func play()
    /// 위치를 보존하며 일시정지한다. 조회 자료와 선택은 유지한다.
    func pause()
    /// 조회 중이던 자료를 취소해 idle로 돌리고, 선택과 재생을 초기화한다.
    /// 이후 load()로 다시 조회할 수 있다.
    func leave()
    /// 교신의 기록 시각과 현재 성공한 자료로 계산한 상황. 목록에 없는 교신이면 nil이다.
    func context(for id: RadioRecordID) -> RadioContext?
}
