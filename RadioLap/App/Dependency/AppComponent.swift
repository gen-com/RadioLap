//
//  AppComponent.swift
//  RadioLap
//

import Foundation

/// 앱 수명 동안 공유할 OpenF1Client를 소유하고, 시작 기능의 Component를 제공한다.
@MainActor
final class AppComponent: RaceListDependency {
    let openF1Client = OpenF1Client()

    func raceListComponent() -> RaceListComponent {
        RaceListComponent(dependency: self)
    }
}
