//
//  SessionDetailComponent.swift
//  RadioLap
//

import Foundation

@MainActor
protocol SessionDetailDependency {
    var openF1Client: OpenF1Client { get }
}

/// 세션 상세의 ViewModel을 조립한다.
@MainActor
final class SessionDetailComponent {
    private let dependency: any SessionDetailDependency

    init(dependency: any SessionDetailDependency) {
        self.dependency = dependency
    }

    func viewModel(session: Session) -> SessionDetailViewModel {
        SessionDetailViewModel(
            session: session,
            repository: OpenF1SessionDetailProvider(client: dependency.openF1Client)
        )
    }
}
