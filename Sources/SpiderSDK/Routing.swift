import Foundation
import SpiderContract

// MARK: - Public routing models

/// One leg of an itinerary (a single vehicle ride or walk).
public struct Leg: Sendable, Equatable {
    public let mode: TransitMode
    public let startScheduled: String
    public let endScheduled: String
    // Realtime-estimated start/end times (ISO-8601) and the schedule deviation in seconds (positive = late,
    // negative = early), present when the trip is tracked. `isRealtime` is true when this leg carries live
    // data; `serviceDate` is the GTFS service date (`YYYY-MM-DD`) the trip runs on — pass it to
    // `SpiderRouting.trip`, `SpiderRealtime.delays` and `SpiderRealtime.vehicles`, don't derive one from a clock
    // time (GTFS times can exceed 24:00).
    public let startEstimated: String?
    public let endEstimated: String?
    public let startDelaySeconds: Int?
    public let endDelaySeconds: Int?
    /// The start and end times (ISO-8601) at the requested `PlanOptions.reliability`, and their difference from the
    /// schedule in seconds. `startLevel` is the departure at that level, the time to be at the stop by; `endLevel` is
    /// the arrival at that level. Nil when no reliability was requested, on a walk leg, and for a live trip without a
    /// level prediction at that stop.
    public let startLevel: String?
    public let endLevel: String?
    public let startLevelDelaySeconds: Int?
    public let endLevelDelaySeconds: Int?
    public let isRealtime: Bool
    /// The realtime state of the leg's trip; `.scheduled` on a walk leg.
    public let realtimeState: RealtimeState
    /// Nil on a walk leg.
    public let serviceDate: String?
    /// The delay in seconds planned onto this leg's arrival at the requested `PlanOptions.reliability` (never below
    /// 0), and the history's early departure from the boarding stop at that level (never above 0). History only: nil
    /// when no reliability was requested, the trip has live realtime or no delay history, and on a walk leg.
    public let typicalArrivalDelaySeconds: Int?
    public let typicalDepartureDelaySeconds: Int?
    /// The history's arrival delay at the boarding stop at the requested `PlanOptions.reliability` (never below 0): the
    /// same history as `typicalArrivalDelaySeconds`, taken at the boarding stop instead of the alighting stop, and
    /// equal to `TripStop.typicalArrivalDelaySeconds` for that stop at that level. It moves none of the leg's times.
    /// History only: nil when no reliability was requested, the trip has live realtime or no delay history, and on a
    /// walk leg.
    public let typicalStartArrivalDelaySeconds: Int?
    public let fromName: String
    public let toName: String
    /// Nil when the place is not a stop, as for an origin or destination coordinate.
    public let fromGtfsId: String?
    public let toGtfsId: String?
    /// The platform (GTFS `platform_code`) the leg boards at / alights at, when the feed has one.
    public let fromPlatformCode: String?
    public let toPlatformCode: String?
    /// The fare zone (GTFS `zone_id`) of the boarding / alighting stop, when the feed has one.
    public let fromZoneId: String?
    public let toZoneId: String?
    /// The station the boarding / alighting stop belongs to (GTFS `parent_station`). Nil when that stop has none,
    /// and where the leg end is no stop, as for an origin or destination coordinate.
    public let fromParentStation: ParentStation?
    public let toParentStation: ParentStation?
    /// Nil on a walk leg.
    public let routeGtfsId: String?
    public let routeShortName: String?
    public let routeLongName: String?
    /// The route's colour: raw GTFS hex without `#` (e.g. `"FF0000"`), passed through as the feed gives it.
    /// Nil when the feed has none.
    public let routeColor: String?
    /// The colour of text drawn on `routeColor`: raw GTFS hex without `#` (e.g. `"FFFFFF"`). Nil when the feed
    /// has none.
    public let routeTextColor: String?
    public let headsign: String?
    /// On a leg with `interlineWithPreviousLeg`, it includes the path the vehicle drives from where the previous leg's
    /// `geometry` ended to this leg's first stop.
    public let distanceMeters: Double
    public let durationSeconds: Int
    /// Nil on a walk leg.
    public let tripGtfsId: String?
    /// True when the rider stays on the same vehicle from the previous leg, which carries on as another trip (often
    /// under another line number). Not counted in `Itinerary.numberOfTransfers`.
    public let interlineWithPreviousLeg: Bool
    public let bikesAllowed: BikesAllowed?
    @available(*, deprecated, message: "Always nil.")
    public let accessibilityScore: Double?
    public let fromWheelchair: WheelchairBoarding?
    public let toWheelchair: WheelchairBoarding?
    /// The leg's path. On a leg with `interlineWithPreviousLeg`, it starts where the previous leg's `geometry` ended:
    /// the path the vehicle drives from the previous trip's last stop to this trip's first
    /// (`TripDetails.continuesAs`'s `handOffGeometry`) comes first, and `distanceMeters` includes it.
    public let geometry: [LatLon]
    /// The boarding and alighting stops' positions in the leg's trip: the `TripStop` of `SpiderRouting.trip` for
    /// `tripGtfsId` and `serviceDate` with the same `TripStop.stopPosition` is that stop. Nil on a walk leg.
    public let fromStopPosition: Int?
    public let toStopPosition: Int?
    /// How the rider boards at the leg's boarding stop and alights at its alighting stop: `.coordinateWithDriver`
    /// is a stop on request. `.scheduled` on a walk leg, and at the end of a leg where the rider stays on board
    /// (`interlineWithPreviousLeg`).
    public let pickupType: PickupDropoffType
    public let dropoffType: PickupDropoffType
    /// The vehicle running the leg's trip run. Nil on a walk leg and until a vehicle is matched to the run.
    public let vehicle: TripVehicle?
}

/// A full origin-to-destination itinerary.
public struct Itinerary: Sendable, Equatable {
    public let start: String
    public let end: String
    public let durationSeconds: Int
    public let waitingTimeSeconds: Int
    public let numberOfTransfers: Int
    @available(*, deprecated, message: "Always nil.")
    public let accessibilityScore: Double?
    public let legs: [Leg]
}

/// One itinerary of a `Route` page.
public struct RouteEdge: Sendable, Equatable {
    @available(*, deprecated, message: "Always \"NoCursor\"; page with Route.pageInfo.")
    public let cursor: String
    public let itinerary: Itinerary
}

/// Relay-style paging info for a `Route`.
public struct RoutePageInfo: Sendable, Equatable {
    public let startCursor: String?
    public let endCursor: String?
    public let hasNextPage: Bool
    public let hasPreviousPage: Bool
    public let searchWindowUsed: String?
}

/// A non-fatal routing problem (e.g. no transit connection in the window).
public struct RoutingError: Sendable, Equatable {
    public let code: RoutingErrorCode
    public let description: String
    public let inputField: InputField?
}

/// The result of a trip-plan search: a page of itineraries plus paging info and any routing errors.
public struct Route: Sendable, Equatable {
    public let edges: [RouteEdge]
    public let pageInfo: RoutePageInfo
    /// Why the plan was declined or kept no transit itinerary in the window; empty otherwise.
    public let routingErrors: [RoutingError]
    public let searchDateTime: String
    // Carries the originating request so `planNext`/`planPrevious` can page without re-deriving it. Internal.
    let request: PlanRequest
}

