//
//  RaceListView.swift
//  RadioLap
//

import SwiftUI

struct RaceListView: View {
    @State private var viewModel: any RaceListPresentation
    @State private var selection: Race?

    private let raceDetailComponent: RaceDetailComponent

    init(component: RaceListComponent) {
        _viewModel = State(initialValue: component.viewModel())
        raceDetailComponent = component.raceDetailComponent()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                RaceListHeaderView()
                VStack(alignment: .leading, spacing: 12) {
                    RaceListSeasonHeaderView(season: viewModel.season)
                    RaceListContentView(
                        state: viewModel.state,
                        season: viewModel.season,
                        onSelect: { selection = $0 },
                        onRetry: { viewModel.load() }
                    )
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 32)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemBackground))
        .navigationTitle("레이스")
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard viewModel.state == .idle else { return }
            viewModel.load()
        }
        .onDisappear { viewModel.cancel() }
        .navigationDestination(item: $selection) { race in
            RaceDetailView(race: race, component: raceDetailComponent)
        }
    }
}

private struct RaceListHeaderView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("RADIO LAP")
                .font(.caption.weight(.medium))
                .tracking(2)
                .foregroundStyle(.secondary)
            Text("레이스")
                .font(.largeTitle.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("팀 라디오로 돌아보는 레이스")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct RaceListSeasonHeaderView: View {
    let season: Int

    var body: some View {
        HStack(spacing: 8) {
            Text(String(season)).font(.headline)
            Text("최신순")
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 5))
        }
    }
}
