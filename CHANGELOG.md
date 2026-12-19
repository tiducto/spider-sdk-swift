# Changelog

## 1.18.0

Targets Spider API contract 1.18. Additive.

### Added

- **`TripDetails.continuesAs`** and **`TripDetails.continuesFrom`** (`TripContinuation?`) on `trip`: the trip the
  same vehicle runs next, and the one it ran right before, on which a rider stays on board. A
  **`TripContinuation`** names it as `TripDetails` names its own trip (`gtfsId`, `serviceDate`, `routeGtfsId`,
  `routeShortName`, `routeLongName`, `routeColor`, `routeTextColor`, `mode`, `headsign`); call `trip` with its
  `gtfsId` and `serviceDate`, which can differ from the answered trip's. Its `handOffGeometry` (`[LatLon]`) is the
  path the vehicle drives between the two trips, empty when the lines meet at one place or the path is not known.
  Nil for the last (first) trip of a block, for a frequency-based trip, when either trip is canceled, and on a date
  the trip does not run.

### Changed

- `TripDetails.geometry` never includes the path to or from another trip. On a leg with
  `interlineWithPreviousLeg`, `Leg.geometry` starts where the previous leg's ended, with that hand-off path first,
  and `distanceMeters` includes it.

## 1.17.0

Targets Spider API contract 1.17. Additive.

### Added

- **`StopTimeUpdate.levelDelays`** (`StopLevelDelays?`) on `tripUpdates` and `delays`: the stop's arrival and
  departure at each reliability level, as seconds from the schedule, in **`standard`**, **`safe`** and
  **`verySafe`**, each a **`StopLevelDelay`** (`arrivalDelay`, `departureDelay`: `Int?`, positive when late, nil
  when that side has no level prediction). They keep a routing response's level times current
  (`levelArrivalEpochMs`, `levelDepartureEpochMs`, a leg's `startLevel` and `endLevel`). Present on the stops ahead
  of a run Spider predicts from vehicle positions; nil on the others.

## 1.16.0

Targets Spider API contract 1.16. Additive.

### Added

- **`Leg.typicalStartArrivalDelaySeconds`** (`Int?`, never below 0): the history's arrival delay at the boarding
  stop at the requested `PlanOptions.reliability`, the same history as `typicalArrivalDelaySeconds` taken at the
  boarding stop, and equal to `TripStop.typicalArrivalDelaySeconds` for that stop at that level. It moves none of the
  leg's times. Nil without `reliability`, for a live trip, without history, and on a walk leg.

## 1.15.0

Targets Spider API contract 1.15. Breaking (the typical-delay rename and the `EstimatedDelays` shape), released as a
minor under contract waiver `reliability-arrival-departure`.

### Added

- **Level times.** With a `reliability`, arrivals use the history's late side (p50/p70/p90) and departures its early
  side; a live trip's are predicted from the stops its vehicle has passed. `Departure` and `TripStop` gain
  **`levelArrivalEpochMs`** and **`levelDepartureEpochMs`** (`Int64?`); `Leg` gains **`startLevel`** and
  **`endLevel`** (ISO-8601 `String?`; the time to be at the stop by, and the arrival at the level) with
  **`startLevelDelaySeconds`** and **`endLevelDelaySeconds`** (`Int?`, the difference from the schedule). Nil
  without `reliability`, on a canceled trip, and for a live trip at a passed stop or without a level prediction.
- **`typicalDepartureDelaySeconds`** (`Int?`, never above 0) on `Leg`, `Departure` and `TripStop`: how early the trip
  departs at the level, from history. Nil for a live trip, like `typicalArrivalDelaySeconds`.
- **`LevelDelays`**: `arrivalDelaySeconds` (`Int`, never below 0) and `departureDelaySeconds` (`Int?`, never above 0,
  nil when the history has no early side at the stop).

### Changed

- **`Departure.typicalDelaySeconds` and `TripStop.typicalDelaySeconds` are renamed `typicalArrivalDelaySeconds`.**
- **`EstimatedDelays`** is now `standard`, `safe` and `verySafe`, each a `LevelDelays`, replacing `standardSeconds`,
  `safeSeconds` and `verySafeSeconds`.
- **Planning with `PlanOptions.reliability`** boards only trips whose level departure the rider makes, arrives at the
  level arrival, and holds a transfer only when the feeder's level arrival plus the walk makes the next level
  departure. The scheduled and estimated times stay the schedule and realtime.

## 1.14.0

Targets Spider API contract 1.14.

### Added

- **`TripProgress.type`** (`TripProgressType`): `.measured` for the vehicle's latest measured position (at most one
  cache window old, or at the trip's last stop), `.estimated` for the vehicle placed at `timestampEpochMs` on the
  run's forecast times (the stop-time updates' times, the timetable where they give none), so progress keeps moving
  between positions, and is given for a run Spider hasn't measured. An unrecognized value maps to `.unknown`.
