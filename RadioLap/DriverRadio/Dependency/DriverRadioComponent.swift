//
//  DriverRadioComponent.swift
//  RadioLap
//

import Foundation

@MainActor
protocol DriverRadioDependency {
    var openF1Client: OpenF1Client { get }
}

/// 라디오의 ViewModel을 화면 전용 재생 객체와 함께 조립한다.
@MainActor
final class DriverRadioComponent {
    private let dependency: any DriverRadioDependency

    init(dependency: any DriverRadioDependency) {
        self.dependency = dependency
    }

    func viewModel(race: Race, driver: RaceDriver) -> DriverRadioViewModel {
        let repository = OpenF1DriverRadioProvider(client: dependency.openF1Client)
        return DriverRadioViewModel(
            race: race,
            driver: driver,
            useCase: DriverRadioInteractor(repository: repository),
            playback: RadioPlayer(transport: AVPlayerRadioAudioTransport())
        )
    }
}
