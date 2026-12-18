import Foundation
import SpiderSDK

/// Construct a client to reach the routing surface.
func routingSetup() -> SpiderClient {
    // [START setup]
    let client = SpiderClient(
        baseURL: "https://your-env-slug.api.tiducto.eu",
        apiKey: "your-api-key"
    )
    // [END setup]
    return client
}

/// Plan a trip and walk the itineraries and their legs.
func planTrip(client: SpiderClient) async throws {
    // [START planTrip]
    // The recommended shape: a departure time plus a search window, not "N results from now".
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        departAt: Date(),
        searchWindowMinutes: 60
    ))

    switch result {
    case .success(let route):
        for edge in route.edges {
            let itinerary = edge.itinerary
            print("\(itinerary.start) → \(itinerary.end), \(itinerary.numberOfTransfers) transfers")
            for leg in itinerary.legs {
                let mode = leg.mode.rawValue
                let route = leg.routeShortName ?? "walk"
                print("  \(mode) \(route): \(leg.fromName) → \(leg.toName) (\(leg.durationSeconds)s)")
            }
        }
    case .failure(let error):
        print("plan failed: \(error.message)")
    }
    // [END planTrip]
}

/// Plan for a specific departure time instead of "now".
func planForTime(client: SpiderClient) async throws {
    // [START planForTime]
    let inOneHour = Date().addingTimeInterval(60 * 60)
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        departAt: inOneHour,
        searchWindowMinutes: 30
    ))
    // [END planForTime]
    _ = result
}

/// List the next departures from a stop, reading both the scheduled and the live realtime fields.
func departures(client: SpiderClient) async throws {
    // [START departures]
    let result = try await client.routing.departures("U123Z1", numberOfDepartures: 5)
    if case .success(let departures) = result {
        for departure in departures {
            // The realtime time equals the scheduled one until the trip is tracked.
            let scheduled = Date(timeIntervalSince1970: Double(departure.scheduledTimeEpochMs) / 1000)
            let route = departure.routeShortName ?? departure.routeLongName ?? "?"
            let mode = departure.mode.rawValue
            print("\(mode) \(route) → \(departure.headsign ?? "?") at \(scheduled)")

            if departure.isRealtime {
                let live = Date(timeIntervalSince1970: Double(departure.realtimeTimeEpochMs) / 1000)
                print("  live \(departure.realtimeState.rawValue): now \(live) (trip \(departure.tripGtfsId))")
            }
        }
    }
    // [END departures]
}

/// Page forward: fetch the next page of itineraries after the first result.
func laterItineraries(client: SpiderClient) async throws {
    // [START laterItineraries]
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747)
    ))

    switch result {
    case .success(let firstPage):
        // planNext returns nil when there is no further page.
        guard let next = try await client.routing.planNext(firstPage) else {
            print("No later itineraries — that was the last window")
            return
        }
        switch next {
        case .success(let laterPage):
            for edge in laterPage.edges {
                print("\(edge.itinerary.start) → \(edge.itinerary.end)")
            }
        case .failure(let error):
            print("next page failed: \(error.message)")
        }
    case .failure(let error):
        print("plan failed: \(error.message)")
    }
    // [END laterItineraries]
}

/// Stream itineraries as the router sweeps the window, then continue forward from the terminal page's cursor.
func streamItineraries(client: SpiderClient) async throws {
    // [START streamItineraries]
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        departAt: Date()
    )

    // planStream emits `.result` batches as itineraries finalize, then a terminal `.done` (or `.failure`).
    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        switch event {
        case .result(let itineraries):
            for itinerary in itineraries {
                print("\(itinerary.start) → \(itinerary.end), \(itinerary.numberOfTransfers) transfers")
            }
        case .done(let done):
            // A search that found nothing says why here, as a batch plan's routingErrors do.
            for routingError in done.routingErrors {
                print("no result: \(routingError.code)")
            }
            print("done · more later: \(done.pageInfo.hasNextPage)")
        case .failure(let error):
            print("stream failed: \(error.message)")
        }
    }
    // [END streamItineraries]
}