- **`TripProgress.lastMeasured`** (`TripMeasurement?`): Spider's latest measurement of the vehicle on the run, however
  old, with `stopSequence` and `timestampEpochMs`; the same stop and time as the progress when `.measured`. Nil when
  Spider has never measured the run. An estimate starts from it, never goes back behind it and never passes the
  trip's last stop; the stops before `lastMeasured.stopSequence` (and that stop once departed) are the ones left.

### Changed

- **`TripProgress.timestampEpochMs`** is the measured position's time when `.measured`, the time of the estimate when
  `.estimated`. **`TripProgress.fraction`**, when estimated, is the share of the hop's forecast time elapsed.
- **`TripUpdate.progress`** is now also given between positions and for unmeasured runs; it is nil while the run is
  quiet (no position nor producer trip update for 300 s, unless it has reached its last stop), before its vehicle
  reaches its first stop, and for a canceled run.

## 1.13.0

Targets Spider API contract 1.13.

### Added

- **`TripUpdate.progress`** (`TripProgress?`): where the run's vehicle is along the trip, as Spider measures it from
  the vehicle's positions on the trip's path, for drawing the vehicle on the trip. **`TripProgress`** carries
  `stopSequence` (the stop the vehicle is at or last left, the routing trip's `stopPosition`), `departed` (false at
  that stop, true once it has left it), `fraction` (0 to 1 of the way to the next stop, 0 while not departed, nil
  when the path doesn't place both stops) and `timestampEpochMs` (the vehicle position it is measured from). The
  stops it has left carry the times measured there, or `NO_DATA`, never a prediction. Nil while Spider doesn't track
  the run.

## 1.12.0

Targets Spider API contract 1.12.

### Added

- **`RoutePreferences.modeReluctance`** (`[TransitMode: Double]?`): a multiplier on the time spent riding each listed
  transit mode, from 0.1 to 100000 (above 1 avoids the mode, below 1 favours it; a mode not listed keeps 1). It
  restricts no mode, and a mode `excludedTransitModes` names stays excluded. Sent by `plan`, `planStream`,
  `planStreamNext` and `planStreamPrevious`; `planNext` / `planPrevious` resend it. Without `allowedTransitModes` it
  goes out as `modes.transit.costs` (beside `exclude` when modes are excluded), in `TransitMode` declaration order;
  with them, `costs` is never sent: each allowed mode carries its own `modes.transit.transit[].cost.reluctance`, and a
  reluctance for a mode not allowed is dropped. `.walk`, `.unknown` and the other non-transit modes are ignored, and
  nil or empty sends nothing. A value outside the range or not finite fails as `.badRequest` (field
  `modes.transit.costs.reluctance`, or `modes.transit.transit.cost.reluctance` with an allowed list) without a
  request.
- **`ParentStation`** (`gtfsId`, `name`): the station a stop belongs to (GTFS `parent_station`); its `gtfsId` is a
  station id that a plan's `Location.stop` and `departures` accept.
- **`Leg.fromParentStation`** / **`Leg.toParentStation`**: the station of the leg's boarding / alighting stop, on
  `plan` and the `planStream` calls alike. Nil when the stop has none and where the leg end is no stop.
- **`TripStop.parentStation`**: the station of each stop of `trip`; nil when the stop has none.
- **`stopDepartures(_:numberOfDepartures:startTime:timeRangeSeconds:reliability:excludedModes:)`**: the same call and
  parameters as `departures`, returning a `StopDepartures` with the stop's or station's `gtfsId`, `name`,
  `wheelchairBoarding`, `parentStation` and the `departures`. `parentStation` and `wheelchairBoarding` are nil for a
  station's departures, and `parentStation` for a stop without one. An id that resolves to no stop or station is
  `.notFound`, as in `departures`, which keeps its signature and result.
- **`RoutePreferences`** and **`PlanOptions.preferences`**: the contract's routing preferences the SDK didn't
  expose, sent by `plan`, `planStream`, `planStreamNext` and `planStreamPrevious`; `planNext` / `planPrevious` resend
  them. `walkSpeed`, `walkReluctance` and `boardCost` go under `preferences.street.walk`, `transferCost` and
  `transferSlackSeconds` under `preferences.transit.transfer` (beside `maximumTransfers` from `maxTransfers`),
  `waitReluctance` and `boardSlackSeconds` under `preferences.transit.board`, `alightSlackSeconds` under
  `preferences.transit.alight`, and `excludedRoutes` / `excludedAgencies` (feed-prefixed ids) as one
  `preferences.transit.filters` exclusion. Slacks are whole seconds, sent as ISO-8601 (`PT90S`).
- Each member left nil keeps the environment's default, and empty exclusions exclude nothing, so
  `RoutePreferences()` sends the same body as no preferences. A value outside the contract's fixed range (a walking
  speed under 0.1 or not finite, a multiplier outside 0.1 to 100000, a cost outside 0 to 1000000, a slack outside 0
  to 3600 seconds) fails as `.badRequest` for its contract path, such as `preferences.transit.board.slack`, without a
  request.
