//
//  RaceDetailView.swift
//  RadioLap
//

import SwiftUI

/// 화면의 수명 동안 ViewModel을 소유하며, 조회 상태를 표시하고 화면 이동을 관리한다.
struct RaceDetailView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: any RaceDetailPresentation
    @State private var selection: DriverDestination?

    private let driverRadioComponent: DriverRadioComponent

    init(race: Race, component: RaceDetailComponent) {
        _viewModel = State(initialValue: component.viewModel(race: race))
        driverRadioComponent = component.driverRadioComponent()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Button(action: { dismiss() }) {
                    Label("레이스", systemImage: "chevron.left")
                        .font(.body)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("raceDetail.back")

                RaceDetailHeaderView(race: viewModel.race)
                RaceDetailContentView(
                    state: viewModel.state,
                    onReload: { viewModel.load() },
                    onSelect: { driver in
                        selection = DriverDestination(sessionID: viewModel.race.sessionID, driver: driver)
                    }
                )
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemBackground))
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .accessibilityIdentifier("raceDetail.\(viewModel.race.sessionID)")
        .task {
            guard viewModel.state == .idle else { return }
            viewModel.load()
        }
        .onDisappear { viewModel.cancel() }
        .navigationDestination(item: $selection) { destination in
            DriverRadioView(race: viewModel.race, driver: destination.driver, component: driverRadioComponent)
        }
    }
}

private struct DriverDestination: Hashable {
    let sessionID: Int
    let driver: RaceDriver

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.sessionID == rhs.sessionID && lhs.driver.driverNumber == rhs.driver.driverNumber
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(sessionID)
        hasher.combine(driver.driverNumber)
    }
}