func streamMoreItineraries(client: SpiderClient) async throws {
    // [START streamMoreItineraries]
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        departAt: Date()
    )

    // Stream the first window, keeping the terminal page to continue from.
    var pageInfo: RoutePageInfo?
    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        if case .done(let done) = event {
            pageInfo = done.pageInfo
        }
    }

    // Continue forward only when the terminal page says there is more, using its endCursor.
    if let pageInfo, pageInfo.hasNextPage, let cursor = pageInfo.endCursor {
        for await event in client.routing.planStreamNext(options, targetResults: 5, maxWindowMinutes: 120, after: cursor) {
            if case .result(let itineraries) = event {
                for itinerary in itineraries {
                    print("later: \(itinerary.start) → \(itinerary.end)")
                }
            }
        }
    }
    // [END streamMoreItineraries]
}

func streamEarlierItineraries(client: SpiderClient) async throws {
    // [START streamEarlierItineraries]
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        departAt: Date()
    )

    // Stream the first window, keeping the terminal page to page backwards from.
    var pageInfo: RoutePageInfo?
    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        if case .done(let done) = event {
            pageInfo = done.pageInfo
        }
    }

    // Page backward only when the terminal page says there is an earlier window, using its startCursor.
    if let pageInfo, pageInfo.hasPreviousPage, let cursor = pageInfo.startCursor {
        for await event in client.routing.planStreamPrevious(options, targetResults: 5, maxWindowMinutes: 120, before: cursor) {
            if case .result(let itineraries) = event {
                for itinerary in itineraries {
                    print("earlier: \(itinerary.start) → \(itinerary.end)")
                }
            }
        }
    }
    // [END streamEarlierItineraries]
}

/// Look up a single trip's timetable.
func tripLookup(client: SpiderClient) async throws {
    // [START tripLookup]
    // A trip run is the trip id plus its GTFS service date — take it from a leg's or departure's `serviceDate`.
    let result = try await client.routing.trip("1:12345", serviceDate: "2026-01-01")
    if case .success(let trip) = result {
        for stop in trip.stops {
            let arrival = stop.scheduledArrivalEpochMs
            let departure = stop.scheduledDepartureEpochMs
            print("\(stop.name): arr \(arrival) / dep \(departure)")
        }
    }
    // [END tripLookup]
}

/// The recorded delay at one stop of a trip run, at each reliability level.
func estimatedDelays(client: SpiderClient) async throws {
    // [START estimatedDelays]
    let result = try await client.routing.estimatedDelays("1:12345", serviceDate: "2026-01-01", stopPosition: 3)
    switch result {
    case .success(let delays?):
        for (name, level) in [("p50", delays.standard), ("p70", delays.safe), ("p90", delays.verySafe)] {
            let departure = level.departureDelaySeconds.map { "\($0)s" } ?? "n/a"
            print("\(name): arrives \(level.arrivalDelaySeconds)s late, departs \(departure)")
        }
    case .success(nil):
        print("no delay history for this stop")
    case .failure(let error):
        print("estimatedDelays failed: \(error.message)")
    }
    // [END estimatedDelays]
}

/// Restrict the search to specific transit modes (here tram + subway only).
func planWithModes(client: SpiderClient) async throws {
    // [START planWithModes]
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        allowedTransitModes: [.tram, .subway]
    ))

    if case .success(let route) = result {
        for edge in route.edges {
            let modes = edge.itinerary.legs.map { $0.mode.rawValue }.joined(separator: " → ")
            print("\(edge.itinerary.durationSeconds / 60) min via \(modes)")
        }
    }
    // [END planWithModes]
}