- **`PlanOptions.transitOnly`** (default false): leaves out every itinerary without a transit leg, such as walking the
  whole way, on every plan call, alongside `allowedTransitModes` or `excludedTransitModes`. Sent as
  `modes.transitOnly` only when true. The contract's `directOnly` stays unexposed.
- **`plan(_:numberOfItineraries:)`**: the most itineraries the page holds, from 1 up to the environment's itinerary
  limit, rejected and never clamped by the API; nil means the limit. `planNext(_:)` / `planPrevious(_:)` keep the
  size the route was asked with, and `planNext(_:numberOfItineraries:)` / `planPrevious(_:numberOfItineraries:)`
  change it for that page and the pages after it. Sent as `first` on the first page and after a cursor, as `last`
  before one. `planStream` sizes itself by `targetResults` and doesn't take it.
- Every new parameter has a default, so existing callers compile unchanged.

## 1.11.0

Targets Spider API contract 1.11.

### Added

- **`TripVehicle`**: the vehicle running a trip run and its features, one type wherever a run is read: `id`
  (feed-prefixed, the same string as `LiveVehicle.vehicleId`), `label`, `wheelchairAccessible` (`WheelchairBoarding`:
  `.possible`, `.notPossible`, nil when the feed doesn't say), `airConditioning`, `wifi` and `cardPayment`, each nil
  when the feed doesn't say. Its `wheelchairAccessible` is the vehicle's realtime access, separate from the
  timetable's `Departure.wheelchairAccessible` and `TripDetails.wheelchairAccessible`.
- **`Leg.vehicle`**, **`Departure.vehicle`** and **`TripDetails.vehicle`**: the vehicle running the leg's,
  departure's or trip's run, so a board, an itinerary (`plan` and the `planStream` calls alike) or a trip view can
  show its features without a realtime call. Nil on a walk leg and until a vehicle is matched to the run.
- **`TripUpdate.vehicle`**: the vehicle the feed names for the trip run; nil when the update names none.

## 1.10.0

Targets Spider API contract 1.10.

### Added

- **`departures(_:…, excludedModes:)`**: leaves out every departure whose `mode` is listed, sent as `excludeModes`.
  The API drops them before it counts `numberOfDepartures`, so the board still holds up to `numberOfDepartures`
  departures of the other modes, and so does each later board paged by `startTime`. Empty leaves out nothing;
  `.walk` and `.unknown` aren't transit modes and are ignored.
- **`PlanOptions.excludedTransitModes`**: the modes no itinerary may ride, sent as `modes.transit.exclude` by
  `plan`, `planStream`, `planStreamNext` and `planStreamPrevious`; `planNext` / `planPrevious` resend it. Every
  other mode stays usable, including one the API adds later. Empty is no filter, and `.walk` and `.unknown` are
  ignored, as in `allowedTransitModes`. It's an alternative to `allowedTransitModes`: both non-empty fails as
  `.badRequest` with field `modes.transit` (`modes.transit is invalid`) without a request, the field and wording
  the API uses.
- **`LiveVehicle.startTime`**: the start time of the trip run the vehicle is on, as the feed's GTFS-RT `start_time`
  gives it (`HH:MM:SS`, may exceed `24:00:00`), which tells apart the runs of a frequency-based trip; nil when the
  feed gives none.
- **`LiveVehicle.wheelchairAccessible`** (`WheelchairBoarding`, as on routing: `.possible`, `.notPossible`, nil when
  the feed doesn't say or says `UNKNOWN`), **`airConditioning`**, **`wifi`** and **`cardPayment`**: the features of the
  vehicle the feed reports for the trip, each nil when the feed doesn't say.
- **`vehicleForTrip(_:serviceDate:startTime:)`** and **`pollVehicleForTrip(_:serviceDate:startTime:intervalMs:)`**:
  `startTime` picks the run of a frequency-based trip; nil answers the run with the earliest start time, as before.
- **`tripUpdates(serviceDate:tripIds:)`** and **`pollTripUpdates(serviceDate:tripIds:intervalMs:)`**, on
  `GET /realtime/v1/trip-updates`: one `TripUpdate` per trip run, with its `startTime`, the schedule deviation
  `delays` gave, and the trip modifications (detours) that select it. `TripUpdates.updateFor(tripId:startTime:)`
  finds a run. **Experimental:** `TripUpdate.modifications` (`TripModification`, `StopSelector`,
  `ReplacementStop`) follow GTFS-RT trip modifications, which GTFS-RT itself marks experimental; a modification's
  `shape` is decoded to points.
- **`trip(_:serviceDate:reliability:startTime:)`** and **`estimatedDelays(_:serviceDate:stopPosition:startTime:)`**:
  `startTime` picks the run of a frequency-based trip, the value `LiveVehicle.startTime` and `TripUpdate.startTime`
  carry; nil or empty answers the trip's first run. A malformed non-empty start time (not `H:MM:SS` or `HH:MM:SS`)
  fails as `.badRequest` (field `startTime`) without a request, here and on `vehicleForTrip`.

### Deprecated

- **`delays(serviceDate:tripIds:)`** and **`pollDelays(serviceDate:tripIds:intervalMs:)`**: `GET
  /realtime/v1/delays` is deprecated in favour of `GET /realtime/v1/trip-updates`. They keep working unchanged until
  the endpoint is retired with notice, no earlier than 2027-05-24. Move to `tripUpdates` / `pollTripUpdates`.

## 1.9.0

Targets Spider API contract 1.9.

### Added

- **`PickupDropoffType`**: whether and how a rider boards or alights at a stop, from GTFS `pickup_type` /
  `drop_off_type`: `.scheduled`, `.notPossible`, `.callAgency`, `.coordinateWithDriver` (a stop on request) and
  `.unknown` for a value added later.
- **`Leg.pickupType` and `Leg.dropoffType`**: how the rider boards at the leg's boarding stop and alights at its
  alighting stop. An app can mark an "on request" stop, where the rider signals the driver to stop
  (`.coordinateWithDriver`), or one that needs a call to the agency first (`.callAgency`). `.scheduled` on a walk leg
  and where the rider stays on board an interlined vehicle.
- **`Departure.pickupType` and `Departure.dropoffType`**: the same for a departure. `pickupType` is never
  `.notPossible`: a departure nobody can board is left out of the board.
- **`TripStop.pickupType` and `TripStop.dropoffType`**: the same for every stop of a trip, so a trip view can show
  which stops are on request. Nil when the stop is canceled: the trip is canceled or realtime skips the stop.

## 1.8.0

Targets Spider API contract 1.8.

### Added

- **`PlaceHit.stop`**: a `.stop` hit carries its stop as a `Stop`, mapped the same way stop search maps its hits
  (`gtfsId`, `code`, `wheelchairBoarding`, `modes`, coordinates and admin labels). Nil for every other type.

### Removed

- **`Stop.locationType`**: contract 1.8 dropped it from stop search before launch. A station's platforms are still
  folded into it.

## 1.7.1

Targets Spider API contract 1.7.

### Removed

- **`PlaceType.street`**: place search no longer returns streets. A query with a house number lists individual
  addresses; a query without one lists stops, municipalities and points of interest, and no addresses. A `street`
  hit, should one arrive, maps to `.unknown` like any other unrecognized kind.

## 1.7.0

Targets Spider API contract 1.7.

### Added

- **`client.places`**: place search over the environment's service area. `SpiderPlaces.search(_:near:limit:)`
  takes the search text, an optional `GeoPoint` to rank the nearer of equally good matches first, and `limit`
  (1 to 20, default 10; outside that range it fails as `.badRequest` without a request). It returns `[PlaceHit]`,
  best first: `id`, `type`, `name`, `lat`/`lon`, `category`, the same admin labels a `Stop` carries, and
  `distance` in metres when `near` was passed. A query with a house number lists individual addresses.
- **`PlaceType`**: `.stop`, `.address`, `.street`, `.place` (a municipality), `.poi` and `.unknown` for a kind
  added later. A `.stop` hit's `id` is the stop id routing takes.
- **`SpiderClientOptions.places`**: the surface's own retry options, like `stops`.

## 1.6.0

Targets Spider API contract 1.6.

### Added

- **`SpiderRouting.estimatedDelays(_:serviceDate:stopPosition:)`**: the recorded delay at one stop of a trip run
  (`stopPosition` is a `TripStop.stopPosition`) at each level, as `EstimatedDelays` (`standardSeconds`,
  `safeSeconds`, `verySafeSeconds`). History only, so it is there for a live trip too. Nil when the trip, the stop
  position or the history is unknown.
- **`reliability` on `departures` and `trip`**: the level `typicalDelaySeconds` is given at.
- **`LiveVehicle.serviceDate`**: the service date of the trip run the vehicle is on.

### Changed (breaking)

- **`typicalDelaySeconds` is nil unless `reliability` is passed** on `departures` and `trip`; it was the median.
- **A trip run is a trip id plus its service date.** `trip(_:serviceDate:)` requires `serviceDate` (there is no
  "today"), and so do `vehicles(serviceDate:tripIds:)`, `vehicleForTrip(_:serviceDate:)`, `pollVehicles` and
  `pollVehicleForTrip`. Pass a `Leg`'s or `Departure`'s `serviceDate`; a malformed one fails as `.badRequest`
  without a request.
- **`TripDetails.serviceDate` is non-optional**: the requested date.

## 1.5.0

Targets Spider API contract 1.5.

### Added

- **`RoutingErrorCode.noDirectModeConnection`, `.noTransitConnectionInSearchWindow` and `.outsideBounds`**: the
  enum now has all eight codes the router reports. A coordinate outside the area the router covers is
  `.outsideBounds` on `.from` or `.to`, and one with no street near enough to link to is `.locationNotFound`.
  A search that ran but kept no transit itinerary in the window says why in `Route.routingErrors` (and a stream's
  `done.routingErrors`): `.noTransitConnectionInSearchWindow`, or `.walkingBetterThanTransit` when walking beat
  every transit itinerary found. Each case documents its meaning and `inputField`.

### Changed

- **`visit` and `passThrough` via locations may be mixed in one plan or stream**, in the order given. Contract 1.4
  answered a mix with a 400 `via is invalid`.
- Doc comments follow contract 1.5: what a pass-through counts as, coordinates rounded to 7 decimals,
  `wheelchairAccessible`'s rules, and `Leg.realtimeState` being `.scheduled` on a walk leg.

## 1.4.0

Targets Spider API contract 1.4.

### Added

- **`TripStop.stopPosition`, `Departure.stopPosition`, `Leg.fromStopPosition` and `Leg.toStopPosition`**: a stop's
  position in its trip. A departure, or a leg's boarding and alighting stop, finds its `TripStop` by an equal
  `stopPosition`, also on a trip that visits one stop twice.
- **`TripStop.geometryIndex`**: the index into `TripDetails.geometry` of where the stop sits on the trip's line;
  nil when the trip has no geometry or the stop has no point on it.

### Changed

- **`Leg.geometry` and `TripDetails.geometry` decode at precision 1e6**, the precision the router encodes them at:
  points land within about 0.1 m instead of 1 m, so a stop's point on the line (`geometryIndex`) is where the
  router cut it. Earlier SDK versions misplace the lines of such a router.

## 1.3.0

Targets Spider API contract 1.3: strict request bounds and exact response nullability.

### Breaking

- **Delays are one service date per call, over `GET /realtime/v1/delays`.**
  `delays(byServiceDate:)` and `delays(_:serviceDate:)` are replaced by
  `delays(serviceDate: String, tripIds: [String]) async throws -> SpiderResult<TripDelays>`, and the
  `pollDelays` overloads by `pollDelays(serviceDate:tripIds:intervalMs:)`.
  - Ids are de-duplicated and sorted, so equal requests produce one URL and share the cache.
  - Fails as `.badRequest` (field `tripIds`) without a request: no ids (`is required`), a blank id
    (`is invalid`), more than 50 distinct ids (`is out of range`). A malformed date stays `serviceDate is invalid`.
  - `TripDelays` is flat: `serviceDate`, `delays`, `missing`, `freshness`. `ServiceDateDelays` and `groups` are
    gone; `delayFor(tripId:serviceDate:)` is now `delayFor(tripId:)`.
- **Realtime ids are feed-prefixed** (`<feedId>:<id>`), exactly as routing returns them; pass them through.
- **`SpiderErrorCode.queryRetired` is removed.** HTTP 410 is no longer special; it maps like any other status.
- **`RoutingErrorCode.noTransitConnectionInSearchWindow` and `.outsideBounds` are removed.**
- **Nullability follows the contract.** Now non-optional:
  - `Itinerary.start`, `end`, `waitingTimeSeconds`; `Route.searchDateTime`.
  - `Leg.mode`, `realtimeState`, `fromName`, `toName`, `distanceMeters`; `Leg.durationSeconds` is an `Int`.
  - `Departure.realtimeTimeEpochMs` (the scheduled time without realtime), `realtimeState`, `tripGtfsId`,
    `routeGtfsId`, `mode`, `stopGtfsId`.
  - `TripDetails.routeGtfsId`, `mode`; `TripStop.lat`, `lon` and its four epoch times.
  - `Stop.lat`, `lon`.
  - `LiveVehicle.tripId`, `latitude`, `longitude`; `TripDelay.tripId`; `ServiceAlert.id`.
- **`FeedFreshness.staleSeconds` is an `Int?`.**

## 1.2.0

Targets Spider API contract 1.2. Routing moves from persisted GraphQL queries to REST, and every routing, stop
and realtime call moves to a `/v1` path. The calls are made the same way as in 1.1; the changes are below.

Once the API serves contract 1.2, SDK 1.1 and earlier stop working: the paths they call are no longer served.

### Changed

- **Routing, stop and realtime calls go to `/v1` paths.** Routing is REST: `plan` / `planNext` / `planPrevious`
  POST a JSON body to `/routing/v1/plan`, the plan stream to `/routing/v1/plan-stream`, `departures` to
  `/routing/v1/departures` and `trip` to `/routing/v1/trip`. Stop search calls `/stops/v1/search`, and realtime
  `/realtime/v1/vehicles`, `/realtime/v1/vehicles/by-trip/{id}`, `/realtime/v1/delays` and `/realtime/v1/alerts`.
- **Every HTTP 410, on any surface, is `.queryRetired`**: the API no longer serves the part this SDK version calls.
- **`SpiderError.field` on a `.badRequest`** is the server's `field` when the body has one: a dot path from the
  request body's root (e.g. `preferences.transit.transfer.maximumTransfers`). Otherwise it is the field a
  `<field> is required|invalid|out of range|not allowed` message names, dot paths included.
- **A via visit to a coordinate fails before any request**, as `.badRequest` `via is invalid` (field `via`), the
  answer the server always gave. Visit a stop: `.visit(.stop(id), minimumWaitSeconds:)`.
- **A via visit's `minimumWaitSeconds` is 0 to 3 600 (1 h)**; outside that it fails as `.badRequest`
  `via.visit.minimumWaitTime is out of range` (field `via.visit.minimumWaitTime`) without a request.
- **Plan streams.** A stream that ends before its `.done` (the connection dropped) ends with a `.failure`
  (`.network`), the same failure a dropped batch call gets. Events this SDK doesn't know are skipped, so new
  events are additive. A malformed event's `.failure` is the last event of its stream.
- **The plan-limit refusals** (`.planningLimitReached`, `.agreementInactive`) are recognised by the body's `code`
  as well as its `error`.
- **`serverCode` no longer carries `persisted_query_rejected`** (HTTP 403): the API no longer sends it.

### Deprecated

Removal candidates for 2.0:

- `RouteEdge.cursor` is always `"NoCursor"`. Page with `Route.pageInfo` (`planNext` / `planPrevious`).
- `Itinerary.accessibilityScore` and `Leg.accessibilityScore` are always nil.

## 1.1.0

Targets Spider API contract 1.1.

### Added

- **`PlanOptions.reliability`** (`Reliability`: `.standard`, `.safe`, `.verySafe`) for `plan` and `planStream`:
  each leg's arrival is planned with the trip's typical delay at that stop, the median at `.standard`, the 70th
  percentile at `.safe`, the 90th at `.verySafe`. Boarding keeps the scheduled departure, and a trip with live
  realtime uses its realtime times. Nil (the default) plans on the timetable alone.
- **Typical delays.** `Leg.typicalArrivalDelaySeconds`: the delay planned onto the leg's arrival at the requested
  reliability, nil without one. `Departure.typicalDelaySeconds` and `TripStop.typicalDelaySeconds`: the usual
  delay at the stop for that trip, the median for the service date's day type. All come from the environment's
  realtime history and are nil when there is none.
- **`Leg.interlineWithPreviousLeg`**: true when the rider stays on the same vehicle from the previous leg, which
  carries on as another trip, often under another line number. That change is not counted in
  `numberOfTransfers`.

### Changed

- Requests use the contract 1.1 persisted queries. The 1.0 queries stay served until 2027-07-01.

## 1.0.0

Targets Spider API contract 1.0. The first stable release: from here on, breaking changes need a new major.

### Changed

- **`planStream` / `planStreamNext` / `planStreamPrevious` require `targetResults:` and `maxWindowMinutes:`.**
  There is no SDK default; `maxWindowMinutes` must be at least 120.
- **`PlanStreamEvent.done` carries `PlanStreamEvent.Done`**: `pageInfo` (the continuation cursors) and
  `routingErrors`, shaped as in `plan` and empty when there are none. A `LOCATION_NOT_FOUND` names `.from`,
  `.to` or `.via` in `inputField`.
- **`WheelchairBoarding` and `BikesAllowed` gain `.unknown`**, like the other decoded enums (`TransitMode`,
  `RealtimeState`, `RoutingErrorCode`, `InputField`, `OccupancyStatus`): a value this SDK version doesn't know
  decodes to `.unknown` instead of nil. `NO_INFORMATION` / `NO_DATA_AVAILABLE` stay nil. An exhaustive `switch`
  needs the new cases.
- **HTTP 400 is `.badRequest`** (it was `.unknown`), with `field` set when the server's message names one.
- **Invalid input is rejected before any request**, as `.badRequest` naming only the field (e.g.
  `maxWindow is out of range`): a stream window under 2 h (`maxWindow`), a departures `timeRangeSeconds` outside
  1–86 400 (`timeRange`), more than 50 realtime trip ids across all service dates (`tripIds`), a
  `StopFilter.limit` outside 1–50 (`limit`), a via pass-through without 1–10 stop ids or a visit wait outside
  0–86 400 s (`via`), or a malformed `serviceDate` in `trip` or `delays` (`serviceDate is invalid`). Nothing is
  clamped.
- **Defaults are always sent.** `departures` sends 30 departures over 24 h unless told otherwise, and
  `timeRangeSeconds` is a non-optional `Int` (default 86 400). `StopFilter.limit`, `near(…limit:)` and
  `within(…limit:)` take a non-optional `Int` (default 20). Drop any explicit `nil`.
- An unknown persisted-query id (403 `persisted_query_rejected`) stays `.unauthorized` and keeps the gateway's
  message.

### Added

- **`SpiderErrorCode.queryRetired`** (`query_retired`) for a persisted query the API no longer serves
  (HTTP 410).
- **`SpiderErrorCode.planningLimitReached`** (`planning_limit_reached`) when the project has reached the
  trip-planning limit its plan includes: trip planning (`plan`, `planStream`) is refused, the other calls keep
  working.
- **`SpiderErrorCode.agreementInactive`** (`agreement_inactive`) when the project's agreement is not active:
  every call made with the key is refused.
  Both come from the response body's code whatever the HTTP status, on every surface (including a plan stream
  refused before it starts). A `vehicleForTrip` 404 carrying one of them is that error, not "no vehicle". The
  message is the body's, with `trip planning limit reached` / `agreement is not active` when the body has none,
  and the error carries `httpStatus` and `serverCode`. A 403 without one of these codes stays `.unauthorized`.
  An exhaustive `switch` on `SpiderErrorCode` needs the three new cases.
- **Display fields.** `Leg`: `routeGtfsId`, `routeColor`, `routeTextColor`, `fromPlatformCode`,
  `toPlatformCode`, `fromZoneId`, `toZoneId`. `Departure`: `routeGtfsId`, `routeColor`, `routeTextColor`,
  `stopGtfsId`, `platformCode`, `wheelchairAccessible`. `TripDetails`: `routeGtfsId`, `routeColor`,
  `routeTextColor`, `wheelchairAccessible`. `TripStop`: `platformCode`, `zoneId`. Colours are the feed's GTFS
  hex without `#`.
- **`Departure.serviceDate` and `TripDetails.serviceDate`** (ISO `YYYY-MM-DD`): the GTFS service date the trip
  runs on. A departure after midnight on a night line belongs to the previous day's service; pass this value to
  `delays`.
- **Stops:** `Stop.code`, `Stop.locationType`, `Stop.wheelchairBoarding`, `Stop.modes`, and
  `StopFilter.modes` (stops served by at least one of the modes). Search text also matches a stop's code, town
  and district.

### Removed

- `SpiderContractMismatchError`: a gateway declaring another contract major is no longer an error.
- The departures filter that dropped rows whose headsign equals the stop name.

### Fixed

- `planStream` yields every record. `bytes.lines` dropped the blank lines that end each SSE record, so the
  records merged and the stream yielded nothing.
- A `planStream` answered with a 200 JSON GraphQL error (a missing required variable) ends with `.badRequest`
  naming the field, instead of ending without an event.

## 0.7.1

### Changed

- The streaming plan surface is reshaped around cursor continuation. `planStream(_:targetResults:maxWindowMinutes:)`
  streams the initial window; `planStreamNext(_:targetResults:maxWindowMinutes:after:)` and
  `planStreamPrevious(_:targetResults:maxWindowMinutes:before:)` continue forward/backward from a raw cursor
  string. `PlanStreamEvent` is now three variants — `.result([Itinerary])` (a batch of finalized itineraries as
  the sweep advances), `.done(RoutePageInfo)` (terminal; carries the continuation cursors `endCursor` /
  `startCursor` and `hasNextPage` / `hasPreviousPage`), and `.failure(SpiderError)` (terminal, yielded not
  thrown). Read `done.pageInfo` to decide whether and how to continue.

### Removed

- `planUntil` / `planNextUntil` / `planPreviousUntil` — the client-side window-walkers. Drive the sweep with
  `planStream` plus `planStreamNext` / `planStreamPrevious`, continuing from the terminal `.done` page's cursors.

## 0.7.0

Syncs to Spider API contract 0.7 and brings the SDK to parity with the reference SDKs.

### Added

- `SpiderRouting.planStream(...)` — streams itineraries over Server-Sent Events as the router sweeps
  the search window forward, emitting `PlanStreamEvent` values (`.chunk` / `.page` / `.done`, or a
  terminal `.failure`) instead of one batched page. Each `.chunk`'s legs carry the same realtime
  delays as the one-shot `plan`; `targetResults` / `maxWindowMinutes` pace the sweep and
  `after` / `before` continue from a prior `.page`'s cursors. Cold and cancellable, and it never
  throws — failures arrive as a terminal `.failure` event.
- `Leg` now surfaces realtime data: `startEstimated` / `endEstimated`, `startDelaySeconds` /
  `endDelaySeconds` (positive = late, negative = early), `isRealtime`, `realtimeState`, `serviceDate`,
  and the endpoint stop ids `fromGtfsId` / `toGtfsId`.
- `SpiderClient.warmup()` — pre-warms the connection to the environment API host so the first real
  call rides an already-open TLS connection instead of paying the ~0.6s cold-connect cost. Issues one
  `GET /ping` (authenticated with the client apikey) through the SDK's shared `URLSession`;
  best-effort (never throws), returns the measured elapsed seconds. Call at app start or on
  foreground, fire-and-forget.

### Changed

- **Realtime `delays` now resolves per trip instance** (breaking). A GTFS-RT delay is bound to a
  `(tripId, serviceDate)` instance, so `SpiderRealtime.delays` takes the service date each trip runs
  on — `delays(byServiceDate:)` (or `delays(_:serviceDate:)` for a single day) — and returns
  `TripDelays.groups: [ServiceDateDelays]`, looked up per instance via `delayFor(tripId:serviceDate:)`.
  `serviceDate` is the GTFS service date `YYYYMMDD`, taken from the plan leg (not the departure clock —
  GTFS times can exceed 24:00). The request is now a grouped POST; `pollDelays` mirrors the new
  signatures. The old flat `delays(_:)` / `pollDelays(_:)` are removed.
- The client apikey is applied once per client (through the shared `Transport` request builder)
  instead of per call, and the warm-up `/ping` probe now carries it (the gateway `/ping` route is
  moving keyless → keyed).

### Fixed

- `maxTransfers` now maps to the router's boarding count (`maximumTransfers = transfers + 1`). The
  router indexes legs with leg 0 as the initial access (walk, or nothing), so passing the caller's
  transfer count verbatim made `maxTransfers` 0 and 1 behave identically. Now `0` means direct,
  `1` allows one transfer, and so on.

## 0.1.0 — 2026-08-22

Initial public pre-release; targets Spider API contract 0.1.

This is a pre-1.0 release: the API surface is not yet stable and may change in
backward-incompatible ways before 1.0.

Covered surfaces:

- Trip planning (`planConnection`)
- Stop departures
- Single-trip lookup
- Stop text and geographic search
- Realtime vehicles, delays, and alerts