/// A single departure from a stop.
public struct Departure: Sendable, Equatable {
    public let scheduledTimeEpochMs: Int64
    /// The realtime departure; the scheduled one when the trip has no realtime.
    public let realtimeTimeEpochMs: Int64
    public let isRealtime: Bool
    public let realtimeState: RealtimeState
    /// The history's arrival delay (never below 0) and departure delay (never above 0) in seconds at this stop for
    /// this trip at the requested reliability. Nil when no reliability is passed, the trip has live realtime, or there
    /// is no history.
    public let typicalArrivalDelaySeconds: Int?
    public let typicalDepartureDelaySeconds: Int?
    /// The predicted arrival and departure at the requested reliability: late arrival, early departure. A live trip's
    /// are predicted from what its vehicle has passed. Nil when no reliability is passed, on a canceled trip, and for
    /// a live trip at a passed stop or without a level prediction.
    public let levelArrivalEpochMs: Int64?
    public let levelDepartureEpochMs: Int64?
    public let headsign: String?
    public let tripGtfsId: String
    /// The GTFS service date (`YYYY-MM-DD`) this departure's trip runs on — the previous day for a night
    /// departure past midnight. Pass it with `tripGtfsId` to `SpiderRouting.trip`, `SpiderRealtime.delays` and
    /// `SpiderRealtime.vehicles`.
    public let serviceDate: String
    public let routeGtfsId: String
    public let routeShortName: String?
    public let routeLongName: String?
    /// The route's colour: raw GTFS hex without `#` (e.g. `"FF0000"`), passed through as the feed gives it.
    /// Nil when the feed has none.
    public let routeColor: String?
    /// The colour of text drawn on `routeColor`: raw GTFS hex without `#` (e.g. `"FFFFFF"`). Nil when the feed
    /// has none.
    public let routeTextColor: String?
    public let mode: TransitMode
    /// The stop this departure leaves from (for a station, the platform) and its platform code (GTFS
    /// `platform_code`), when the feed has one.
    public let stopGtfsId: String
    public let platformCode: String?
    /// Whether a wheelchair user can ride this departure's trip. Nil = no information.
    public let wheelchairAccessible: WheelchairBoarding?
    /// The departure's position in its trip, as the trip's `TripStop.stopPosition`.
    public let stopPosition: Int?
    /// How a rider boards and alights here: `.coordinateWithDriver` is a stop on request. `pickupType` is never
    /// `.notPossible`: a departure nobody can board is left out.
    public let pickupType: PickupDropoffType
    public let dropoffType: PickupDropoffType
    /// The vehicle running the departure's trip run. Nil until a vehicle is matched to the run.
    public let vehicle: TripVehicle?
}

/// One stop on a trip's timetable.
public struct TripStop: Sendable, Equatable {
    public let gtfsId: String
    public let name: String
    public let lat: Double
    public let lon: Double
    public let scheduledArrivalEpochMs: Int64
    public let scheduledDepartureEpochMs: Int64
    /// The realtime times; the scheduled ones when the trip has no realtime.
    public let realtimeArrivalEpochMs: Int64
    public let realtimeDepartureEpochMs: Int64
    public let isRealtime: Bool
    /// The history's arrival delay (never below 0) and departure delay (never above 0) in seconds at this stop for
    /// this trip at the requested reliability. Nil when no reliability is passed, the trip has live realtime, or there
    /// is no history.
    public let typicalArrivalDelaySeconds: Int?
    public let typicalDepartureDelaySeconds: Int?
    /// The predicted arrival and departure at the requested reliability: late arrival, early departure. A live trip's
    /// are predicted from what its vehicle has passed. Nil when no reliability is passed, on a canceled trip, and for
    /// a live trip at a passed stop or without a level prediction.
    public let levelArrivalEpochMs: Int64?
    public let levelDepartureEpochMs: Int64?
    public let wheelchairBoarding: WheelchairBoarding?
    /// The platform (GTFS `platform_code`) and fare zone (GTFS `zone_id`) of the stop, when the feed has them.
    public let platformCode: String?
    public let zoneId: String?
    /// The station the stop belongs to (GTFS `parent_station`); nil when it has none.
    public let parentStation: ParentStation?
    /// The stop's position in the trip: increasing along it, not necessarily from 0 or consecutive. A
    /// `Leg.fromStopPosition`, `Leg.toStopPosition` or `Departure.stopPosition` equal to it names this stop, also on
    /// a trip that visits one stop twice. Realtime that adds or removes stops can change it.
    public let stopPosition: Int?
    /// The index into `TripDetails.geometry` of where the stop sits on the trip's line. Nil when the trip has no
    /// geometry or the stop has no point on it.
    public let geometryIndex: Int?
    /// How a rider boards and alights here: `.coordinateWithDriver` is a stop on request. Nil when the stop is
    /// canceled: the trip is canceled or realtime skips the stop.
    public let pickupType: PickupDropoffType?
    public let dropoffType: PickupDropoffType?
}

/// The station a stop belongs to (GTFS `parent_station`). Its `gtfsId` is a station id that `Location.stop` in a
/// plan and `SpiderRouting.departures` accept, for the departures of all the station's stops.
public struct ParentStation: Sendable, Equatable {
    public let gtfsId: String
    public let name: String

    public init(gtfsId: String, name: String) {
        self.gtfsId = gtfsId
        self.name = name
    }
}

/// The departures `SpiderRouting.stopDepartures` returns, with the stop or station they leave from.
public struct StopDepartures: Sendable, Equatable {
    /// The id asked for: a stop's, or a station's for the departures of all its stops.
    public let gtfsId: String
    public let name: String
    /// Whether a rider in a wheelchair can board at the stop. Nil for a station's departures and when there is no
    /// information.
    public let wheelchairBoarding: WheelchairBoarding?
    /// The station the stop belongs to; its `gtfsId` asks for the whole station's departures. Nil for a station's
    /// departures and for a stop without one.
    public let parentStation: ParentStation?
    /// The departures, as `SpiderRouting.departures` returns them.
    public let departures: [Departure]
}

/// The per-level delay history at one stop of one trip run. History only: live realtime never changes it, so it is
/// present for a live trip whose `typicalArrivalDelaySeconds` and `typicalDepartureDelaySeconds` are nil. For a trip
/// without live realtime each level equals `trip`'s typical delays at that level wherever those are not nil.
public struct EstimatedDelays: Sendable, Equatable {
    public let standard: LevelDelays
    public let safe: LevelDelays
    public let verySafe: LevelDelays
}

/// The delay history at one reliability level, in seconds.
public struct LevelDelays: Sendable, Equatable {
    /// How late the trip arrives at the level; never below 0, 0 with no shift.
    public let arrivalDelaySeconds: Int
    /// How early the trip departs at the level; never above 0. Nil when the history has no early side at this stop.
    public let departureDelaySeconds: Int?
}

/// A single trip's route, stops, and geometry.
public struct TripDetails: Sendable, Equatable {
    public let gtfsId: String
    public let routeGtfsId: String
    public let routeShortName: String?
    public let routeLongName: String?
    /// The route's colour: raw GTFS hex without `#` (e.g. `"FF0000"`), passed through as the feed gives it.
    /// Nil when the feed has none.
    public let routeColor: String?
    /// The colour of text drawn on `routeColor`: raw GTFS hex without `#` (e.g. `"FFFFFF"`). Nil when the feed
    /// has none.
    public let routeTextColor: String?
    public let mode: TransitMode
    public let headsign: String?
    public let directionId: String?
    public let bikesAllowed: BikesAllowed?
    /// Whether a wheelchair user can ride this trip. Nil = no information.
    public let wheelchairAccessible: WheelchairBoarding?
    /// The GTFS service date (`YYYY-MM-DD`) requested — the value to pass to `SpiderRealtime.delays`.
    public let serviceDate: String
    public let stops: [TripStop]
    /// The trip's path, from its first stop to its last; empty when the feed has no shapes. It never includes the
    /// path the vehicle drives to or from another trip (`continuesAs` and `continuesFrom` `handOffGeometry`).
    public let geometry: [LatLon]
    /// The vehicle running the trip run answered (`serviceDate`, and `startTime` for a frequency-based trip). Nil
    /// until a vehicle is matched to the run.
    public let vehicle: TripVehicle?
    /// The trip the same vehicle runs next, on which a rider stays on board: a plan that rides this trip to its last
    /// stop and on carries on with it in a leg with `Leg.interlineWithPreviousLeg`. It is the next trip of this trip's
    /// block on the same service day that starts at this trip's last stop or at one close by, no earlier than this
    /// trip arrives there, or the trip the feed names as a stay-seated transfer. Realtime is merged in. Nil for the
    /// last trip of a block, when the next trip starts elsewhere or too early, for a frequency-based trip, when this
    /// trip or the next is canceled, and on a date this trip does not run.
    public let continuesAs: TripContinuation?
    /// The trip the same vehicle runs right before this one, on which a rider stays on board into this trip: the trip
    /// whose `continuesAs` is this one. Realtime is merged in. Nil for the first trip of a block, when this trip
    /// starts elsewhere than where the previous one ends or before it arrives there, for a frequency-based trip, when
    /// this trip or the previous one is canceled, and on a date this trip does not run.
    public let continuesFrom: TripContinuation?
}

