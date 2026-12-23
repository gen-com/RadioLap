//
//  MeetingListViewModel.swift
//  RadioLap
//

import Foundation
import Observation

@MainActor
@Observable
final class MeetingListViewModel: MeetingListPresentation {
    let season = 2026
    private(set) var state: MeetingListState = .idle

    private let useCase: any MeetingListUseCase
    private let now: () -> Date

    @ObservationIgnored
    private var loadingTask: Task<Void, Never>?

    /// - Parameters:
    ///   - useCase: 표시할 대회 목록을 제공한다.
    ///   - now: load 호출마다 한 번 읽는 종료 판단 기준 시각.
    init(useCase: any MeetingListUseCase, now: @escaping () -> Date = { .now }) {
        self.useCase = useCase
        self.now = now
    }

    func cancel() {
        guard let task = loadingTask else { return }

        task.cancel()
        loadingTask = nil
        state = .idle
    }

    func load() {
        loadingTask?.cancel()
        state = .loading
        let endedBefore = now()

        loadingTask = Task {
            guard !Task.isCancelled else { return }

            let result: Result<[Meeting], any Error>
            do {
                let meetings = try await useCase.fetchMeetings(year: season, endedBefore: endedBefore)
                result = .success(meetings)
            } catch {
                result = .failure(error)
            }

            guard !Task.isCancelled else { return }
            loadingTask = nil
            apply(result)
        }
    }

    private func apply(_ result: Result<[Meeting], any Error>) {
        switch result {
        case .success(let meetings):
            state = meetings.isEmpty ? .empty : .content(meetings)
        case .failure(is CancellationError):
            state = .idle
        case .failure:
            state = .failed(message: "대회 목록을 불러오지 못했습니다. 다시 시도해주세요.")
        }
    }
}
