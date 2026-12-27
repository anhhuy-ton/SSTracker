//
//  SSTrackerTests.swift
//  SSTrackerTests
//
//  Created by Huy Ton on 22/12/26.
//

import CoreLocation
import Foundation
import Testing
import UserNotifications
@testable import Tracking

@MainActor
struct SSTrackerTests {
    private let alerts = FakeAlerts()
    private let defaults: UserDefaults
    private let cafe = Destination(name: "Cafe", coordinate: .init(latitude: 10.77, longitude: 106.7))

    init() {
        defaults = UserDefaults(suiteName: UUID().uuidString)!
    }

    private let office = Destination(name: "Office", coordinate: .init(latitude: 10.8, longitude: 106.65))

    private func makeModel() -> TrackerModel { TrackerModel(alerts: alerts, defaults: defaults) }

    @Test func requestFiresOnEveryEntryOnly() throws {
        let trigger = try #require(ProximityAlerts.makeRequest(for: cafe).trigger as? UNLocationNotificationTrigger)
        let region = try #require(trigger.region as? CLCircularRegion)
        #expect(trigger.repeats)
        #expect(region.notifyOnEntry)
        #expect(!region.notifyOnExit)
        #expect(region.radius == cafe.radius)
        #expect(region.center.latitude == cafe.latitude)
        #expect(region.center.longitude == cafe.longitude)
    }

    @Test func alertUsesCustomMessageOrDefault() {
        #expect(ProximityAlerts.makeRequest(for: cafe).content.body.hasPrefix("You're within about"))
        var custom = cafe
        custom.message = "Buy milk"
        #expect(ProximityAlerts.makeRequest(for: custom).content.body == "Buy milk")
    }

    @Test func alertTitleIsTheSameForEveryPlace() {
        #expect(ProximityAlerts.makeRequest(for: cafe).content.title == "You're close to tracking destination")
        #expect(ProximityAlerts.makeRequest(for: office).content.title == "You're close to tracking destination")
    }

    @Test func alertsWithOutdatedTextAreScheduledAgain() {
        let current = ProximityAlerts.makeRequest(for: cafe)
        #expect(ProximityAlerts.destinationID(of: current) == cafe.id)
        let outdated = UNNotificationRequest(
            identifier: current.identifier, content: UNMutableNotificationContent(), trigger: current.trigger)
        #expect(ProximityAlerts.destinationID(of: outdated) == nil)
    }

    @Test func loadsDestinationSavedBeforeMessagesExisted() throws {
        let json = #"{"id":"\#(cafe.id.uuidString)","name":"Cafe","latitude":10.77,"longitude":106.7,"radius":200,"isOn":true}"#
        #expect(try JSONDecoder().decode(Destination.self, from: Data(json.utf8)) == cafe)
    }

    @Test func savedDestinationSurvivesRelaunch() async {
        await makeModel().save(cafe, locationAllowed: true)
        #expect(makeModel().destinations == [cafe])
        #expect(alerts.scheduled == [cafe.id: cafe])
    }

    @Test func editingReplacesTheAlert() async {
        let model = makeModel()
        await model.save(cafe, locationAllowed: true)
        var edited = cafe
        edited.radius = 500
        await model.save(edited, locationAllowed: true)
        #expect(alerts.scheduled == [cafe.id: edited])
    }

    @Test func turningOffAndOnUpdatesTheAlert() async {
        let model = makeModel()
        await model.save(cafe, locationAllowed: true)
        await model.setOn(false, for: cafe.id, locationAllowed: true)
        #expect(alerts.scheduled.isEmpty)
        await model.setOn(true, for: cafe.id, locationAllowed: true)
        #expect(alerts.scheduled == [cafe.id: cafe])
    }

    @Test func removingCancelsAndForgets() async {
        let model = makeModel()
        await model.save(cafe, locationAllowed: true)
        model.remove(cafe.id)
        #expect(alerts.scheduled.isEmpty)
        #expect(makeModel().destinations.isEmpty)
    }

    @Test func schedulesOncePermissionsAreGranted() async {
        alerts.allowed = false
        let model = makeModel()
        await model.save(cafe, locationAllowed: false)
        #expect(alerts.scheduled.isEmpty)
        #expect(!model.notificationsAllowed)

        alerts.allowed = true
        await model.refresh(locationAllowed: true)
        #expect(alerts.scheduled == [cafe.id: cafe])
    }

