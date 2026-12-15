//
//  RaceDetailView.swift
//  RadioLap
//

import SwiftUI

/// 화면의 수명 동안 ViewModel을 소유하며, 조회 상태를 표시하고 화면 이동을 관리한다.
struct RaceDetailView: View {
    @State private var viewModel: any RaceDetailPresentation
    @State private var selection: RaceDriver?

    private let driverRadioComponent: DriverRadioComponent

    init(race: Race, component: RaceDetailComponent) {
        _viewModel = State(initialValue: component.viewModel(race: race))
        driverRadioComponent = component.driverRadioComponent()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                RaceDetailHeaderView(race: viewModel.race)
                RaceDetailContentView(
                    state: viewModel.state,
                    onReload: { viewModel.load() },
                    onSelect: { selection = $0 }
                )
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemBackground))
        .navigationTitle(viewModel.race.name)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("raceDetail.\(viewModel.race.sessionID)")
        .task {
            guard viewModel.state == .idle else { return }
            viewModel.load()
        }
        .onDisappear { viewModel.cancel() }
        .navigationDestination(item: $selection) { driver in
            DriverRadioView(race: viewModel.race, driver: driver, component: driverRadioComponent)
        }
    }
}
