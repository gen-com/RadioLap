//
//  AppDelegate.swift
//  RadioLap
//

import UIKit
import RadioLapBrownfield

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        ReactNativeHostManager.shared.initialize()
        return true
    }
}
