/// A trip the same vehicle runs right after or right before the answered one, on which a rider stays on board. `trip` answers its stops and times when called with its `trip.gtfsId` and `serviceDate`.
public struct TripContinuation: Codable, Sendable {
    public let trip: Trip
    /// Its GTFS service date, `YYYY-MM-DD`: the value to call `trip` with. A vehicle's day can run past midnight, so it can differ from the answered trip's `serviceDate`.
    public let serviceDate: String
    public let route: TripRoute
    /// Null when the feed has none.
    public let tripHeadsign: String?
    /// The path the vehicle drives between the two trips. On `continuesAs`, from where the answered trip's `tripGeometry` ends, at its last stop, to where the next trip's starts, at its first stop; on `continuesFrom`, from where the previous trip's ends to where the answered trip's starts: the same path seen from the other trip. Neither `tripGeometry` includes it, so no `geometryIndex` moves: a rider who gets off at the last stop, or on at the first, never rides it. A plan's leg with `interlineWithPreviousLeg` starts with it. Null when the two lines meet at one place, and when the path is not known.
    public let handOffGeometry: Geometry?

    public init(
        trip: Trip,
        serviceDate: String,
        route: TripRoute,
        tripHeadsign: String? = nil,
        handOffGeometry: Geometry? = nil
    ) {
        self.trip = trip
        self.serviceDate = serviceDate
        self.route = route
        self.tripHeadsign = tripHeadsign
        self.handOffGeometry = handOffGeometry
    }
}