/// Plan to arrive by a deadline instead of departing now.
func arriveBy(client: SpiderClient) async throws {
    // [START arriveBy]
    let deadline = Date().addingTimeInterval(2 * 60 * 60) // arrive within two hours
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        arriveBy: deadline,
        searchWindowMinutes: 60
    ))

    switch result {
    case .success(let route):
        for edge in route.edges {
            print("depart \(edge.itinerary.start) → arrive \(edge.itinerary.end)")
        }
    case .failure(let error):
        print("plan failed: \(error.message)")
    }
    // [END arriveBy]
}

/// Page backward: fetch the itineraries earlier than the first result.
func earlierItineraries(client: SpiderClient) async throws {
    // [START earlierItineraries]
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747)
    ))

    switch result {
    case .success(let firstPage):
        // planPrevious returns nil when there is no earlier page.
        guard let previous = try await client.routing.planPrevious(firstPage) else {
            print("No earlier itineraries — that was the first window")
            return
        }
        switch previous {
        case .success(let earlierPage):
            for edge in earlierPage.edges {
                print("\(edge.itinerary.start) → \(edge.itinerary.end)")
            }
        case .failure(let error):
            print("previous page failed: \(error.message)")
        }
    case .failure(let error):
        print("plan failed: \(error.message)")
    }
    // [END earlierItineraries]
}

/// Require the trip to stop at a via stop, dwelling at least five minutes there.
func planVia(client: SpiderClient) async throws {
    // [START planVia]
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        via: [.visit(.stop("1:U1234"), minimumWaitSeconds: 300)]
    ))

    if case .success(let route) = result {
        for edge in route.edges {
            print("\(edge.itinerary.numberOfTransfers) transfers, \(edge.itinerary.durationSeconds / 60) min via the stop")
        }
    }
    // [END planVia]
}

/// Plan a wheelchair-accessible trip and read the accessibility info off the result.
func wheelchairPlan(client: SpiderClient) async throws {
    // [START wheelchairPlan]
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        wheelchairAccessible: true
    ))

    if case .success(let route) = result {
        for edge in route.edges {
            let itinerary = edge.itinerary
            print("\(itinerary.start) → \(itinerary.end):")
            for leg in itinerary.legs {
                let boarding = leg.fromWheelchair == .possible ? "accessible" : "check locally"
                print("  \(leg.mode.rawValue) from \(leg.fromName) (\(boarding))")
            }
        }
    }
    // [END wheelchairPlan]
}

/// Set several optional request options at once — including the transfer cap and the search window.
func planWithOptions(client: SpiderClient) async throws {
    // [START planWithOptions]
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        departAt: Date().addingTimeInterval(30 * 60), // leave in half an hour
        allowedTransitModes: [.tram, .bus, .subway],  // empty (the default) means every mode
        maxTransfers: 1,                               // at most one transfer
        searchWindowMinutes: 90,                       // widen the window from the 60-minute default
        reliability: .safe                             // plan arrivals with the 70th-percentile delay
    ))

    if case .success(let route) = result {
        for edge in route.edges {
            print("\(edge.itinerary.durationSeconds / 60) min, \(edge.itinerary.numberOfTransfers) transfers")
        }
    }
    // [END planWithOptions]
}

/// Stream a plan for a specific departure time instead of "now".
func streamForTime(client: SpiderClient) async throws {
    // [START streamForTime]
    let inOneHour = Date().addingTimeInterval(60 * 60)
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        departAt: inOneHour
    )

    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        switch event {
        case .result(let itineraries):
            for itinerary in itineraries {
                print("\(itinerary.start) → \(itinerary.end)")
            }
        case .done:
            break
        case .failure(let error):
            print("stream failed: \(error.message)")
        }
    }
    // [END streamForTime]
}

