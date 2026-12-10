//
//  DriverRadioViewModel.swift
//  RadioLap
//

import Foundation
import Observation

/// 자료별 요청과 교신 선택을 관리하고 상황 계산·오디오 제어를 각 계약에 위임한다.
@MainActor
@Observable
final class DriverRadioViewModel: DriverRadioPresentation {
    let race: Race
    let driver: RaceDriver
    private(set) var radioState: RadioLoadState<[RadioRecord]> = .idle
    private(set) var lapsState: RadioLoadState<[DriverLap]> = .idle
    private(set) var positionsState: RadioLoadState<[DriverPosition]> = .idle
    private(set) var stintsState: RadioLoadState<[DriverStint]> = .idle
    private(set) var selectedRadioID: RadioRecordID?

    var playbackState: RadioPlaybackState { playback.state }
    var playbackPosition: TimeInterval? { playback.position }
    var playbackDuration: TimeInterval? { playback.duration }

    private let useCase: any DriverRadioUseCase
    private let playback: any RadioPlayback
    @ObservationIgnored private var tasks: [RadioDataKind: Task<Void, Never>] = [:]

    init(race: Race, driver: RaceDriver, useCase: any DriverRadioUseCase, playback: any RadioPlayback) {
        self.race = race
        self.driver = driver
        self.useCase = useCase
        self.playback = playback
    }

    func load() {
        if radioState == .idle { request(.radio) }
        if lapsState == .idle { request(.laps) }
        if positionsState == .idle { request(.positions) }
        if stintsState == .idle { request(.stints) }
    }

    func retry(_ data: RadioDataKind) {
        guard canRetry(data) else { return }
        request(data)
    }

    func selectRadio(_ id: RadioRecordID) {
        guard records.contains(where: { $0.id == id }) else { return }
        playback.stop()
        selectedRadioID = selectedRadioID == id ? nil : id
    }

    func play() {
        guard let selected = records.first(where: { $0.id == selectedRadioID }) else { return }
        switch playback.state {
        case .idle, .ended, .failed: playback.play(url: selected.recordingURL)
        case .paused: playback.resume()
        case .preparing, .playing: break
        }
    }

    func pause() {
        playback.pause()
    }

    func deactivate() {
        playback.deactivate()
    }

    func leave() {
        cancelRequests()
        selectedRadioID = nil
        playback.stop()
    }

    func context(for id: RadioRecordID) -> RadioContext? {
        guard let record = records.first(where: { $0.id == id }) else { return nil }
        return useCase.resolveContext(recordedAt: record.recordedAt, laps: loaded(lapsState),
                                      positions: loaded(positionsState), stints: loaded(stintsState))
    }

    private var records: [RadioRecord] { loaded(radioState) ?? [] }

    private func loaded<Value>(_ state: RadioLoadState<Value>) -> Value? {
        if case .loaded(let value) = state { return value }
        return nil
    }

    /// 실패한 자료만 다시 요청할 수 있다.
    private func canRetry(_ kind: RadioDataKind) -> Bool {
        switch kind {
        case .radio: isFailed(radioState)
        case .laps: isFailed(lapsState)
        case .positions: isFailed(positionsState)
        case .stints: isFailed(stintsState)
        }
    }

    private func isFailed<Value>(_ state: RadioLoadState<Value>) -> Bool {
        if case .failed = state { return true }
        return false
    }

    /// 진행 중인 조회를 모두 취소하고 조회 중이던 자료를 idle로 돌린다.
    private func cancelRequests() {
        for task in tasks.values { task.cancel() }
        tasks.removeAll()
        if case .loading = radioState { radioState = .idle }
        if case .loading = lapsState { lapsState = .idle }
        if case .loading = positionsState { positionsState = .idle }
        if case .loading = stintsState { stintsState = .idle }
    }

    private func request(_ kind: RadioDataKind) {
        let useCase = useCase
        let sessionID = race.sessionID
        let driverNumber = driver.driverNumber
        switch kind {
        case .radio:
            start(kind, state: \.radioState) { try await useCase.fetchRadioRecords(sessionID: sessionID, driverNumber: driverNumber) }
        case .laps:
            start(kind, state: \.lapsState) { try await useCase.fetchLaps(sessionID: sessionID, driverNumber: driverNumber) }
        case .positions:
            start(kind, state: \.positionsState) { try await useCase.fetchPositions(sessionID: sessionID, driverNumber: driverNumber) }
        case .stints:
            start(kind, state: \.stintsState) { try await useCase.fetchStints(sessionID: sessionID, driverNumber: driverNumber) }
        }
    }

    private func start<Value: Equatable & Sendable>(
        _ kind: RadioDataKind, state: ReferenceWritableKeyPath<DriverRadioViewModel, RadioLoadState<Value>>,
        fetch: @escaping @Sendable () async throws -> Value
    ) {
        tasks[kind]?.cancel()
        self[keyPath: state] = .loading
        tasks[kind] = Task { [weak self] in
            guard !Task.isCancelled else { return }

            let result: Result<Value, any Error>
            do {
                result = .success(try await fetch())
            } catch {
                result = .failure(error)
            }

            // 취소된 작업은 현재 상태뿐 아니라 다음 요청의 작업 참조도 변경하지 않는다.
            guard !Task.isCancelled, let self else { return }
            self[keyPath: state] = self.loadState(for: result, kind: kind)
            self.tasks[kind] = nil
        }
    }

    /// 조회 결과를 화면 상태로 바꾼다. 취소는 실패 안내 없이 idle로 돌린다.
    private func loadState<Value>(for result: Result<Value, any Error>, kind: RadioDataKind) -> RadioLoadState<Value> {
        switch result {
        case .success(let value): .loaded(value)
        case .failure(is CancellationError): .idle
        case .failure: .failed(message: failureMessage(for: kind))
        }
    }

    private func failureMessage(for kind: RadioDataKind) -> String {
        switch kind {
        case .radio: "라디오 정보를 불러오지 못했습니다. 다시 시도해주세요."
        case .laps: "랩 정보를 불러오지 못했습니다. 다시 시도해주세요."
        case .positions: "순위 정보를 불러오지 못했습니다. 다시 시도해주세요."
        case .stints: "타이어 정보를 불러오지 못했습니다. 다시 시도해주세요."
        }
    }
}
