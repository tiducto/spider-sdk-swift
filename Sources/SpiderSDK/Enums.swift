import Foundation

// The public, consumer-facing enums. The decoded ones map from the raw wire strings via `fromWire`. An
// unrecognized wire value maps to `.unknown`, so a producer adding a value never breaks decoding. The wire's
// "nothing known" values (`NO_INFORMATION`, `NO_DATA_AVAILABLE`) map to nil, like an absent value.

/// A transit or street mode. Unrecognized values map to `.unknown`.
public enum TransitMode: String, Sendable, CaseIterable {
    case airplane = "AIRPLANE"
    case bicycle = "BICYCLE"
    case bus = "BUS"
    case cableCar = "CABLE_CAR"
    case car = "CAR"
    case carpool = "CARPOOL"
    case coach = "COACH"
    case ferry = "FERRY"
    case flex = "FLEX"
    case flexible = "FLEXIBLE"
    case funicular = "FUNICULAR"
    case gondola = "GONDOLA"
    case legSwitch = "LEG_SWITCH"
    case monorail = "MONORAIL"
    case rail = "RAIL"
    case scooter = "SCOOTER"
    case snowAndIce = "SNOW_AND_ICE"
    case subway = "SUBWAY"
    case taxi = "TAXI"
    case tram = "TRAM"
    case transit = "TRANSIT"
    case trolleybus = "TROLLEYBUS"
    case walk = "WALK"
    case unknown = "UNKNOWN"

    static func fromWire(_ raw: String) -> TransitMode {
        TransitMode(rawValue: raw) ?? .unknown
    }
}

/// Whether a wheelchair user can board at a stop or ride a trip. Unrecognized values map to `.unknown`;
/// `NO_INFORMATION` maps to nil.
public enum WheelchairBoarding: String, Sendable, CaseIterable {
    case possible = "POSSIBLE"
    case notPossible = "NOT_POSSIBLE"
    case unknown = "UNKNOWN"

    static func fromWire(_ raw: String?) -> WheelchairBoarding? {
        guard let raw, raw != "NO_INFORMATION" else { return nil }
        return WheelchairBoarding(rawValue: raw) ?? .unknown
    }
}

/// Whether bikes are allowed on a trip. Unrecognized values map to `.unknown`; `NO_INFORMATION` maps to nil.
public enum BikesAllowed: String, Sendable, CaseIterable {
    case allowed = "ALLOWED"
    case notAllowed = "NOT_ALLOWED"
    case unknown = "UNKNOWN"

    static func fromWire(_ raw: String?) -> BikesAllowed? {
        guard let raw, raw != "NO_INFORMATION" else { return nil }
        return BikesAllowed(rawValue: raw) ?? .unknown
    }
}

/// Whether and how a rider boards (`pickupType`) or alights (`dropoffType`) at a stop, from GTFS `pickup_type` /
/// `drop_off_type`. Unrecognized values map to `.unknown`.
public enum PickupDropoffType: String, Sendable, CaseIterable {
    /// Regularly, as timetabled.
    case scheduled = "SCHEDULED"
    /// Not at all.
    case notPossible = "NONE"
    /// Only after phoning the agency.
    case callAgency = "CALL_AGENCY"
    /// Only by arranging it with the driver: a stop on request.
    case coordinateWithDriver = "COORDINATE_WITH_DRIVER"
    case unknown = "UNKNOWN"

    static func fromWire(_ raw: String) -> PickupDropoffType {
        PickupDropoffType(rawValue: raw) ?? .unknown
    }
}

/// GTFS-RT vehicle occupancy. Unrecognized values map to `.unknown`; `NO_DATA_AVAILABLE` maps to nil.
public enum OccupancyStatus: String, Sendable, CaseIterable {
    case empty = "EMPTY"
    case manySeatsAvailable = "MANY_SEATS_AVAILABLE"
    case fewSeatsAvailable = "FEW_SEATS_AVAILABLE"
    case standingRoomOnly = "STANDING_ROOM_ONLY"
    case crushedStandingRoomOnly = "CRUSHED_STANDING_ROOM_ONLY"
    case full = "FULL"
    case notAcceptingPassengers = "NOT_ACCEPTING_PASSENGERS"
    case notBoardable = "NOT_BOARDABLE"
    case unknown = "UNKNOWN"

