//
//  RadioLapApp.swift
//  RadioLap
//

import SwiftUI

@main
struct RadioLapApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var timeZone = TimeZone.current

    private let component = AppComponent()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                RaceListView(component: component.raceListComponent())
            }
            .environment(\.timeZone, timeZone)
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name.NSSystemTimeZoneDidChange)) { _ in
                timeZone = .current
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                timeZone = .current
            }
        }
    }
}