/// A trip the same vehicle runs right after or right before a `TripDetails` trip, on which a rider stays on board:
/// `TripDetails.continuesAs` and `TripDetails.continuesFrom`. `SpiderRouting.trip` answers its stops and times when
/// called with its `gtfsId` and `serviceDate`.
public struct TripContinuation: Sendable, Equatable {
    public let gtfsId: String
    /// Its GTFS service date (`YYYY-MM-DD`): the value to pass to `SpiderRouting.trip`. A vehicle's day can run past
    /// midnight, so it can differ from the answered trip's `TripDetails.serviceDate`.
    public let serviceDate: String
    public let routeGtfsId: String
    public let routeShortName: String?
    public let routeLongName: String?
    /// The route's colour: raw GTFS hex without `#` (e.g. `"FF0000"`), passed through as the feed gives it.
    /// Nil when the feed has none.
    public let routeColor: String?
    /// The colour of text drawn on `routeColor`: raw GTFS hex without `#` (e.g. `"FFFFFF"`). Nil when the feed
    /// has none.
    public let routeTextColor: String?
    public let mode: TransitMode
    /// Nil when the feed has none.
    public let headsign: String?
    /// The path the vehicle drives between the two trips. On `continuesAs`, from where the answered trip's `geometry`
    /// ends, at its last stop, to where the next trip's starts, at its first stop; on `continuesFrom`, from where the
    /// previous trip's ends to where the answered trip's starts: the same path seen from the other trip. Neither
    /// trip's `geometry` includes it, so no `TripStop.geometryIndex` moves: a rider who gets off at the last stop, or
    /// on at the first, never rides it. A plan's leg with `Leg.interlineWithPreviousLeg` starts with it. Empty when the
    /// two lines meet at one place, and when the path is not known.
    public let handOffGeometry: [LatLon]
}

/// Options for a trip-plan search. `departAt`/`arriveBy` are mutually exclusive (arriveBy wins if both set;
/// neither = depart now). `allowedTransitModes` restricts routing to those modes, and `excludedTransitModes` keeps it
/// off those modes while every other mode, including one the API adds later, stays usable. Empty means no filter, and
/// `.walk` and `.unknown` are ignored in either; use one of them, since both non-empty fails as `.badRequest` (field
/// `modes.transit`) without a request. `planNext`/`planPrevious` resend both. `searchWindowMinutes` defaults to 60 and may go
/// up to the environment's search-window limit. `maxTransfers` nil = the environment's limit. `reliability` nil =
/// plan on the timetable alone. The journey must visit or pass through the `via`
/// locations in the order given; `visit` and `passThrough` entries may be mixed.
/// `wheelchairAccessible` rides only trips the feed marks wheelchair accessible, boards and alights only at stops it
/// marks accessible (no information counts as not accessible), and walks strongly avoiding steps and ways mapped as
/// not wheelchair accessible; the feed's accessibility data limits what this guarantees.
/// `preferences` tunes walking, transfers and boarding and leaves out routes or agencies; nil keeps the environment's
/// defaults. `transitOnly` leaves out every itinerary without a transit leg, such as walking the whole way, alongside
/// either mode list. `planNext`/`planPrevious` resend both, and a stream continuation sends them again from its options.
public struct PlanOptions: Sendable {
    public let origin: Location
    public let destination: Location
    public var departAt: Date?
    public var arriveBy: Date?
    public var via: [ViaLocation]
    public var allowedTransitModes: [TransitMode]
    public var maxTransfers: Int?
    public var searchWindowMinutes: Int?
    public var wheelchairAccessible: Bool
    public var reliability: Reliability?
    public var excludedTransitModes: [TransitMode]
    public var preferences: RoutePreferences?
    public var transitOnly: Bool

    public init(
        origin: Location,
        destination: Location,
        departAt: Date? = nil,
        arriveBy: Date? = nil,
        via: [ViaLocation] = [],
        allowedTransitModes: [TransitMode] = [],
        maxTransfers: Int? = nil,
        searchWindowMinutes: Int? = nil,
        wheelchairAccessible: Bool = false,
        reliability: Reliability? = nil,
        excludedTransitModes: [TransitMode] = [],
        preferences: RoutePreferences? = nil,
        transitOnly: Bool = false
    ) {
        self.origin = origin
        self.destination = destination
        self.departAt = departAt
        self.arriveBy = arriveBy
        self.via = via
        self.allowedTransitModes = allowedTransitModes
        self.maxTransfers = maxTransfers
        self.searchWindowMinutes = searchWindowMinutes
        self.wheelchairAccessible = wheelchairAccessible
        self.reliability = reliability
        self.excludedTransitModes = excludedTransitModes
        self.preferences = preferences
        self.transitOnly = transitOnly
    }
}

/// Optional routing preferences for `PlanOptions.preferences`. Each member left nil keeps the environment's default,
/// so `RoutePreferences()` asks for nothing. A value outside its range fails as `.badRequest` for the member's contract
/// path (such as `preferences.street.walk.speed`) without a request; the API never clamps one. The API rounds the
/// multipliers and the walking speed to its own steps.
///
/// `walkSpeed` is the walking speed on flat ground in metres per second, at least 0.1. `walkReluctance` is how much
/// worse walking is than riding for the same time, a multiplier from 0.1 to 100000: above the default it walks less.
/// `boardCost` is a generalized cost added for each boarding and `transferCost` one added for each transfer, each from
/// 0 to 1000000: higher favours fewer rides. `waitReluctance` is how much worse waiting at a stop is than riding for
/// the same time, from 0.1 to 100000: above the default it rather walks on than waits.
///
/// `transferSlackSeconds` is the least time between alighting one vehicle and boarding the next, on top of the walk
/// between the stops; `boardSlackSeconds` the least time at the stop before boarding; `alightSlackSeconds` the least
/// time needed to alight. Each is from 0 to 3600 (1 hour), sent as an ISO-8601 duration.
///
/// `excludedRoutes` and `excludedAgencies` leave out every trip of those feed-prefixed route or agency ids
/// (`<feedId>:<id>`; a route id as `Leg.routeGtfsId` and `Departure.routeGtfsId` give it). An id the environment's
/// feed doesn't know excludes nothing, and empty excludes nothing.
///
/// `modeReluctance` is a multiplier on the time spent riding each listed transit mode, from 0.1 to 100000: above 1
/// avoids the mode, below 1 favours it, and a mode not listed keeps 1. It restricts no mode, and a mode
/// `PlanOptions.excludedTransitModes` names stays excluded. Without `PlanOptions.allowedTransitModes` it goes out as
/// `modes.transit.costs`, in `TransitMode` declaration order; with them, each allowed mode carries its own reluctance
/// and a reluctance for a mode not allowed is dropped. `.walk`, `.unknown` and the other non-transit modes are
/// ignored, and nil or empty changes no cost. A value outside the range or not finite fails as `.badRequest` (field
/// `modes.transit.costs.reluctance`, or `modes.transit.transit.cost.reluctance` with an allowed list) without a
/// request.
public struct RoutePreferences: Sendable, Equatable {
    public var walkSpeed: Double?
    public var walkReluctance: Double?
    public var boardCost: Int?
    public var transferCost: Int?
    public var transferSlackSeconds: Int?
    public var waitReluctance: Double?
    public var boardSlackSeconds: Int?
    public var alightSlackSeconds: Int?
    public var excludedRoutes: [String]
    public var excludedAgencies: [String]
    public var modeReluctance: [TransitMode: Double]?

    public init(
        walkSpeed: Double? = nil,
        walkReluctance: Double? = nil,
        boardCost: Int? = nil,
        transferCost: Int? = nil,
        transferSlackSeconds: Int? = nil,
        waitReluctance: Double? = nil,
        boardSlackSeconds: Int? = nil,
        alightSlackSeconds: Int? = nil,
        excludedRoutes: [String] = [],
        excludedAgencies: [String] = [],
        modeReluctance: [TransitMode: Double]? = nil
    ) {
        self.walkSpeed = walkSpeed
        self.walkReluctance = walkReluctance
        self.boardCost = boardCost
        self.transferCost = transferCost
        self.transferSlackSeconds = transferSlackSeconds
        self.waitReluctance = waitReluctance
        self.boardSlackSeconds = boardSlackSeconds
        self.alightSlackSeconds = alightSlackSeconds
        self.excludedRoutes = excludedRoutes
        self.excludedAgencies = excludedAgencies
        self.modeReluctance = modeReluctance
    }
}

// Internal paging context carried on each Route.
enum PlanTimeKind: Sendable, Equatable { case departAt, arriveBy }

struct PlanRequest: Sendable, Equatable {
    let origin: Location
    let destination: Location
    let timeKind: PlanTimeKind
    let time: Date
    let via: [ViaLocation]
    let allowedTransitModes: [TransitMode]
    let maxTransfers: Int?
    let searchWindowMinutes: Int
    let wheelchairAccessible: Bool
    let reliability: Reliability?
    let excludedTransitModes: [TransitMode]
    let preferences: RoutePreferences?
    let transitOnly: Bool
    let numberOfItineraries: Int?

