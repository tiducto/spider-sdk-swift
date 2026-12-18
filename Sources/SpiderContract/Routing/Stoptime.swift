public struct Stoptime: Codable, Sendable {
    /// Unix seconds at the start of the trip's service day; it plus a seconds field gives that time as Unix seconds.
    public let serviceDay: Int
    /// Seconds after `serviceDay`.
    public let scheduledArrival: Int
    /// Seconds after `serviceDay`.
    public let scheduledDeparture: Int
    /// Seconds after `serviceDay`, realtime merged in; the schedule when there is none.
    public let realtimeArrival: Int
    /// Seconds after `serviceDay`, realtime merged in; the schedule when there is none.
    public let realtimeDeparture: Int
    /// True when `realtimeArrival` and `realtimeDeparture` come from realtime.
    public let realtime: Bool
    public let realtimeState: RealtimeState
    public let stop: TripStop
    /// Seconds of arrival delay at the requested `reliability`: that level's percentile of how late the trip has arrived at this stop on the service date's day type, from the environment's realtime history. Never below 0. At each level, no trip arrives at a stop, delay applied, before an earlier trip of the same pattern does. Null when `reliability` is omitted, when the trip has live realtime, a canceled trip included, or when there is no history.
    public let typicalArrivalDelay: Int?
    /// Seconds of departure delay at the requested `reliability`: that level's percentile of how early the trip has departed this stop on the service date's day type, from the environment's realtime history, as an offset from the scheduled departure. Never above 0. Null when `reliability` is omitted, when the trip has live realtime, a canceled trip included, or when there is no history.
    public let typicalDepartureDelay: Int?
    /// Seconds after `serviceDay`: the trip's predicted arrival at this stop at the requested `reliability`. Without live realtime, the scheduled arrival plus the level's percentile of how late the trip has arrived at this stop on the service date's day type, from the environment's realtime history; never earlier than the scheduled arrival. With live realtime, the realtime arrival plus the level's spread of the environment's realtime history (its travel and dwell times per stretch and stop) grown along the trip since the last stop the vehicle passed; never earlier than the realtime arrival. A stop without history adds no delay. Null when `reliability` is omitted, on a canceled trip, and for a live trip at a stop the vehicle has passed or without a level prediction.
    public let levelArrival: Int?
    /// Seconds after `serviceDay`: the trip's predicted departure from this stop at the requested `reliability`. Without live realtime, the scheduled departure moved earlier by the level's percentile of how early the trip has departed this stop on the service date's day type, from the environment's realtime history; never later than the scheduled departure. With live realtime, the realtime departure moved earlier by the level's early spread of the environment's realtime history (its travel and dwell times per stretch and stop) grown along the trip since the last stop the vehicle passed; never later than the realtime departure. A stop without history moves it by nothing. Null when `reliability` is omitted, on a canceled trip, and for a live trip at a stop the vehicle has passed or without a level prediction.
    public let levelDeparture: Int?
    /// How a rider boards here. Null when the stop is canceled: the trip is canceled or realtime skips the stop.
    public let pickupType: PickupDropoffType?
    /// How a rider alights here. Null when the stop is canceled: the trip is canceled or realtime skips the stop.
    public let dropoffType: PickupDropoffType?
    /// The stop time's position in the trip: increasing along it, not necessarily from 0 or consecutive. Realtime that adds or removes stops can change it.
    public let stopPosition: Int?
    /// Index into the decoded `tripGeometry` points of where this stop sits on the trip's line. Null when `tripGeometry` is null or the stop has no point on it.
    public let geometryIndex: Int?

    public init(
        serviceDay: Int,
        scheduledArrival: Int,
        scheduledDeparture: Int,
        realtimeArrival: Int,
        realtimeDeparture: Int,
        realtime: Bool,
        realtimeState: RealtimeState,
        stop: TripStop,
        typicalArrivalDelay: Int? = nil,
        typicalDepartureDelay: Int? = nil,
        levelArrival: Int? = nil,
        levelDeparture: Int? = nil,
        pickupType: PickupDropoffType? = nil,
        dropoffType: PickupDropoffType? = nil,
        stopPosition: Int? = nil,
        geometryIndex: Int? = nil
    ) {
        self.serviceDay = serviceDay
        self.scheduledArrival = scheduledArrival
        self.scheduledDeparture = scheduledDeparture
        self.realtimeArrival = realtimeArrival
        self.realtimeDeparture = realtimeDeparture
        self.realtime = realtime
        self.realtimeState = realtimeState
        self.stop = stop
        self.typicalArrivalDelay = typicalArrivalDelay
        self.typicalDepartureDelay = typicalDepartureDelay
        self.levelArrival = levelArrival
        self.levelDeparture = levelDeparture
        self.pickupType = pickupType
        self.dropoffType = dropoffType
        self.stopPosition = stopPosition
        self.geometryIndex = geometryIndex
    }
}
