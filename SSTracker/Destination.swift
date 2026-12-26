import CoreLocation

/// A place the user wants to be alerted about.
struct Destination: Codable, Equatable, Identifiable {
    /// iOS can't reliably detect regions much smaller than 100 m.
    static let radiusRange: ClosedRange<Double> = 100...2_000

    var id = UUID()
    var name: String
    var latitude: Double
    var longitude: Double
    var radius: Double = 200
    var isOn = true
    /// The user's own notification text. Optional so places saved before this existed still load.
    var message: String?

    init(name: String, coordinate: CLLocationCoordinate2D) {
        self.name = name
        latitude = coordinate.latitude
        longitude = coordinate.longitude
    }

    var coordinate: CLLocationCoordinate2D {
        get { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
        set {
            latitude = newValue.latitude
            longitude = newValue.longitude
        }
    }

    func distance(from location: CLLocation) -> CLLocationDistance {
        location.distance(from: CLLocation(latitude: latitude, longitude: longitude))
    }
}

extension CLLocationDistance {
    /// Distance in the user's own units, e.g. "200 m" or "0.5 mi".
    var formattedDistance: String {
        Measurement(value: self, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }
}
