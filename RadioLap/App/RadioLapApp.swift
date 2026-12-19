//
//  RadioLapApp.swift
//  RadioLap
//

import SwiftUI

@main
struct RadioLapApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var timeZone = TimeZone.current

    private let component = AppComponent()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                RaceListView(component: component.raceListComponent())
            }
            .environment(\.timeZone, timeZone)
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                timeZone = .current
            }
        }
    }
}