    func sized(_ numberOfItineraries: Int?) -> PlanRequest {
        PlanRequest(
            origin: origin, destination: destination, timeKind: timeKind, time: time, via: via,
            allowedTransitModes: allowedTransitModes, maxTransfers: maxTransfers, searchWindowMinutes: searchWindowMinutes,
            wheelchairAccessible: wheelchairAccessible, reliability: reliability, excludedTransitModes: excludedTransitModes,
            preferences: preferences, transitOnly: transitOnly, numberOfItineraries: numberOfItineraries
        )
    }
}

private let DEFAULT_SEARCH_WINDOW_MINUTES = 60
// Fixed platform limits, checked before sending. The environment's own limits (search window, result count,
// number of via locations) are checked by the server.
private let MAX_TIME_RANGE_SECONDS = 86_400
private let MIN_STREAM_WINDOW_MINUTES = 120
private let MAX_VIA_STOP_IDS = 10
private let MAX_VIA_WAIT_SECONDS = 3_600
private let NO_CURSOR = "NoCursor"
private let PLAN_STREAM_PATH = "/routing/v1/plan-stream"
private let ESTIMATED_DELAYS_PATH = "/routing/v1/estimated-delays"

// The transit modes valid in a modes filter — the street/leg modes (WALK/BICYCLE/CAR/TRANSIT) must not reach it.
private let WIRE_TRANSIT_MODES: Set<String> = [
    "AIRPLANE", "BUS", "CABLE_CAR", "CARPOOL", "COACH", "FERRY", "FUNICULAR", "GONDOLA",
    "MONORAIL", "RAIL", "SNOW_AND_ICE", "SUBWAY", "TAXI", "TRAM", "TROLLEYBUS",
]

private let planIsoFormatter: ISO8601DateFormatter = {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime]
    return f
}()

/// The routing surface: trip planning (`plan` + paging + streaming), stop `departures`, single `trip` detail, and a
/// trip stop's `estimatedDelays`.
public final class SpiderRouting {
    private let transport: Transport

    init(transport: Transport) {
        self.transport = transport
    }

    /// Plans a trip. Returns the first window of itineraries; a via or a preference outside its fixed limits fails
    /// without a request. `numberOfItineraries` is how many itineraries the page holds at most, from 1 up to the
    /// environment's itinerary limit; nil means the limit. The API rejects a value out of range, never clamps it.
    /// `planNext`/`planPrevious` keep it.
    public func plan(_ options: PlanOptions, numberOfItineraries: Int? = nil) async throws -> SpiderResult<Route> {
        try await page(makeRequest(options, numberOfItineraries: numberOfItineraries))
    }

    /// The next window after `route`, or nil if there is none. Pages forward with `after`, at the page size `route`
    /// was asked with.
    public func planNext(_ route: Route) async throws -> SpiderResult<Route>? {
        guard route.pageInfo.hasNextPage else { return nil }
        return try await page(route.request, after: route.pageInfo.endCursor)
    }

    /// The next window after `route`, or nil if there is none, holding at most `numberOfItineraries` as in `plan`
    /// (nil = the environment's limit). The pages after this one keep it.
    public func planNext(_ route: Route, numberOfItineraries: Int?) async throws -> SpiderResult<Route>? {
        guard route.pageInfo.hasNextPage else { return nil }
        return try await page(route.request.sized(numberOfItineraries), after: route.pageInfo.endCursor)
    }

    /// The previous window before `route`, or nil if there is none. Pages backward with `before`, at the page size
    /// `route` was asked with.
    public func planPrevious(_ route: Route) async throws -> SpiderResult<Route>? {
        guard route.pageInfo.hasPreviousPage else { return nil }
        return try await page(route.request, before: route.pageInfo.startCursor)
    }

    /// The previous window before `route`, or nil if there is none, holding at most `numberOfItineraries` as in
    /// `plan` (nil = the environment's limit). The pages before this one keep it.
    public func planPrevious(_ route: Route, numberOfItineraries: Int?) async throws -> SpiderResult<Route>? {
        guard route.pageInfo.hasPreviousPage else { return nil }
        return try await page(route.request.sized(numberOfItineraries), before: route.pageInfo.startCursor)
    }

    /// Streams the initial search window over Server-Sent Events as the router sweeps it, emitting itineraries
    /// as they finalize instead of one batched page. Cold and cancellable: iterating starts the request,
    /// cancelling the consuming task stops the sweep. Each `.result` carries a batch of itineraries with
    /// realtime delays already applied to their legs; a terminal `.done` then carries the continuation cursors
    /// and any routing errors (or a terminal `.failure`, which is yielded — never thrown).
    ///
    /// `targetResults` is how many itineraries the sweep aims for, up to the environment's result count;
    /// `maxWindowMinutes` is how far it may search, from 120 (2 h) up to the environment's search-window limit,
    /// for departing and arriving alike. A `maxWindowMinutes` under 120 or an invalid via location fails as
    /// `.badRequest` without a request; a value above an environment limit fails the same way from the server.
    /// To continue, read `done.pageInfo` and call `planStreamNext(..., after: done.pageInfo.endCursor)` (when
    /// `hasNextPage`) or `planStreamPrevious(..., before: done.pageInfo.startCursor)` (when `hasPreviousPage`).
    /// `options.searchWindowMinutes` is ignored — the stream paces itself. For a single batched page, use `plan`.
    /// A continuation's cursor carries only the time and the window it continues, so pass it the same options,
    /// `preferences` and `transitOnly` included.
    public func planStream(
        _ options: PlanOptions,
        targetResults: Int,
        maxWindowMinutes: Int
    ) -> AsyncStream<PlanStreamEvent> {
        planStreamInternal(options, targetResults: targetResults, maxWindowMinutes: maxWindowMinutes, after: nil, before: nil)
    }

    /// Continues a plan stream forward from `after` — the `pageInfo.endCursor` of a prior stream's terminal
    /// `.done` (only meaningful when that page's `hasNextPage` is true). Repeats `planStream`'s inputs
    /// so `targetResults` / `maxWindowMinutes` can differ per continuation. Same event contract as `planStream`.
    public func planStreamNext(
        _ options: PlanOptions,
        targetResults: Int,
        maxWindowMinutes: Int,
        after: String
    ) -> AsyncStream<PlanStreamEvent> {
        planStreamInternal(options, targetResults: targetResults, maxWindowMinutes: maxWindowMinutes, after: after, before: nil)
    }

    /// Continues a plan stream backward from `before` — the `pageInfo.startCursor` of a prior stream's terminal
    /// `.done` (only meaningful when that page's `hasPreviousPage` is true). Repeats `planStream`'s
    /// inputs so `targetResults` / `maxWindowMinutes` can differ per continuation. Same event contract as
    /// `planStream`.
    public func planStreamPrevious(
        _ options: PlanOptions,
        targetResults: Int,
        maxWindowMinutes: Int,
        before: String
    ) -> AsyncStream<PlanStreamEvent> {
        planStreamInternal(options, targetResults: targetResults, maxWindowMinutes: maxWindowMinutes, after: nil, before: before)
    }