    static func fromWire(_ raw: String?) -> OccupancyStatus? {
        guard let raw, raw != "NO_DATA_AVAILABLE" else { return nil }
        return OccupancyStatus(rawValue: raw) ?? .unknown
    }
}

/// How a `TripProgress` places the vehicle: from a measured position, or estimated on the run's forecast times.
/// Unrecognized values map to `.unknown`.
public enum TripProgressType: String, Sendable, CaseIterable {
    case measured = "measured"
    case estimated = "estimated"
    case unknown = "unknown"

    static func fromWire(_ raw: String) -> TripProgressType {
        TripProgressType(rawValue: raw) ?? .unknown
    }
}

/// The realtime state of a departure/leg. Unrecognized values map to `.unknown`.
public enum RealtimeState: String, Sendable, CaseIterable {
    case added = "ADDED"
    case canceled = "CANCELED"
    case modified = "MODIFIED"
    case scheduled = "SCHEDULED"
    case updated = "UPDATED"
    case unknown = "UNKNOWN"

    static func fromWire(_ raw: String) -> RealtimeState {
        RealtimeState(rawValue: raw) ?? .unknown
    }
}

/// Why the router declined the plan or found no transit route. Unrecognized values map to `.unknown`.
public enum RoutingErrorCode: String, Sendable, CaseIterable {
    /// A stop id resolves to no stop or station (`inputField` `.from`, `.to` or `.via`), or a coordinate has no
    /// street near enough to link to (`.from` or `.to`).
    case locationNotFound = "LOCATION_NOT_FOUND"
    /// A direct-only plan found no walk (`inputField` nil).
    case noDirectModeConnection = "NO_DIRECT_MODE_CONNECTION"
    /// No stop is in walking range of the origin (`.from`) or the destination (`.to`).
    case noStopsInRange = "NO_STOPS_IN_RANGE"
    /// The origin and the destination lie in parts of the transit network that no trip connects (`inputField` nil).
    case noTransitConnection = "NO_TRANSIT_CONNECTION"
    /// The transit search ran but found no transit itinerary leaving inside the search window (`.dateTime`).
    case noTransitConnectionInSearchWindow = "NO_TRANSIT_CONNECTION_IN_SEARCH_WINDOW"
    /// A coordinate lies outside the area the router covers (`.from` or `.to`).
    case outsideBounds = "OUTSIDE_BOUNDS"
    /// The date is outside what the feed covers (`.dateTime`).
    case outsideServicePeriod = "OUTSIDE_SERVICE_PERIOD"
    /// The origin and destination are the same stop, a station and one of its own platforms, identical
    /// coordinates or coordinates that snap to the same street point, or every transit itinerary the search
    /// found was dropped as worse than walking (`inputField` nil).
    case walkingBetterThanTransit = "WALKING_BETTER_THAN_TRANSIT"
    case unknown = "UNKNOWN"

    static func fromWire(_ raw: String?) -> RoutingErrorCode {
        guard let raw else { return .unknown }
        return RoutingErrorCode(rawValue: raw) ?? .unknown
    }
}

/// Which input a routing error refers to. Unrecognized values map to `.unknown`.
public enum InputField: String, Sendable, CaseIterable {
    case dateTime = "DATE_TIME"
    case from = "FROM"
    case to = "TO"
    case via = "VIA"
    case unknown = "UNKNOWN"

    static func fromWire(_ raw: String?) -> InputField? {
        guard let raw else { return nil }
        return InputField(rawValue: raw) ?? .unknown
    }
}

/// A delay level: the level a trip plan plans with (`PlanOptions.reliability`): it boards only trips whose level
/// departure the rider makes and arrives at the level arrival. It is also the level the typical delays and level
/// times are given at (`departures`, `trip`). Each is a percentile of the trip's recorded delay at a stop on the
/// service date's day type: how late it arrives, for an arrival, and how early it departs, for a departure. Nil
/// wherever it is taken means the timetable. Sent, never decoded.
public enum Reliability: String, Sendable, CaseIterable {
    /// p50 of recorded delay.
    case standard = "STANDARD"
    /// p70 of recorded delay.
    case safe = "SAFE"
    /// p90 of recorded delay.
    case verySafe = "VERY_SAFE"
}