/// Stream a plan that must arrive by a deadline instead of departing now.
func streamArriveBy(client: SpiderClient) async throws {
    // [START streamArriveBy]
    let deadline = Date().addingTimeInterval(2 * 60 * 60) // arrive within two hours
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        arriveBy: deadline
    )

    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        switch event {
        case .result(let itineraries):
            for itinerary in itineraries {
                print("\(itinerary.start) → \(itinerary.end)")
            }
        case .done:
            break
        case .failure(let error):
            print("stream failed: \(error.message)")
        }
    }
    // [END streamArriveBy]
}

/// Stream a plan restricted to specific transit modes (here tram + subway only).
func streamWithModes(client: SpiderClient) async throws {
    // [START streamWithModes]
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        allowedTransitModes: [.tram, .subway]
    )

    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        switch event {
        case .result(let itineraries):
            for itinerary in itineraries {
                print("\(itinerary.start) → \(itinerary.end)")
            }
        case .done:
            break
        case .failure(let error):
            print("stream failed: \(error.message)")
        }
    }
    // [END streamWithModes]
}

/// Stream a plan that must stop at a via stop, dwelling at least five minutes there.
func streamVia(client: SpiderClient) async throws {
    // [START streamVia]
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        via: [.visit(.stop("1:U1234"), minimumWaitSeconds: 300)]
    )

    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        switch event {
        case .result(let itineraries):
            for itinerary in itineraries {
                print("\(itinerary.start) → \(itinerary.end)")
            }
        case .done:
            break
        case .failure(let error):
            print("stream failed: \(error.message)")
        }
    }
    // [END streamVia]
}

/// Stream a wheelchair-accessible plan.
func streamWheelchair(client: SpiderClient) async throws {
    // [START streamWheelchair]
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        wheelchairAccessible: true
    )

    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        switch event {
        case .result(let itineraries):
            for itinerary in itineraries {
                print("\(itinerary.start) → \(itinerary.end)")
            }
        case .done:
            break
        case .failure(let error):
            print("stream failed: \(error.message)")
        }
    }
    // [END streamWheelchair]
}

/// Stream a plan with a transfer cap.
func streamWithLimits(client: SpiderClient) async throws {
    // [START streamWithLimits]
    let options = PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        maxTransfers: 2
    )

    for await event in client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120) {
        switch event {
        case .result(let itineraries):
            for itinerary in itineraries {
                print("\(itinerary.start) → \(itinerary.end)")
            }
        case .done:
            break
        case .failure(let error):
            print("stream failed: \(error.message)")
        }
    }
    // [END streamWithLimits]
}

/// Branch on the stable `SpiderError.code` taxonomy for programmatic error handling.
func handleRoutingErrors(client: SpiderClient) async throws {
    // [START handleErrors]
    let result = try await client.routing.plan(PlanOptions(
        origin: .coordinate(49.1951, 16.6068),
        destination: .coordinate(49.2246, 16.5747),
        departAt: Date(),
        searchWindowMinutes: 60
    ))

    switch result {
    case .success(let route):
        print("\(route.edges.count) itineraries")
    case .failure(let error):
        // `error.code` is the stable, language-agnostic category — branch on it, not on `message`.
        switch error.code {
        case .unauthorized:
            print("check your API key (HTTP \(error.httpStatus ?? 0))")
        case .badRequest:
            // A missing or out-of-range value, or a malformed via, named by `field`.
            print("invalid request on \(error.field ?? "input"): \(error.message)")
        case .planningLimitReached:
            print("the project has reached the trip-planning limit its plan includes")
        case .agreementInactive:
            print("the project's agreement is not active")
        case .rateLimited:
            print("slow down — too many requests")
        case .timeout:
            print("the gateway took too long; retry")
        case .network:
            print("no connection to the gateway")
        case .notFound:
            print("nothing matched this request")
        case .server:
            print("gateway error \(error.httpStatus ?? 0), code=\(error.serverCode ?? "?")")
        case .decoding:
            print("could not decode the response")
        case .unknown:
            print("unexpected failure: \(error.message)")
        }
    }
    // [END handleErrors]
}