    @Test func noWarningWhilePermissionPromptIsOpen() async {
        alerts.allowed = false
        let model = makeModel()
        await model.refresh(locationAllowed: true)
        var allowedDuringPrompt: Bool?
        alerts.onRequest = { allowedDuringPrompt = model.notificationsAllowed }
        await model.save(cafe, locationAllowed: true)
        #expect(allowedDuringPrompt == true)
        #expect(!model.notificationsAllowed)
    }

    @Test func refreshLeavesAnExistingAlertAlone() async {
        let model = makeModel()
        await model.save(cafe, locationAllowed: true)
        await model.refresh(locationAllowed: true)
        #expect(alerts.scheduleCount == 1)
    }

    @Test func eachPlaceHasItsOwnAlert() async {
        let model = makeModel()
        await model.save(cafe, locationAllowed: true)
        await model.save(office, locationAllowed: true)
        #expect(makeModel().destinations == [cafe, office])
        #expect(alerts.scheduled == [cafe.id: cafe, office.id: office])
        #expect(ProximityAlerts.makeRequest(for: cafe).identifier
            != ProximityAlerts.makeRequest(for: office).identifier)

        await model.setOn(false, for: cafe.id, locationAllowed: true)
        #expect(alerts.scheduled == [office.id: office])

        model.remove(cafe.id)
        #expect(model.destinations == [office])
        #expect(alerts.scheduled == [office.id: office])
    }

    @Test func editingOnePlaceKeepsItsPositionAndLeavesOthersAlone() async {
        let model = makeModel()
        await model.save(cafe, locationAllowed: true)
        await model.save(office, locationAllowed: true)
        var edited = cafe
        edited.radius = 500
        await model.save(edited, locationAllowed: true)
        #expect(model.destinations == [edited, office])
        #expect(alerts.scheduled == [cafe.id: edited, office.id: office])
        #expect(alerts.scheduleCount == 3)
    }

    @Test func movingAPlaceReschedulesOnlyItsAlert() async {
        let model = makeModel()
        await model.save(cafe, locationAllowed: true)
        await model.save(office, locationAllowed: true)
        var moved = cafe
        moved.coordinate = .init(latitude: 10.9, longitude: 106.8)
        model.move(cafe.id, to: moved.coordinate)
        await model.refresh(locationAllowed: true)
        #expect(makeModel().destinations == [moved, office])
        #expect(alerts.scheduled == [cafe.id: moved, office.id: office])
        #expect(alerts.scheduleCount == 3)
    }

    @Test func keepsThePlaceSavedByTheSingleDestinationVersion() async throws {
        defaults.set(try JSONEncoder().encode(cafe), forKey: "destination")
        let model = makeModel()
        #expect(model.destinations == [cafe])
        #expect(alerts.legacyCancelled)
        await model.refresh(locationAllowed: true)
        #expect(alerts.scheduled == [cafe.id: cafe])

        model.remove(cafe.id)
        #expect(makeModel().destinations.isEmpty)
    }

    @Test func activeAlertsStopAtTheSystemLimit() async throws {
        let model = makeModel()
        for index in 0..<TrackerModel.maxActiveAlerts {
            await model.save(Destination(name: "\(index)", coordinate: cafe.coordinate), locationAllowed: true)
        }
        #expect(model.errorMessage == nil)

        await model.save(office, locationAllowed: true)
        #expect(model.destination(id: office.id)?.isOn == false)
        #expect(model.errorMessage != nil)
        await model.setOn(true, for: office.id, locationAllowed: true)
        #expect(alerts.scheduled[office.id] == nil)

        await model.setOn(false, for: try #require(model.destinations.first).id, locationAllowed: true)
        await model.setOn(true, for: office.id, locationAllowed: true)
        #expect(alerts.scheduled[office.id] != nil)
        #expect(alerts.scheduled.count == TrackerModel.maxActiveAlerts)
    }

    @Test func removingWhileSchedulingLeavesNoAlertBehind() async {
        let model = makeModel()
        alerts.onSchedule = { model.remove(cafe.id) }
        await model.save(cafe, locationAllowed: true)
        #expect(alerts.scheduled.isEmpty)
    }
}
