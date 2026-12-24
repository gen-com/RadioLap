//
//  SessionDetailView.swift
//  RadioLap
//

import SwiftUI

struct SessionDetailView: View {
    @State private var viewModel: any SessionDetailPresentation

    init(session: Session, component: SessionDetailComponent) {
        _viewModel = State(initialValue: component.viewModel(session: session))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionDetailHeaderView(session: viewModel.session)
                SessionDetailContentView(
                    state: viewModel.state,
                    sessionKind: viewModel.session.kind,
                    onRetry: { viewModel.load() }
                )
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemBackground))
        .navigationTitle(viewModel.session.meetingName)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("sessionDetail.\(viewModel.session.id)")
        .task {
            guard viewModel.state == .idle else { return }
            viewModel.load()
        }
        .onDisappear { viewModel.cancel() }
    }
}
