//
//  RaceDetailComponent.swift
//  RadioLap
//

import Foundation

@MainActor
protocol RaceDetailDependency {
    var openF1Client: OpenF1Client { get }
}

/// 상세의 ViewModel을 조립하고 라디오 기능의 Component를 제공한다.
@MainActor
final class RaceDetailComponent: DriverRadioDependency {
    private let dependency: any RaceDetailDependency

    var openF1Client: OpenF1Client { dependency.openF1Client }

    init(dependency: any RaceDetailDependency) {
        self.dependency = dependency
    }

    func viewModel(race: Race) -> RaceDetailViewModel {
        let repository = OpenF1RaceDetailProvider(client: dependency.openF1Client)
        return RaceDetailViewModel(race: race, useCase: RaceDetailInteractor(repository: repository))
    }

    func driverRadioComponent() -> DriverRadioComponent {
        DriverRadioComponent(dependency: self)
    }
}
