//
//  RaceListComponent.swift
//  RadioLap
//

import Foundation

@MainActor
protocol RaceListDependency {
    var openF1Client: OpenF1Client { get }
}

/// 목록의 ViewModel을 조립하고 상세 기능의 Component를 제공한다.
@MainActor
final class RaceListComponent: RaceDetailDependency {
    private let dependency: any RaceListDependency

    var openF1Client: OpenF1Client { dependency.openF1Client }

    init(dependency: any RaceListDependency) {
        self.dependency = dependency
    }

    func viewModel() -> RaceListViewModel {
        let repository = OpenF1RaceListProvider(client: dependency.openF1Client)
        return RaceListViewModel(useCase: RaceListInteractor(repository: repository))
    }

    func raceDetailComponent() -> RaceDetailComponent {
        RaceDetailComponent(dependency: self)
    }
}
