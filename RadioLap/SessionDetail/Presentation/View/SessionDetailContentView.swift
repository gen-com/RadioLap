//
//  SessionDetailContentView.swift
//  RadioLap
//

import SwiftUI

struct SessionDetailContentView: View {
    let state: SessionDetailState
    let sessionKind: SessionKind
    let onRetry: () -> Void

    var body: some View {
        switch state {
        case .idle:
            EmptyView()
        case .loading:
            SessionDetailLoadingView()
        case .content(let groups):
            SessionDriverGroupsView(groups: groups, sessionKind: sessionKind)
        case .empty:
            SessionDetailMessageView(text: "참가 드라이버 정보가 없습니다", symbol: "person.2")
        case .failed(let message):
            SessionDetailFailureView(message: message, onRetry: onRetry)
        }
    }
}

private struct SessionDetailLoadingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("드라이버 정보를 불러오는 중입니다")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

private struct SessionDetailFailureView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            SessionDetailMessageView(text: message, symbol: "exclamationmark.circle")
            Button("다시 시도", action: onRetry)
                .buttonStyle(.borderedProminent)
                .tint(.primary)
                .accessibilityIdentifier("sessionDetail.retry")
        }
        .frame(maxWidth: .infinity)
    }
}

private struct SessionDetailMessageView: View {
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
        .padding(.top, 40)
        .padding(.bottom, 16)
    }
}
