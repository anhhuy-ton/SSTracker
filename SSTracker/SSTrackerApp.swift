//
//  SSTrackerApp.swift
//  SSTracker
//
//  Created by Huy Ton on 22/12/26.
//

import AppSettings
import AppTheme
import PlacesMap
import ReinstallReminder
import SwiftUI
import Tracking
import UserNotifications

@main
struct SSTrackerApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var places = PlacesMapViewModel()
    @State private var settings = SettingsViewModel()
    // The notification center only holds its delegate weakly.
    private let presenter = ForegroundAlertPresenter()

    init() {
        UNUserNotificationCenter.current().delegate = presenter
    }

    var body: some Scene {
        WindowGroup {
            TabView {
                Tab("Map", systemImage: "map") { PlacesMapView(viewModel: places) }
                Tab("Settings", systemImage: "gearshape") { SettingsView(viewModel: settings) }
            }
            .appTheme()
            .onChange(of: scenePhase, initial: true) { _, phase in
                if phase == .active { Task { await ExpiryNotifications.refresh() } }
            }
        }
    }
}
