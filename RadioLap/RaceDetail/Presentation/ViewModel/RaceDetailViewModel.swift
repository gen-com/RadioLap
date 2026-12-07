//
//  RaceDetailViewModel.swift
//  RadioLap
//

import Foundation
import Observation

/// 선택한 레이스를 보존하며 유효한 조회 결과를 드라이버 표시 상태로 구성한다.
@MainActor
@Observable
final class RaceDetailViewModel: RaceDetailPresentation {
    let race: Race
    private(set) var state: RaceDetailState = .idle

    private let useCase: any RaceDetailUseCase

    @ObservationIgnored
    private var loadingTask: Task<Void, Never>?

    init(race: Race, useCase: any RaceDetailUseCase) {
        self.race = race
        self.useCase = useCase
    }

    func load() {
        loadingTask?.cancel()
        state = .loading
        let race = race
        let useCase = useCase

        loadingTask = Task { [weak self] in
            guard !Task.isCancelled else { return }

            let result: Result<RaceDetail, any Error>
            do {
                result = .success(try await useCase.fetchRaceDetail(race: race))
            } catch {
                result = .failure(error)
            }

            // 취소된 이전 작업은 현재 요청의 참조와 상태를 변경하지 않는다.
            guard !Task.isCancelled, let self else { return }
            self.loadingTask = nil
            self.apply(result)
        }
    }

    func cancel() {
        guard let task = loadingTask else { return }
        task.cancel()
        loadingTask = nil
        state = .idle
    }

    private func apply(_ result: Result<RaceDetail, any Error>) {
        switch result {
        case .success(let detail):
            state = detail.drivers.isEmpty ? .empty : .content(groupDrivers(detail.drivers))
        case .failure(is CancellationError):
            state = .idle
        case .failure:
            state = .failed(message: "레이스 정보를 불러오지 못했습니다. 다시 시도해주세요.")
        }
    }

    /// 표시 순서대로 그룹을 구성하며 참가자가 없는 그룹은 만들지 않는다.
    private func groupDrivers(_ drivers: [RaceDriver]) -> [RaceDriverGroup] {
        let displayOrder: [RaceDriverGroup.Kind] = [.ranked, .unranked, .resultsUnavailable]
        return displayOrder.compactMap { kind in
            let members = drivers.filter { classifyDriver($0) == kind }
            guard !members.isEmpty else { return nil }
            return RaceDriverGroup(kind: kind, drivers: sortDrivers(members))
        }
    }

    /// 결과와 순위의 유무로 참가자가 속할 그룹을 정한다.
    private func classifyDriver(_ driver: RaceDriver) -> RaceDriverGroup.Kind {
        guard let result = driver.result else { return .resultsUnavailable }
        return result.position == nil ? .unranked : .ranked
    }

    /// 순위 오름차순으로 정렬하고, 순위가 같거나 없으면 드라이버 번호 오름차순으로 정렬한다.
    private func sortDrivers(_ drivers: [RaceDriver]) -> [RaceDriver] {
        drivers.sorted { lhs, rhs in
            if let left = lhs.result?.position, let right = rhs.result?.position, left != right {
                return left < right
            }
            return lhs.driverNumber < rhs.driverNumber
        }
    }
}
