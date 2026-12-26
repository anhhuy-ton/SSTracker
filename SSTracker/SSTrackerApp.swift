//
//  SSTrackerApp.swift
//  SSTracker
//
//  Created by Huy Ton on 22/12/26.
//

import SwiftUI
import UserNotifications

@main
struct SSTrackerApp: App {
    @State private var model = TrackerModel()
    @State private var location = LocationProvider()
    // The notification center only holds its delegate weakly.
    private let presenter = ForegroundAlertPresenter()

    init() {
        UNUserNotificationCenter.current().delegate = presenter
    }

    var body: some Scene {
        WindowGroup {
            ContentView(startingAt: model.destinations)
                .environment(model)
                .environment(location)
        }
    }
}