    private func planStreamInternal(
        _ options: PlanOptions,
        targetResults: Int,
        maxWindowMinutes: Int,
        after: String?,
        before: String?
    ) -> AsyncStream<PlanStreamEvent> {
        AsyncStream { continuation in
            let task = Task {
                await self.runPlanStream(
                    options, targetResults: targetResults, maxWindowMinutes: maxWindowMinutes,
                    after: after, before: before, into: continuation
                )
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Departures from a stop, soonest first: at most `numberOfDepartures` (from 1 up to the environment's
    /// limit), leaving within `timeRangeSeconds` (above 0, up to 24 h) of `startTime` (nil = now). A
    /// `timeRangeSeconds` outside that range fails as `.badRequest` (field `timeRange`) without a request.
    /// `reliability` is the level the typical delays and level times are given at; nil leaves them nil.
    ///
    /// `excludedModes` leaves out every departure whose `mode` is in it. The API drops them before it counts
    /// `numberOfDepartures`, so the board still holds up to `numberOfDepartures` departures of the other modes, and
    /// so does each later board paged by `startTime`. Empty leaves out nothing; `.walk` and `.unknown` aren't
    /// transit modes and are ignored.
    ///
    /// `stopDepartures` takes the same parameters and also returns the stop or station they leave from.
    public func departures(
        _ stopId: String,
        numberOfDepartures: Int = 30,
        startTime: Date? = nil,
        timeRangeSeconds: Int = 86_400,
        reliability: Reliability? = nil,
        excludedModes: [TransitMode] = []
    ) async throws -> SpiderResult<[Departure]> {
        try await stopDepartures(
            stopId, numberOfDepartures: numberOfDepartures, startTime: startTime, timeRangeSeconds: timeRangeSeconds,
            reliability: reliability, excludedModes: excludedModes
        ).map(\.departures)
    }

    /// The departures `departures` returns, with the stop or station they leave from: its `gtfsId`, `name`,
    /// `wheelchairBoarding` and `parentStation`, the station a stop belongs to. For a station's id, its departures
    /// cover all its stops and `wheelchairBoarding` and `parentStation` are nil. The parameters, their limits and the
    /// failures are those of `departures`, and an id that resolves to no stop or station is `.notFound`.
    public func stopDepartures(
        _ stopId: String,
        numberOfDepartures: Int = 30,
        startTime: Date? = nil,
        timeRangeSeconds: Int = 86_400,
        reliability: Reliability? = nil,
        excludedModes: [TransitMode] = []
    ) async throws -> SpiderResult<StopDepartures> {
        guard (1...MAX_TIME_RANGE_SECONDS).contains(timeRangeSeconds) else { return .failure(outOfRange("timeRange")) }
        do {
            let body = DeparturesRequest(
                id: stopId,
                numberOfDepartures: numberOfDepartures,
                timeRange: timeRangeSeconds,
                startTime: startTime.map { Int($0.timeIntervalSince1970.rounded(.down)) },
                reliability: reliabilityInput(reliability),
                excludeModes: wireTransitModes(excludedModes)
            )
            let response: DeparturesResponse = try await transport.postJson("/routing/v1/departures", body)
            guard let stop = response.stop else {
                throw TransportError(.noData, "routing returned no stop or station for id=\(stopId)")
            }
            return .success(mapStopDepartures(stop))
        } catch {
            return .failure(toSpiderError(error))
        }
    }

    /// A single trip run's stops, times, and geometry: `tripId` on `serviceDate` (`YYYY-MM-DD`, a `Leg`'s or
    /// `Departure`'s `serviceDate`). `reliability` is the level the typical delays and level times are given at; nil leaves them nil.
    /// `startTime` picks the run of a frequency-based trip by its start time, a GTFS time `H:MM:SS` or `HH:MM:SS`
    /// (hours up to 99) compared as a time, the value a realtime `LiveVehicle.startTime` or `TripUpdate.startTime`
    /// carries; nil or empty answers the trip's first run on `serviceDate`, and a start time no run has is
    /// `.notFound`. A malformed date or start time fails as `.badRequest` without a request.
    public func trip(
        _ tripId: String,
        serviceDate: String,
        reliability: Reliability? = nil,
        startTime: String? = nil
    ) async throws -> SpiderResult<TripDetails> {
        guard isServiceDate(serviceDate) else { return .failure(invalid("serviceDate")) }
        let startTime = startTime.flatMap { $0.isEmpty ? nil : $0 }
        if let startTime, gtfsTimeSeconds(startTime) == nil { return .failure(invalid("startTime")) }
        do {
            let body = TripRequest(
                id: tripId, serviceDate: serviceDate, startTime: startTime, reliability: reliabilityInput(reliability)
            )
            let response: TripResponse = try await transport.postJson("/routing/v1/trip", body)
            guard let trip = response.trip else {
                throw TransportError(.noData, "routing returned no trip for id=\(tripId)")
            }
            return .success(mapTrip(trip, serviceDate: serviceDate))
        } catch {
            return .failure(toSpiderError(error))
        }
    }

    /// The delay history at one stop of a trip run: `tripId` on `serviceDate` (`YYYY-MM-DD`, a `Leg`'s or
    /// `Departure`'s `serviceDate`), at `stopPosition` (a `TripStop.stopPosition`). Nil when the trip, the stop
    /// position or the history is unknown. `startTime` picks the run of a frequency-based trip as in
    /// `trip(_:serviceDate:reliability:startTime:)`; nil or empty answers the trip's first run, and a start time no
    /// run has answers nil. A malformed date or start time fails as `.badRequest` without a request.
    public func estimatedDelays(
        _ tripId: String,
        serviceDate: String,
        stopPosition: Int,
        startTime: String? = nil
    ) async throws -> SpiderResult<EstimatedDelays?> {
        guard isServiceDate(serviceDate) else { return .failure(invalid("serviceDate")) }
        let startTime = startTime.flatMap { $0.isEmpty ? nil : $0 }
        if let startTime, gtfsTimeSeconds(startTime) == nil { return .failure(invalid("startTime")) }
        do {
            var query = [("tripId", tripId), ("serviceDate", serviceDate), ("stopPosition", String(stopPosition))]
            if let startTime { query.append(("startTime", startTime)) }
            let response: EstimatedDelaysResponse = try await transport.getJson(ESTIMATED_DELAYS_PATH, query: query)
            return .success(try response.estimatedDelays.map(mapEstimatedDelays))
        } catch {
            return .failure(toSpiderError(error))
        }
    }

    // MARK: paging internals

    private func makeRequest(_ options: PlanOptions, numberOfItineraries: Int? = nil) -> PlanRequest {
        let kind: PlanTimeKind = options.arriveBy != nil ? .arriveBy : .departAt
        let time = options.arriveBy ?? options.departAt ?? Date()
        return PlanRequest(
            origin: options.origin,
            destination: options.destination,
            timeKind: kind,
            time: time,
            via: options.via,
            allowedTransitModes: options.allowedTransitModes,
            maxTransfers: options.maxTransfers,
            searchWindowMinutes: options.searchWindowMinutes ?? DEFAULT_SEARCH_WINDOW_MINUTES,
            wheelchairAccessible: options.wheelchairAccessible,
            reliability: options.reliability,
            excludedTransitModes: options.excludedTransitModes,
            preferences: options.preferences,
            transitOnly: options.transitOnly,
            numberOfItineraries: numberOfItineraries
        )
    }

    private func page(_ request: PlanRequest, before: String? = nil, after: String? = nil) async throws -> SpiderResult<Route> {
        do {
            return .success(try await fetchPlan(request, before: before, after: after))
        } catch {
            return .failure(toSpiderError(error))
        }
    }

    private func fetchPlan(_ request: PlanRequest, before: String?, after: String?) async throws -> Route {
        let body = PlanTripRequest(
            dateTime: dateTimeInput(request),
            origin: locationToInput(request.origin),
            destination: locationToInput(request.destination),
            searchWindow: "PT\(request.searchWindowMinutes)M",
            via: try viaInputs(request.via),
            modes: try modesInput(request),
            preferences: try preferencesInput(request),
            first: before == nil ? request.numberOfItineraries : nil,
            last: before == nil ? nil : request.numberOfItineraries,
            before: before,
            after: after,
            reliability: reliabilityInput(request.reliability)
        )
        let plan: PlanTripResponse = try await transport.postJson("/routing/v1/plan", body)
        let pageInfo = RoutePageInfo(
            startCursor: plan.pageInfo.startCursor,
            endCursor: plan.pageInfo.endCursor,
            hasNextPage: plan.pageInfo.hasNextPage,
            hasPreviousPage: plan.pageInfo.hasPreviousPage,
            searchWindowUsed: plan.pageInfo.searchWindowUsed
        )
        return Route(
            edges: plan.itineraries.map { RouteEdge(cursor: NO_CURSOR, itinerary: mapItinerary($0)) },
            pageInfo: pageInfo,
            routingErrors: plan.routingErrors.map(mapRoutingError),
            searchDateTime: plan.searchDateTime,
            request: request
        )
    }

    // Internal so the wire tests pin it; no `searchWindow`, the stream paces itself.
    func streamBody(
        _ options: PlanOptions,
        targetResults: Int,
        maxWindowMinutes: Int,
        after: String?,
        before: String?
    ) throws -> PlanStreamRequest {
        let request = makeRequest(options)
        return PlanStreamRequest(
            dateTime: dateTimeInput(request),
            origin: locationToInput(request.origin),
            destination: locationToInput(request.destination),
            targetResults: targetResults,
            maxWindow: "PT\(maxWindowMinutes)M",
            via: try viaInputs(request.via),
            modes: try modesInput(request),
            preferences: try preferencesInput(request),
            before: before,
            after: after,
            reliability: reliabilityInput(request.reliability)
        )
    }

    // Rides `URLSession.shared.bytes`, the batch calls' pool; every failure is a terminal `.failure`, never a throw.
    private func runPlanStream(
        _ options: PlanOptions,
        targetResults: Int,
        maxWindowMinutes: Int,
        after: String?,
        before: String?,
        into continuation: AsyncStream<PlanStreamEvent>.Continuation
    ) async {
        let urlRequest: URLRequest
        do {
            if maxWindowMinutes < MIN_STREAM_WINDOW_MINUTES { throw outOfRange("maxWindow") }
            let body = try streamBody(
                options, targetResults: targetResults, maxWindowMinutes: maxWindowMinutes, after: after, before: before
            )
            urlRequest = try transport.streamingRequest(PLAN_STREAM_PATH, body)
        } catch {
            continuation.yield(.failure(toSpiderError(error)))
            return
        }

        do {
            let (bytes, response) = try await URLSession.shared.bytes(for: urlRequest)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                var body = Data()
                for try await byte in bytes {
                    body.append(byte)
                    if body.count >= 4096 { break }
                }
                let failure = httpFailure("POST \(PLAN_STREAM_PATH)", status: http.statusCode, body: String(decoding: body, as: UTF8.self))
                continuation.yield(.failure(toSpiderError(failure)))
                return
            }
            var eventName: String?
            var dataLines: [String] = []
            var sawPageInfo = false
            var failed = false
            func flush() {
                defer { eventName = nil; dataLines = [] }
                guard !dataLines.isEmpty,
                      let event = parsePlanStreamRecord(event: eventName ?? SSE_DEFAULT_EVENT, data: dataLines.joined(separator: "\n"))
                else { return }
                continuation.yield(event)
                switch event {
                case .done: sawPageInfo = true
                case .failure: failed = true
                case .result: break
                }
            }
            func handle(_ line: String) {
                if line.isEmpty { flush(); return }
                if line.hasPrefix(":") { return } // comment / heartbeat
                guard let colon = line.firstIndex(of: ":") else { return }
                let field = String(line[..<colon])
                var value = String(line[line.index(after: colon)...])
                if value.hasPrefix(" ") { value.removeFirst() }
                switch field {
                case "event": eventName = value
                case "data": dataLines.append(value)
                default: break // id / retry ignored
                }
            }
            // Split lines by hand: `bytes.lines` drops empty lines, and the empty line is what ends an SSE record.
            var line: [UInt8] = []
            for try await byte in bytes {
                guard byte == UInt8(ascii: "\n") else { line.append(byte); continue }
                if line.last == UInt8(ascii: "\r") { line.removeLast() }
                handle(String(decoding: line, as: UTF8.self))
                line.removeAll(keepingCapacity: true)
                if failed { return }
            }
            // A record still open at close is incomplete and discarded (WHATWG SSE).
            if !sawPageInfo {
                continuation.yield(.failure(SpiderError(code: .network, message: "plan-stream ended before pageInfo")))
            }
        } catch is CancellationError {
            // Cancelled — stop quietly, matching the batch stream helpers.
        } catch {
            if (error as? URLError)?.code == .cancelled { return }
            continuation.yield(.failure(toSpiderError(error)))
        }
    }
}

// MARK: - request builders

private func locationToInput(_ location: Location) -> PlanLabeledLocationInput {
    switch location {
    case .coordinate(let latitude, let longitude):
        return PlanLabeledLocationInput(location: PlanLocationInput(coordinate: PlanCoordinateInput(latitude: latitude, longitude: longitude)))
    case .stop(let id):
        return PlanLabeledLocationInput(location: PlanLocationInput(stopLocation: PlanStopLocationInput(stopLocationId: id)))
    }
}

private func dateTimeInput(_ request: PlanRequest) -> PlanDateTimeInput {
    let iso = planIsoFormatter.string(from: request.time)
    return request.timeKind == .departAt ? PlanDateTimeInput(earliestDeparture: iso) : PlanDateTimeInput(latestArrival: iso)
}

// Fixed per-location limits only; the via count is the server's to check.
private func viaInputs(_ via: [ViaLocation]) throws -> [PlanViaLocationInput]? {
    guard !via.isEmpty else { return nil }
    return try via.map { location in
        switch location {
        case .passThrough(let stopIds):
            guard (1...MAX_VIA_STOP_IDS).contains(stopIds.count) else { throw outOfRange("via") }
            return PlanViaLocationInput(passThrough: PlanPassThroughViaLocationInput(stopLocationIds: stopIds))
        case .visit(let place, let minimumWaitSeconds):
            guard (0...MAX_VIA_WAIT_SECONDS).contains(minimumWaitSeconds) else { throw outOfRange("via.visit.minimumWaitTime") }
            guard case .stop(let id) = place else { throw invalid("via") }
            let wait = minimumWaitSeconds > 0 ? "PT\(minimumWaitSeconds)S" : nil
            return PlanViaLocationInput(visit: PlanVisitViaLocationInput(stopLocationIds: [id], minimumWaitTime: wait))
        }
    }
}

private let MODES_TRANSIT = "modes.transit"

// The API refuses both lists in one request; refuse it here, before the request, with the API's own field. Mode
// reluctances ride on the allowed modes when there are any, and go out as `costs` otherwise, which the API refuses
// beside a non-empty `transit`.
private func modesInput(_ request: PlanRequest) throws -> PlanModesInput? {
    let allowed = wireTransitModes(request.allowedTransitModes)
    let reluctance = try wireModeReluctance(request.preferences?.modeReluctance, allowList: allowed != nil)
    let transit = allowed?.map { mode in
        PlanTransitModePreferenceInput(mode: mode, cost: reluctance[mode].map { TransitModePreferenceCostInput(reluctance: $0) })
    }
    let exclude = wireTransitModes(request.excludedTransitModes)
    if transit != nil && exclude != nil { throw invalid(MODES_TRANSIT) }
    let costs = transit != nil || reluctance.isEmpty
        ? nil
        : TransitMode.allCases.compactMap { mode -> TransitModeCostInput? in
            guard let wire = SpiderContract.TransitMode(rawValue: mode.rawValue), let value = reluctance[wire] else { return nil }
            return TransitModeCostInput(mode: wire, reluctance: value)
        }
    let transitModes = transit == nil && exclude == nil && costs == nil
        ? nil
        : PlanTransitModesInput(transit: transit, exclude: exclude, costs: costs)
    if transitModes == nil && !request.transitOnly { return nil }
    return PlanModesInput(transitOnly: request.transitOnly ? true : nil, transit: transitModes)
}

// A filter's wire modes: `.walk`/`.unknown` and the other street/leg modes drop out, and empty (also once they
// have) is no filter.
private func wireTransitModes(_ modes: [TransitMode]) -> [SpiderContract.TransitMode]? {
    let wire = modes
        .filter { WIRE_TRANSIT_MODES.contains($0.rawValue) }
        .compactMap { SpiderContract.TransitMode(rawValue: $0.rawValue) }
    return wire.isEmpty ? nil : wire
}

// The reluctances of the transit modes a filter accepts, each checked against the contract's range first.
private func wireModeReluctance(
    _ modeReluctance: [TransitMode: Double]?,
    allowList: Bool
) throws -> [SpiderContract.TransitMode: Double] {
    guard let modeReluctance, !modeReluctance.isEmpty else { return [:] }
    let field = allowList ? "\(MODES_TRANSIT).transit.cost.reluctance" : "\(MODES_TRANSIT).costs.reluctance"
    var wire: [SpiderContract.TransitMode: Double] = [:]
    for mode in TransitMode.allCases {
        guard let value = modeReluctance[mode] else { continue }
        guard WIRE_TRANSIT_MODES.contains(mode.rawValue), let wireMode = SpiderContract.TransitMode(rawValue: mode.rawValue) else { continue }
        guard value.isFinite, (MIN_MULTIPLIER...MAX_MULTIPLIER).contains(value) else { throw outOfRange(field) }
        wire[wireMode] = value
    }
    return wire
}

private func preferencesInput(_ request: PlanRequest) throws -> PlanPreferencesInput? {
    let preferences = request.preferences ?? RoutePreferences()
    try preferences.checkRanges()
    // The router indexes legs with leg 0 = the initial access (walk, or nothing), so its wire
    // `maximumTransfers` counts boardings = transfers + 1 (wire 0 = walk-only, not exposed here).
    // `maxTransfers` is a transfer count, so map it to boardings: 0 transfers = 1 boarding (direct).
    let maximumTransfers = request.maxTransfers.map { $0 + 1 }
    let transferSlack = preferences.transferSlackSeconds.map(isoSeconds)
    let transfer = preferences.transferCost == nil && transferSlack == nil && maximumTransfers == nil
        ? nil
        : TransferPreferencesInput(cost: preferences.transferCost, slack: transferSlack, maximumTransfers: maximumTransfers)
    let boardSlack = preferences.boardSlackSeconds.map(isoSeconds)
    let board = preferences.waitReluctance == nil && boardSlack == nil
        ? nil
        : BoardPreferencesInput(waitReluctance: preferences.waitReluctance, slack: boardSlack)
    let alight = preferences.alightSlackSeconds.map { AlightPreferencesInput(slack: isoSeconds($0)) }
    let filters = preferences.filterInputs()
    let transit = transfer == nil && board == nil && alight == nil && filters == nil
        ? nil
        : TransitPreferencesInput(transfer: transfer, board: board, alight: alight, filters: filters)
    let street = preferences.walkSpeed == nil && preferences.walkReluctance == nil && preferences.boardCost == nil
        ? nil
        : PlanStreetPreferencesInput(walk: WalkPreferencesInput(
            speed: preferences.walkSpeed, reluctance: preferences.walkReluctance, boardCost: preferences.boardCost
        ))
    let accessibility = request.wheelchairAccessible
        ? AccessibilityPreferencesInput(wheelchair: WheelchairPreferencesInput(enabled: true))
        : nil
    if street == nil && transit == nil && accessibility == nil { return nil }
    return PlanPreferencesInput(street: street, transit: transit, accessibility: accessibility)
}

private func isoSeconds(_ seconds: Int) -> String { "PT\(seconds)S" }

private let WALK_PREFERENCES = "preferences.street.walk"
private let TRANSIT_PREFERENCES = "preferences.transit"
private let MIN_MULTIPLIER = 0.1
private let MAX_MULTIPLIER = 100_000.0
private let MAX_COST = 1_000_000
private let MAX_SLACK_SECONDS = 3_600

extension RoutePreferences {
    fileprivate func checkRanges() throws {
        func check(_ field: String, _ inRange: Bool) throws { if !inRange { throw outOfRange(field) } }
        func multiplier(_ value: Double) -> Bool { (MIN_MULTIPLIER...MAX_MULTIPLIER).contains(value) }
        func slack(_ seconds: Int) -> Bool { (0...MAX_SLACK_SECONDS).contains(seconds) }
        if let walkSpeed { try check("\(WALK_PREFERENCES).speed", walkSpeed.isFinite && walkSpeed >= MIN_MULTIPLIER) }
        if let walkReluctance { try check("\(WALK_PREFERENCES).reluctance", multiplier(walkReluctance)) }
        if let boardCost { try check("\(WALK_PREFERENCES).boardCost", (0...MAX_COST).contains(boardCost)) }
        if let transferCost { try check("\(TRANSIT_PREFERENCES).transfer.cost", (0...MAX_COST).contains(transferCost)) }
        if let transferSlackSeconds { try check("\(TRANSIT_PREFERENCES).transfer.slack", slack(transferSlackSeconds)) }
        if let waitReluctance { try check("\(TRANSIT_PREFERENCES).board.waitReluctance", multiplier(waitReluctance)) }
        if let boardSlackSeconds { try check("\(TRANSIT_PREFERENCES).board.slack", slack(boardSlackSeconds)) }
        if let alightSlackSeconds { try check("\(TRANSIT_PREFERENCES).alight.slack", slack(alightSlackSeconds)) }
    }

    fileprivate func filterInputs() -> [TransitFilterInput]? {
        var selectors: [TransitFilterSelectInput] = []
        if !excludedRoutes.isEmpty { selectors.append(TransitFilterSelectInput(routes: excludedRoutes)) }
        if !excludedAgencies.isEmpty { selectors.append(TransitFilterSelectInput(agencies: excludedAgencies)) }
        return selectors.isEmpty ? nil : [TransitFilterInput(exclude: selectors)]
    }
}

private func reliabilityInput(_ reliability: Reliability?) -> SpiderContract.Reliability? {
    reliability.flatMap { SpiderContract.Reliability(rawValue: $0.rawValue) }
}

// MARK: - response mappers

private func mapItinerary(_ w: SpiderContract.Itinerary) -> Itinerary {
    Itinerary(
        start: w.start,
        end: w.end,
        durationSeconds: w.duration,
        waitingTimeSeconds: w.waitingTime,
        numberOfTransfers: w.numberOfTransfers,
        accessibilityScore: nil,
        legs: w.legs.map(mapLeg)
    )
}

// Shared by the batch plan and the stream chunks; realtime delays come straight off the wire leg.
private func mapLeg(_ w: SpiderContract.Leg) -> Leg {
    Leg(
        mode: TransitMode.fromWire(w.mode.rawValue),
        startScheduled: w.start.scheduledTime,
        endScheduled: w.end.scheduledTime,
        startEstimated: w.start.estimated?.time,
        endEstimated: w.end.estimated?.time,
        startDelaySeconds: parseDelaySeconds(w.start.estimated?.delay),
        endDelaySeconds: parseDelaySeconds(w.end.estimated?.delay),
        startLevel: w.start.level?.time,
        endLevel: w.end.level?.time,
        startLevelDelaySeconds: parseDelaySeconds(w.start.level?.delay),
        endLevelDelaySeconds: parseDelaySeconds(w.end.level?.delay),
        isRealtime: w.realTime,
        realtimeState: RealtimeState.fromWire(w.realtimeState.rawValue),
        serviceDate: w.serviceDate,
        typicalArrivalDelaySeconds: w.typicalArrivalDelay,
        typicalDepartureDelaySeconds: w.typicalDepartureDelay,
        typicalStartArrivalDelaySeconds: w.typicalStartArrivalDelay,
        fromName: w.from.name,
        toName: w.to.name,
        fromGtfsId: w.from.stop?.gtfsId,
        toGtfsId: w.to.stop?.gtfsId,
        fromPlatformCode: w.from.stop?.platformCode,
        toPlatformCode: w.to.stop?.platformCode,
        fromZoneId: w.from.stop?.zoneId,
        toZoneId: w.to.stop?.zoneId,
        fromParentStation: w.from.stop?.parentStation.map(mapParentStation),
        toParentStation: w.to.stop?.parentStation.map(mapParentStation),
        routeGtfsId: w.route?.gtfsId,
        routeShortName: w.route?.shortName,
        routeLongName: w.route?.longName,
        routeColor: w.route?.color,
        routeTextColor: w.route?.textColor,
        headsign: w.headsign,
        distanceMeters: w.distance,
        durationSeconds: w.duration,
        tripGtfsId: w.trip?.gtfsId,
        interlineWithPreviousLeg: w.interlineWithPreviousLeg,
        bikesAllowed: BikesAllowed.fromWire(w.trip?.bikesAllowed.rawValue),
        accessibilityScore: nil,
        fromWheelchair: WheelchairBoarding.fromWire(w.from.stop?.wheelchairBoarding.rawValue),
        toWheelchair: WheelchairBoarding.fromWire(w.to.stop?.wheelchairBoarding.rawValue),
        geometry: decodePolyline(w.legGeometry.points),
        fromStopPosition: w.from.stopPosition,
        toStopPosition: w.to.stopPosition,
        pickupType: PickupDropoffType.fromWire(w.pickupType.rawValue),
        dropoffType: PickupDropoffType.fromWire(w.dropoffType.rawValue),
        vehicle: w.vehicle.map(mapTripVehicle)
    )
}

private func mapTripVehicle(_ w: SpiderContract.TripVehicle) -> TripVehicle {
    TripVehicle(
        id: w.id,
        label: w.label,
        wheelchairAccessible: WheelchairBoarding.fromWire(w.wheelchairAccessible.rawValue),
        airConditioning: w.airConditioning,
        wifi: w.wifi,
        cardPayment: w.cardPayment
    )
}

// Parses a wire delay — an ISO-8601 duration ("PT60S", "PT1M30S", "-PT30S") or a bare integer of seconds —
// to whole seconds (positive = late, negative = early). Blank or unparseable input maps to nil.
func parseDelaySeconds(_ raw: String?) -> Int? {
    guard var s = raw?.trimmingCharacters(in: .whitespaces), !s.isEmpty else { return nil }
    if let seconds = Int(s) { return seconds }
    var sign = 1
    if s.hasPrefix("-") { sign = -1; s.removeFirst() } else if s.hasPrefix("+") { s.removeFirst() }
    guard s.hasPrefix("PT") else { return nil }
    s.removeFirst(2)
    var total = 0.0
    var number = ""
    var sawUnit = false
    for ch in s {
        if ch.isNumber || ch == "." { number.append(ch); continue }
        guard let value = Double(number) else { return nil }
        switch ch {
        case "H", "h": total += value * 3600
        case "M", "m": total += value * 60
        case "S", "s": total += value
        default: return nil
        }
        number = ""
        sawUnit = true
    }
    if !number.isEmpty || !sawUnit { return nil }
    return sign * Int(total.rounded())
}

private func mapRoutingError(_ w: SpiderContract.RoutingError) -> RoutingError {
    RoutingError(
        code: RoutingErrorCode.fromWire(w.code.rawValue),
        description: w.description,
        inputField: InputField.fromWire(w.inputField?.rawValue)
    )
}

private func mapStopDepartures(_ stop: DepartureBoard) -> StopDepartures {
    StopDepartures(
        gtfsId: stop.gtfsId,
        name: stop.name,
        wheelchairBoarding: WheelchairBoarding.fromWire(stop.wheelchairBoarding?.rawValue),
        parentStation: stop.parentStation.map(mapParentStation),
        departures: mapDepartures(stop)
    )
}

private func mapParentStation(_ w: SpiderContract.ParentStation) -> ParentStation {
    ParentStation(gtfsId: w.gtfsId, name: w.name)
}

private func mapDepartures(_ stop: DepartureBoard) -> [Departure] {
    stop.stoptimesWithoutPatterns.map { st in
        let route = st.trip.route
        return Departure(
            scheduledTimeEpochMs: Int64(st.serviceDay + st.scheduledDeparture) * 1000,
            realtimeTimeEpochMs: Int64(st.serviceDay + st.realtimeDeparture) * 1000,
            isRealtime: st.realtime,
            realtimeState: RealtimeState.fromWire(st.realtimeState.rawValue),
            typicalArrivalDelaySeconds: st.typicalArrivalDelay,
            typicalDepartureDelaySeconds: st.typicalDepartureDelay,
            levelArrivalEpochMs: st.levelArrival.map { Int64(st.serviceDay + $0) * 1000 },
            levelDepartureEpochMs: st.levelDeparture.map { Int64(st.serviceDay + $0) * 1000 },
            headsign: st.headsign,
            tripGtfsId: st.trip.gtfsId,
            serviceDate: st.serviceDate,
            routeGtfsId: route.gtfsId,
            routeShortName: route.shortName,
            routeLongName: route.longName,
            routeColor: route.color,
            routeTextColor: route.textColor,
            mode: TransitMode.fromWire(route.mode.rawValue),
            stopGtfsId: st.stop.gtfsId,
            platformCode: st.stop.platformCode,
            wheelchairAccessible: WheelchairBoarding.fromWire(st.trip.wheelchairAccessible.rawValue),
            stopPosition: st.stopPosition,
            pickupType: PickupDropoffType.fromWire(st.pickupType.rawValue),
            dropoffType: PickupDropoffType.fromWire(st.dropoffType.rawValue),
            vehicle: st.vehicle.map(mapTripVehicle)
        )
    }
}

private func mapTrip(_ w: TripTimetable, serviceDate: String) -> TripDetails {
    let stops = w.stoptimesForDate.map { st in
        let s = st.stop
        func at(_ offset: Int) -> Int64 { Int64(st.serviceDay + offset) * 1000 }
        return TripStop(
            gtfsId: s.gtfsId,
            name: s.name,
            lat: s.lat,
            lon: s.lon,
            scheduledArrivalEpochMs: at(st.scheduledArrival),
            scheduledDepartureEpochMs: at(st.scheduledDeparture),
            realtimeArrivalEpochMs: at(st.realtimeArrival),
            realtimeDepartureEpochMs: at(st.realtimeDeparture),
            isRealtime: st.realtime,
            typicalArrivalDelaySeconds: st.typicalArrivalDelay,
            typicalDepartureDelaySeconds: st.typicalDepartureDelay,
            levelArrivalEpochMs: st.levelArrival.map(at),
            levelDepartureEpochMs: st.levelDeparture.map(at),
            wheelchairBoarding: WheelchairBoarding.fromWire(s.wheelchairBoarding.rawValue),
            platformCode: s.platformCode,
            zoneId: s.zoneId,
            parentStation: s.parentStation.map(mapParentStation),
            stopPosition: st.stopPosition,
            geometryIndex: st.geometryIndex,
            pickupType: st.pickupType.map { PickupDropoffType.fromWire($0.rawValue) },
            dropoffType: st.dropoffType.map { PickupDropoffType.fromWire($0.rawValue) }
        )
    }
    return TripDetails(
        gtfsId: w.gtfsId,
        routeGtfsId: w.route.gtfsId,
        routeShortName: w.route.shortName,
        routeLongName: w.route.longName,
        routeColor: w.route.color,
        routeTextColor: w.route.textColor,
        mode: TransitMode.fromWire(w.route.mode.rawValue),
        headsign: w.tripHeadsign,
        directionId: w.directionId,
        bikesAllowed: BikesAllowed.fromWire(w.bikesAllowed.rawValue),
        wheelchairAccessible: WheelchairBoarding.fromWire(w.wheelchairAccessible.rawValue),
        serviceDate: serviceDate,
        stops: stops,
        geometry: w.tripGeometry.map { decodePolyline($0.points) } ?? [],
        vehicle: w.vehicle.map(mapTripVehicle),
        continuesAs: w.continuesAs.map(mapTripContinuation),
        continuesFrom: w.continuesFrom.map(mapTripContinuation)
    )
}

private func mapTripContinuation(_ w: SpiderContract.TripContinuation) -> TripContinuation {
    TripContinuation(
        gtfsId: w.trip.gtfsId,
        serviceDate: w.serviceDate,
        routeGtfsId: w.route.gtfsId,
        routeShortName: w.route.shortName,
        routeLongName: w.route.longName,
        routeColor: w.route.color,
        routeTextColor: w.route.textColor,
        mode: TransitMode.fromWire(w.route.mode.rawValue),
        headsign: w.tripHeadsign,
        handOffGeometry: w.handOffGeometry.map { decodePolyline($0.points) } ?? []
    )
}

// Keyed by each entry's `reliability`, not its position; a missing or unknown level is a decoding failure.
private func mapEstimatedDelays(_ entries: [EstimatedDelay]) throws -> EstimatedDelays {
    var byLevel: [SpiderContract.Reliability: LevelDelays] = [:]
    for entry in entries {
        byLevel[entry.reliability] = LevelDelays(
            arrivalDelaySeconds: entry.arrivalDelay, departureDelaySeconds: entry.departureDelay
        )
    }
    guard let standard = byLevel[.standard], let safe = byLevel[.safe], let verySafe = byLevel[.verySafe],
          byLevel[.unknown] == nil else {
        let levels = entries.map(\.reliability.rawValue)
        throw SpiderDecodingError(
            message: "failed to decode GET \(ESTIMATED_DELAYS_PATH)",
            cause: DecodingError.dataCorrupted(.init(
                codingPath: [], debugDescription: "estimatedDelays needs STANDARD, SAFE and VERY_SAFE, got \(levels)"
            ))
        )
    }
    return EstimatedDelays(standard: standard, safe: safe, verySafe: verySafe)
}

// MARK: - SSE plan-stream parsing

// The SSE event name a record defaults to when the server sends only `data:` lines.
private let SSE_DEFAULT_EVENT = "message"

// `chunk` → `.result`, `pageInfo` → `.done`, a malformed payload → `.failure`; nil for every other record.
func parsePlanStreamRecord(event: String, data: String) -> PlanStreamEvent? {
    guard !data.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
    let bytes = Data(data.utf8)
    do {
        switch event {
        case "chunk":
            let chunk: PlanStreamChunkEvent = try decode(from: bytes, where: "plan-stream chunk")
            return .result(chunk.results.map(mapItinerary))
        case "pageInfo":
            let page: PlanStreamPageInfoEvent = try decode(from: bytes, where: "plan-stream pageInfo")
            let pageInfo = RoutePageInfo(
                startCursor: page.startCursor,
                endCursor: page.endCursor,
                hasNextPage: page.hasNextPage,
                hasPreviousPage: page.hasPreviousPage,
                searchWindowUsed: page.searchWindowUsed
            )
            return .done(PlanStreamEvent.Done(pageInfo: pageInfo, routingErrors: page.routingErrors.map(mapRoutingError)))
        default:
            return nil
        }
    } catch {
        return .failure(toSpiderError(error))
    }
}
