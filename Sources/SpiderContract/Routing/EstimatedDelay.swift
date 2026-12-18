public struct EstimatedDelay: Codable, Sendable {
    public let reliability: Reliability
    /// Seconds: the level's percentile of how late the trip has arrived at this stop on the service date's day type, from the environment's realtime history; never below 0.
    public let arrivalDelay: Int
    /// Seconds: the level's percentile of how early the trip has departed this stop on the service date's day type, from the environment's realtime history, as an offset from the scheduled departure; never above 0. Null when the history has no early side at this stop.
    public let departureDelay: Int?

    public init(
        reliability: Reliability,
        arrivalDelay: Int,
        departureDelay: Int? = nil
    ) {
        self.reliability = reliability
        self.arrivalDelay = arrivalDelay
        self.departureDelay = departureDelay
    }
}
