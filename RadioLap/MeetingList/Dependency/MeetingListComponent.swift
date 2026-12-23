//
//  MeetingListComponent.swift
//  RadioLap
//

import Foundation

@MainActor
protocol MeetingListDependency {
    var openF1Client: OpenF1Client { get }
}

/// 대회 목록의 ViewModel을 조립한다.
@MainActor
final class MeetingListComponent {
    private let dependency: any MeetingListDependency

    init(dependency: any MeetingListDependency) {
        self.dependency = dependency
    }

    func viewModel() -> MeetingListViewModel {
        let repository = OpenF1MeetingListProvider(client: dependency.openF1Client)
        return MeetingListViewModel(useCase: MeetingListInteractor(repository: repository))
    }
}
