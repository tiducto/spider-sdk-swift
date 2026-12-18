public struct LegTime: Codable, Sendable {
    public let scheduledTime: String
    /// Null without realtime.
    public let estimated: RealTimeEstimate?
    /// The time at the requested `reliability`, predicted as `Stoptime.levelDeparture` and `levelArrival` are. On `start`, the departure at the level: the time to be at the stop by. On `end`, the arrival at the level. Null when `reliability` is omitted, on a walk leg, and for a live trip without a level prediction at that stop.
    public let level: LevelEstimate?

    public init(
        scheduledTime: String,
        estimated: RealTimeEstimate? = nil,
        level: LevelEstimate? = nil
    ) {
        self.scheduledTime = scheduledTime
        self.estimated = estimated
        self.level = level
    }
}
