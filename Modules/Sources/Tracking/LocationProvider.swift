import CoreLocation
import Observation

/// Location permission, plus the live position used for the on-screen distance.
@Observable
public final class LocationProvider: NSObject, CLLocationManagerDelegate {
    public private(set) var status: CLAuthorizationStatus
    public private(set) var isPrecise: Bool
    public private(set) var location: CLLocation?

    @ObservationIgnored private let manager = CLLocationManager()

    public override init() {
        status = manager.authorizationStatus
        isPrecise = manager.accuracyAuthorization == .fullAccuracy
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter = 10
    }

    public var isAllowed: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }

    public func requestPermission() {
        if status == .notDetermined { manager.requestWhenInUseAuthorization() }
    }

    public func start() {
        if isAllowed { manager.startUpdatingLocation() }
    }

    public func stop() {
        manager.stopUpdatingLocation()
    }

    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        status = manager.authorizationStatus
        isPrecise = manager.accuracyAuthorization == .fullAccuracy
        if isAllowed { start() } else { location = nil }
    }

    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        location = locations.last
    }

    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Usually a temporary loss of signal; updates resume by themselves.
    }
}
