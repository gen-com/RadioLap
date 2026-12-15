//
//  RaceListContentView.swift
//  RadioLap
//

import SwiftUI

struct RaceListContentView: View {
    let state: RaceListState
    let season: Int
    let onSelect: (Race) -> Void
    let onRetry: () -> Void

    var body: some View {
        switch state {
        case .idle: EmptyView()
        case .loading: RaceListLoadingView()
        case .content(let races): RaceListRowsView(races: races, onSelect: onSelect)
        case .empty: RaceListMessageView(text: "\(season) 시즌에 조회할 수 있는 종료된 레이스가 없습니다", symbol: "flag.checkered")
        case .failed(let message): RaceListFailureView(message: message, onRetry: onRetry)
        }
    }
}

private struct RaceListLoadingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("레이스를 불러오는 중입니다")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 64)
    }
}

private struct RaceListRowsView: View {
    let races: [Race]
    let onSelect: (Race) -> Void

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(races) { race in
                RaceRowView(race: race) { onSelect(race) }
                Divider()
            }
        }
    }
}

private struct RaceListFailureView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            RaceListMessageView(text: message, symbol: "exclamationmark.circle")
            Button("다시 시도", action: onRetry)
                .buttonStyle(.borderedProminent)
                .tint(.primary)
                .accessibilityIdentifier("raceList.retry")
        }
        .padding(.bottom, 32)
    }
}

private struct RaceListMessageView: View {
    let text: String
    let symbol: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: symbol).font(.title).accessibilityHidden(true)
            Text(text).font(.subheadline).multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.top, 48)
        .padding(.bottom, 16)
    }
}
