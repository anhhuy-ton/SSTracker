import CoreLocation

/// A place the user wants to be alerted about.
public struct Destination: Codable, Equatable, Identifiable {
    /// iOS can't reliably detect regions much smaller than 100 m.
    public static let radiusRange: ClosedRange<Double> = 100...2_000

    public var id = UUID()
    public var name: String
    public var latitude: Double
    public var longitude: Double
    public var radius: Double = 200
    public var isOn = true
    /// The user's own notification text. Optional so places saved before this existed still load.
    public var message: String?

    public init(name: String, coordinate: CLLocationCoordinate2D) {
        self.name = name
        latitude = coordinate.latitude
        longitude = coordinate.longitude
    }

    public var coordinate: CLLocationCoordinate2D {
        get { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
        set {
            latitude = newValue.latitude
            longitude = newValue.longitude
        }
    }

    public func distance(from location: CLLocation) -> CLLocationDistance {
        location.distance(from: CLLocation(latitude: latitude, longitude: longitude))
    }
}

extension CLLocationDistance {
    /// Distance in the user's own units, e.g. "200 m" or "0.5 mi".
    public var formattedDistance: String {
        Measurement(value: self, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }
}
