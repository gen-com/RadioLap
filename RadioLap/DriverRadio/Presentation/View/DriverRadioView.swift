//
//  DriverRadioView.swift
//  RadioLap
//

import SwiftUI

struct DriverRadioView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.timeZone) private var timeZone
    @State private var viewModel: (any DriverRadioPresentation)?

    private let race: Race
    private let driver: RaceDriver
    private let component: DriverRadioComponent

    init(race: Race, driver: RaceDriver, component: DriverRadioComponent) {
        self.race = race
        self.driver = driver
        self.component = component
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                DriverRadioHeaderView(race: race, driver: driver)

                if let viewModel {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("팀 라디오").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        Text("시간순 · \(timeZone.identifier)")
                            .font(.subheadline).foregroundStyle(.secondary)
                        RadioDataStatusView(title: "랩", state: viewModel.lapsState) { viewModel.retry(.laps) }
                        RadioDataStatusView(title: "순위", state: viewModel.positionsState) { viewModel.retry(.positions) }
                        RadioDataStatusView(title: "타이어", state: viewModel.stintsState) { viewModel.retry(.stints) }
                        RadioListView(viewModel: viewModel)
                    }
                } else {
                    ProgressView("라디오를 불러오는 중입니다")
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemBackground))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("driverRadio.\(race.sessionID).\(driver.driverNumber)")
        .task {
            if viewModel == nil { viewModel = component.viewModel(race: race, driver: driver) }
            viewModel?.load()
        }
        .onDisappear { viewModel?.leave() }
        .onChange(of: scenePhase) { _, phase in
            guard phase != .active else { return }
            viewModel?.pause()
        }
    }
}

private struct RadioListView: View {
    let viewModel: any DriverRadioPresentation

    var body: some View {
        switch viewModel.radioState {
        case .idle, .loading:
            ProgressView("라디오를 불러오는 중입니다")
        case .failed:
            RadioDataStatusView(title: "라디오", state: viewModel.radioState) { viewModel.retry(.radio) }
        case .loaded(let records) where records.isEmpty:
            Text("공개된 라디오 기록이 없습니다")
                .foregroundStyle(.secondary).padding(.vertical, 24)
        case .loaded(let records):
            RadioCardsView(records: records, viewModel: viewModel)
        }
    }
}

private struct RadioCardsView: View {
    let records: [RadioRecord]
    let viewModel: any DriverRadioPresentation

    var body: some View {
        ForEach(records) { record in
            let context = viewModel.context(for: record.id)
            RadioCardView(
                record: record,
                lap: context?.lap,
                expanded: viewModel.selectedRadioID == record.id,
                onSelect: { viewModel.selectRadio(record.id) }
            ) {
                RadioPlaybackView(
                    state: viewModel.playbackState,
                    position: viewModel.playbackPosition,
                    duration: viewModel.playbackDuration,
                    onPlay: { viewModel.play() },
                    onPause: { viewModel.pause() }
                )
                if let context {
                    RadioContextView(context: context, recordedAt: record.recordedAt)
                }
            }
        }
    }
}

private struct DriverRadioHeaderView: View {
    let race: Race
    let driver: RaceDriver

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(race.name) · \(String(race.season))")
                .font(.subheadline).foregroundStyle(.secondary)
            Text(driver.name).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            Text(driver.teamName ?? "팀 정보 없음").foregroundStyle(.secondary)
        }
    }
}

private struct RadioDataStatusView<Value: Equatable & Sendable>: View {
    let title: String
    let state: RadioLoadState<Value>
    let onRetry: () -> Void

    var body: some View {
        switch state {
        case .idle, .loading:
            ProgressView("\(title) 정보를 불러오는 중입니다").font(.subheadline)
        case .failed(let message):
            VStack(alignment: .leading, spacing: 4) {
                Text(message).font(.subheadline)
                Button("\(title) 다시 시도", action: onRetry).frame(minHeight: 44)
            }
        case .loaded:
            EmptyView()
        }
    }
}
