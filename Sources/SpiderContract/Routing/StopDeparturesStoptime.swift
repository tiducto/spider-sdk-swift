public struct StopDeparturesStoptime: Codable, Sendable {
    /// Unix seconds at the start of the trip's service day; it plus a seconds field gives that time as Unix seconds.
    public let serviceDay: Int
    /// The GTFS service date of the departure's trip, `YYYY-MM-DD`, as `Leg.serviceDate`. For a departure past 24:00 of its service day, it is the day before the departure's calendar date.
    public let serviceDate: String
    /// Seconds after `serviceDay`.
    public let scheduledDeparture: Int
    /// Seconds after `serviceDay`, realtime merged in; the schedule when there is none.
    public let realtimeDeparture: Int
    /// True when `realtimeDeparture` comes from realtime.
    public let realtime: Bool
    public let realtimeState: RealtimeState
    /// How a rider boards here. Never `NONE`: departures nobody can board are left out.
    public let pickupType: PickupDropoffType
    /// How a rider alights here.
    public let dropoffType: PickupDropoffType
    /// The stop the departure leaves from, which tells a station's stops apart.
    public let stop: StopDeparturesStop
    public let trip: StopDeparturesTrip
    /// Seconds of arrival delay at the requested `reliability`: that level's percentile of how late the trip has arrived at this stop on the service date's day type, from the environment's realtime history. Never below 0. At each level, no trip arrives at a stop, delay applied, before an earlier trip of the same pattern does. Null when `reliability` is omitted, when the trip has live realtime, a canceled trip included, or when there is no history.
    public let typicalArrivalDelay: Int?
    /// Seconds of departure delay at the requested `reliability`: that level's percentile of how early the trip has departed this stop on the service date's day type, from the environment's realtime history, as an offset from the scheduled departure. Never above 0. Null when `reliability` is omitted, when the trip has live realtime, a canceled trip included, or when there is no history.
    public let typicalDepartureDelay: Int?
    /// Seconds after `serviceDay`: the trip's predicted arrival at this stop at the requested `reliability`. Without live realtime, the scheduled arrival plus the level's percentile of how late the trip has arrived at this stop on the service date's day type, from the environment's realtime history; never earlier than the scheduled arrival. With live realtime, the realtime arrival plus the level's spread of the environment's realtime history (its travel and dwell times per stretch and stop) grown along the trip since the last stop the vehicle passed; never earlier than the realtime arrival. A stop without history adds no delay. Null when `reliability` is omitted, on a canceled trip, and for a live trip at a stop the vehicle has passed or without a level prediction.
    public let levelArrival: Int?
    /// Seconds after `serviceDay`: the trip's predicted departure from this stop at the requested `reliability`. Without live realtime, the scheduled departure moved earlier by the level's percentile of how early the trip has departed this stop on the service date's day type, from the environment's realtime history; never later than the scheduled departure. With live realtime, the realtime departure moved earlier by the level's early spread of the environment's realtime history (its travel and dwell times per stretch and stop) grown along the trip since the last stop the vehicle passed; never later than the realtime departure. A stop without history moves it by nothing. Null when `reliability` is omitted, on a canceled trip, and for a live trip at a stop the vehicle has passed or without a level prediction.
    public let levelDeparture: Int?
    /// Null when the feed has none.
    public let headsign: String?
    /// The position in the trip of this departure, as the trip's `stopPosition`.
    public let stopPosition: Int?
    /// The vehicle running the departure's trip run, as the realtime trip update names it. A Spider extension: OTP 2.10 has no vehicle on a departure. Null until a vehicle is matched to the run. Its `wheelchairAccessible` is the vehicle's realtime access, separate from `trip.wheelchairAccessible`, which stays the timetable's.
    public let vehicle: TripVehicle?

    public init(
        serviceDay: Int,
        serviceDate: String,
        scheduledDeparture: Int,
        realtimeDeparture: Int,
        realtime: Bool,
        realtimeState: RealtimeState,
        pickupType: PickupDropoffType,
        dropoffType: PickupDropoffType,
        stop: StopDeparturesStop,
        trip: StopDeparturesTrip,
        typicalArrivalDelay: Int? = nil,
        typicalDepartureDelay: Int? = nil,
        levelArrival: Int? = nil,
        levelDeparture: Int? = nil,
        headsign: String? = nil,
        stopPosition: Int? = nil,
        vehicle: TripVehicle? = nil
    ) {
        self.serviceDay = serviceDay
        self.serviceDate = serviceDate
        self.scheduledDeparture = scheduledDeparture
        self.realtimeDeparture = realtimeDeparture
        self.realtime = realtime
        self.realtimeState = realtimeState
        self.pickupType = pickupType
        self.dropoffType = dropoffType
        self.stop = stop
        self.trip = trip
        self.typicalArrivalDelay = typicalArrivalDelay
        self.typicalDepartureDelay = typicalDepartureDelay
        self.levelArrival = levelArrival
        self.levelDeparture = levelDeparture
        self.headsign = headsign
        self.stopPosition = stopPosition
        self.vehicle = vehicle
    }
}
