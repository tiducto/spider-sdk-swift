import XCTest
@testable import SpiderSDK
import SpiderContract

final class RoutingStreamTests: XCTestCase {
    // A `chunk` carries itinerary nodes; realtime delays ride on each leg's estimated{time,delay} +
    // realtimeState + realTime and must land on the domain Leg exactly as the batch plan maps them. The
    // frame's internal counters are dropped — a chunk surfaces only as `.result(itineraries)`.
    func testChunkMapsItinerariesToResultWithRealtimeDelays() {
        let data = """
        {
          "frontier": 1800, "found": 3, "finalized": 1,
          "results": [
            {
              "numberOfTransfers": 1,
              "start": "2026-07-15T08:00:00Z", "end": "2026-07-15T08:30:00Z", "duration": 1800, "waitingTime": 0,
              "legs": [
                {
                  "mode": "BUS",
                  "start": { "scheduledTime": "2026-07-15T08:00:00Z", "estimated": { "time": "2026-07-15T08:01:00Z", "delay": "PT60S" } },
                  "end":   { "scheduledTime": "2026-07-15T08:30:00Z", "estimated": { "time": "2026-07-15T08:32:00Z", "delay": "PT120S" } },
                  "realtimeState": "UPDATED", "realTime": true, "serviceDate": "2026-07-15",
                  "from": { "name": "Origin", "stop": { "gtfsId": "1:A", "wheelchairBoarding": "POSSIBLE" } },
                  "to":   { "name": "Dest",   "stop": { "gtfsId": "1:B", "wheelchairBoarding": "NO_INFORMATION" } },
                  "route": { "gtfsId": "1:R12", "shortName": "12" }, "trip": { "gtfsId": "1:T", "bikesAllowed": "ALLOWED" },
                  "headsign": "Dest", "distance": 9000.0, "duration": 1800,
                  "typicalArrivalDelay": 150, "typicalStartArrivalDelay": 45, "interlineWithPreviousLeg": true, "pickupType": "SCHEDULED", "dropoffType": "COORDINATE_WITH_DRIVER", "legGeometry": { "points": "_izlhA~rlgdF" }
                },
                {
                  "mode": "WALK",
                  "start": { "scheduledTime": "2026-07-15T08:30:00Z" }, "end": { "scheduledTime": "2026-07-15T08:35:00Z" },
                  "realtimeState": "SCHEDULED", "realTime": false, "serviceDate": null,
                  "from": { "name": "Dest" }, "to": { "name": "Destination" },
                  "distance": 300.0, "duration": 300, "typicalArrivalDelay": null, "typicalStartArrivalDelay": null,
                  "interlineWithPreviousLeg": false, "pickupType": "SCHEDULED", "dropoffType": "SCHEDULED", "legGeometry": { "points": "" }
                }
              ]
            }
          ]
        }
        """
        guard case .result(let itineraries)? = parsePlanStreamRecord(event: "chunk", data: data) else {
            return XCTFail("expected result")
        }

        let itinerary = itineraries[0]
        XCTAssertEqual(itinerary.numberOfTransfers, 1)
        XCTAssertEqual(itinerary.durationSeconds, 1800)

        let leg = itinerary.legs[0]
        XCTAssertEqual(leg.mode, .bus)
        XCTAssertEqual(leg.startDelaySeconds, 60)
        XCTAssertEqual(leg.endDelaySeconds, 120)
        XCTAssertEqual(leg.startEstimated, "2026-07-15T08:01:00Z")
        XCTAssertTrue(leg.isRealtime)
        XCTAssertEqual(leg.realtimeState, .updated)
        XCTAssertEqual(leg.serviceDate, "2026-07-15")
        XCTAssertEqual(leg.fromGtfsId, "1:A")
        XCTAssertEqual(leg.toGtfsId, "1:B")
        XCTAssertEqual(leg.typicalArrivalDelaySeconds, 150)
        XCTAssertEqual(leg.typicalStartArrivalDelaySeconds, 45)
        XCTAssertNil(itinerary.legs[1].typicalStartArrivalDelaySeconds)
        XCTAssertTrue(leg.interlineWithPreviousLeg)
        XCTAssertEqual(leg.pickupType, .scheduled)
        XCTAssertEqual(leg.dropoffType, .coordinateWithDriver)
    }

    func testPageInfoMapsToTerminalDone() {
        let data = """
        { "startCursor": "c-prev", "endCursor": "c-next", "hasNextPage": true, "hasPreviousPage": false, "searchWindowUsed": "PT1H", "routingErrors": [] }
        """
        guard case .done(let done)? = parsePlanStreamRecord(event: "pageInfo", data: data) else {
            return XCTFail("expected done")
        }
        XCTAssertEqual(done.pageInfo.startCursor, "c-prev")
        XCTAssertEqual(done.pageInfo.endCursor, "c-next")
        XCTAssertTrue(done.pageInfo.hasNextPage)
        XCTAssertFalse(done.pageInfo.hasPreviousPage)
        XCTAssertEqual(done.pageInfo.searchWindowUsed, "PT1H")
        XCTAssertEqual(done.routingErrors, [])
    }

    // Routing outcomes (a date outside the feed, an unknown stop) ride the terminal `pageInfo` frame, shaped
    // like batch `routingErrors`, so the stream reports them as a result rather than a failure.
    func testPageInfoCarriesRoutingErrors() {
        let data = """
        { "hasNextPage": false, "hasPreviousPage": false, "routingErrors": [
          { "code": "LOCATION_NOT_FOUND", "inputField": "FROM", "description": "Origin stop not found" },
          { "code": "OUTSIDE_SERVICE_PERIOD", "inputField": "DATE_TIME", "description": "Outside the feed" }
        ] }
        """
        guard case .done(let done)? = parsePlanStreamRecord(event: "pageInfo", data: data) else {
            return XCTFail("expected done")
        }
        XCTAssertEqual(done.routingErrors.map(\.code), [.locationNotFound, .outsideServicePeriod])
        XCTAssertEqual(done.routingErrors.map(\.inputField), [.from, .dateTime])
        XCTAssertEqual(done.routingErrors[0].description, "Origin stop not found")
    }

    func testDoneFrameIsIgnored() {
        let data = """
        { "iterations": 3, "windowSeconds": 3600, "resultCount": 5, "stoppedBy": "targetResults" }
        """
        XCTAssertNil(parsePlanStreamRecord(event: "done", data: data))
    }

    func testHeartbeatsAndUnknownEventsAreIgnored() {
        XCTAssertNil(parsePlanStreamRecord(event: "message", data: ""))
        XCTAssertNil(parsePlanStreamRecord(event: "weird", data: #"{ "x": 1 }"#))
        XCTAssertNil(parsePlanStreamRecord(event: "progress", data: "not json"))
        XCTAssertNil(parsePlanStreamRecord(event: "error", data: #"{"data":null,"errors":[{"message":"searchWindow is invalid","extensions":{"code":"BAD_REQUEST"}}]}"#))
    }

    func testMalformedKnownEventIsADecodingFailure() {
        let cases = [
            ("chunk", #"{"results":"nope"}"#),
            ("pageInfo", #"{"hasNextPage":true}"#),
            ("pageInfo", "not json"),
        ]
        for (event, data) in cases {
            guard case .failure(let error)? = parsePlanStreamRecord(event: event, data: data) else {
                return XCTFail("expected failure for \(event) \(data)")
            }
            XCTAssertEqual(error.code, .decoding, "\(event) \(data)")
            XCTAssertEqual(error.message, "failed to decode plan-stream \(event)")
        }
    }

    // MARK: request wire shape

    private func streamBodyJSON(_ body: PlanStreamRequest) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(body)) as! [String: Any]
    }

    func testPlanStreamSendsInitialWireShapeWithoutCursors() throws {
        let (client, _) = makeClient { _ in json("{}") }
        let body = try client.routing.streamBody(
            PlanOptions(
                origin: .stop("1:A"),
                destination: .coordinate(49.2, 16.6),
                departAt: Date(timeIntervalSince1970: 1_784_000_000),
                via: [.passThrough("1:V")]
            ),
            targetResults: 5,
            maxWindowMinutes: 180,
            after: nil,
            before: nil
        )
        let expected: [String: Any] = [
            "dateTime": ["earliestDeparture": "2026-07-14T03:33:20Z"],
            "origin": ["location": ["stopLocation": ["stopLocationId": "1:A"]]],
            "destination": ["location": ["coordinate": ["latitude": 49.2, "longitude": 16.6]]],
            "via": [["passThrough": ["stopLocationIds": ["1:V"]]]],
            "targetResults": 5,
            "maxWindow": "PT180M",
        ]
        XCTAssertEqual(try streamBodyJSON(body) as NSDictionary, expected as NSDictionary)
    }

    // Reliability goes out as its wire name on the initial request and on both continuations; without it the key
    // is absent (see the initial wire shape above).
    func testPlanStreamSendsReliabilityWhenSet() throws {
        let (client, _) = makeClient { _ in json("{}") }
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), reliability: .safe)
        for (after, before) in [(nil, nil), ("c-next", nil), (nil, "c-prev")] as [(String?, String?)] {
            let body = try client.routing.streamBody(
                options, targetResults: 5, maxWindowMinutes: 120, after: after, before: before
            )
            XCTAssertEqual(try streamBodyJSON(body)["reliability"] as? String, "SAFE")
        }
    }

    // Excluded modes go out as modes.transit.exclude on the initial request and on both continuations, WALK and
    // UNKNOWN dropped; with only those, `modes` is absent.
    func testPlanStreamSendsExcludedTransitModes() throws {
        let (client, _) = makeClient { _ in json("{}") }
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), excludedTransitModes: [.walk, .tram, .unknown])
        for (after, before) in [(nil, nil), ("c-next", nil), (nil, "c-prev")] as [(String?, String?)] {
            let body = try client.routing.streamBody(
                options, targetResults: 5, maxWindowMinutes: 120, after: after, before: before
            )
            XCTAssertEqual(try streamBodyJSON(body)["modes"] as? NSDictionary, ["transit": ["exclude": ["TRAM"]]] as NSDictionary)
        }
        let walkOnly = try client.routing.streamBody(
            PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), excludedTransitModes: [.walk, .unknown]),
            targetResults: 5, maxWindowMinutes: 120, after: nil, before: nil
        )
        XCTAssertNil(try streamBodyJSON(walkOnly)["modes"])
    }

    func testPlanStreamSendsPreferencesAndTransitOnlyOnEveryCursor() throws {
        let (client, _) = makeClient { _ in json("{}") }
        let options = PlanOptions(
            origin: .stop("1:A"), destination: .stop("1:B"), maxTransfers: 0, excludedTransitModes: [.tram],
            preferences: RoutePreferences(walkReluctance: 2, boardSlackSeconds: 60, excludedRoutes: ["1:L4"]),
            transitOnly: true
        )
        let preferences: [String: Any] = [
            "street": ["walk": ["reluctance": 2.0]],
            "transit": [
                "transfer": ["maximumTransfers": 1],
                "board": ["slack": "PT60S"],
                "filters": [["exclude": [["routes": ["1:L4"]]]]],
            ],
        ]
        for (after, before) in [(nil, nil), ("c-next", nil), (nil, "c-prev")] as [(String?, String?)] {
            let body = try streamBodyJSON(client.routing.streamBody(
                options, targetResults: 5, maxWindowMinutes: 120, after: after, before: before
            ))
            XCTAssertEqual(body["preferences"] as? NSDictionary, preferences as NSDictionary)
            XCTAssertEqual(body["modes"] as? NSDictionary, ["transitOnly": true, "transit": ["exclude": ["TRAM"]]] as NSDictionary)
            XCTAssertNil(body["first"])
            XCTAssertNil(body["last"])
        }
        let plain = try streamBodyJSON(client.routing.streamBody(
            PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), preferences: RoutePreferences(), transitOnly: false),
            targetResults: 5, maxWindowMinutes: 120, after: nil, before: nil
        ))
        XCTAssertNil(plain["preferences"])
        XCTAssertNil(plain["modes"])
    }

    func testPlanStreamSendsModeReluctanceOnEveryCursor() throws {
        let (client, _) = makeClient { _ in json("{}") }
        let costs = PlanOptions(
            origin: .stop("1:A"), destination: .stop("1:B"), excludedTransitModes: [.rail],
            preferences: RoutePreferences(modeReluctance: [.tram: 0.5, .bus: 2])
        )
        let allowed = PlanOptions(
            origin: .stop("1:A"), destination: .stop("1:B"), allowedTransitModes: [.bus],
            preferences: RoutePreferences(modeReluctance: [.tram: 0.5, .bus: 2])
        )
        for (after, before) in [(nil, nil), ("c-next", nil), (nil, "c-prev")] as [(String?, String?)] {
            let costsBody = try streamBodyJSON(client.routing.streamBody(
                costs, targetResults: 5, maxWindowMinutes: 120, after: after, before: before
            ))
            XCTAssertEqual(
                costsBody["modes"] as? NSDictionary,
                ["transit": ["exclude": ["RAIL"], "costs": [["mode": "BUS", "reluctance": 2.0], ["mode": "TRAM", "reluctance": 0.5]]]] as NSDictionary
            )
            XCTAssertNil(costsBody["preferences"])
            let allowedBody = try streamBodyJSON(client.routing.streamBody(
                allowed, targetResults: 5, maxWindowMinutes: 120, after: after, before: before
            ))
            XCTAssertEqual(
                allowedBody["modes"] as? NSDictionary,
                ["transit": ["transit": [["mode": "BUS", "cost": ["reluctance": 2.0]]]]] as NSDictionary
            )
        }
    }

    // planStreamNext routes its raw cursor into `after` (and never `before`): the continuation request carries
    // exactly the forward cursor.
    func testPlanStreamNextSendsAfterCursor() throws {
        let (client, _) = makeClient { _ in json("{}") }
        let body = try client.routing.streamBody(
            PlanOptions(origin: .stop("1:A"), destination: .stop("1:B")),
            targetResults: 8,
            maxWindowMinutes: 240,
            after: "c-next",
            before: nil
        )
        let actual = try streamBodyJSON(body)
        XCTAssertEqual(actual["after"] as? String, "c-next")
        XCTAssertNil(actual["before"])
        XCTAssertEqual(actual["targetResults"] as? Int, 8)
        XCTAssertEqual(actual["maxWindow"] as? String, "PT240M")
    }

    // planStreamPrevious routes its raw cursor into `before` (and never `after`): the continuation request
    // carries exactly the backward cursor.
    func testPlanStreamPreviousSendsBeforeCursor() throws {
        let (client, _) = makeClient { _ in json("{}") }
        let body = try client.routing.streamBody(
            PlanOptions(origin: .stop("1:A"), destination: .stop("1:B")),
            targetResults: 5,
            maxWindowMinutes: 360,
            after: nil,
            before: "c-prev"
        )
        let actual = try streamBodyJSON(body)
        XCTAssertEqual(actual["before"] as? String, "c-prev")
        XCTAssertNil(actual["after"])
    }

    // MARK: end to end through the public entry point

    override func setUp() {
        super.setUp()
        URLProtocol.registerClass(StubStreamProtocol.self)
    }

    override func tearDown() {
        URLProtocol.unregisterClass(StubStreamProtocol.self)
        super.tearDown()
    }

    private func collect(_ stream: AsyncStream<PlanStreamEvent>) async -> [PlanStreamEvent] {
        var events: [PlanStreamEvent] = []
        for await event in stream { events.append(event) }
        return events
    }

    private let declinedStream = """
    event: chunk
    data: {"frontier":0,"found":0,"finalized":0,"results":[]}

    event: pageInfo
    data: {"startCursor":null,"endCursor":null,"hasNextPage":false,"hasPreviousPage":false,"searchWindowUsed":null,"routingErrors":[{"code":"OUTSIDE_SERVICE_PERIOD","inputField":"DATE_TIME","description":"Outside the feed"}]}

    event: done
    data: {"iterations":0,"windowSeconds":0,"resultCount":0,"stoppedBy":"rejected"}


    """

    func testPlanStreamPostsRestBodyAndEndsWithRoutingErrors() async throws {
        StubStreamProtocol.respond(status: 200, body: declinedStream)
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"))
        let events = await collect(client.routing.planStream(options, targetResults: 3, maxWindowMinutes: 120))

        let request = try XCTUnwrap(StubStreamProtocol.recordedRequest)
        XCTAssertEqual(request.url?.path, "/routing/v1/plan-stream")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "accept"), "text/event-stream")
        XCTAssertEqual(request.value(forHTTPHeaderField: "content-type"), "application/json")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-spider-contract-version"), "1.16")
        let body = try XCTUnwrap(try JSONSerialization.jsonObject(with: XCTUnwrap(StubStreamProtocol.requestBody)) as? [String: Any])
        XCTAssertNil(body["id"])
        XCTAssertNil(body["variables"])
        XCTAssertEqual(body["maxWindow"] as? String, "PT120M")
        XCTAssertEqual(body["targetResults"] as? Int, 3)

        // One event per SSE record, in order: the blank line between records is what separates them.
        guard events.count == 2, case .result = events[0], case .done(let done) = events[1] else {
            return XCTFail("expected result then done, got \(events)")
        }
        XCTAssertEqual(done.routingErrors.map(\.code), [.outsideServicePeriod])
        XCTAssertFalse(done.pageInfo.hasNextPage)
    }

    func testPlanStreamPostsExcludedTransitModesOnEveryCall() async throws {
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), excludedTransitModes: [.rail])
        let streams: [() -> AsyncStream<PlanStreamEvent>] = [
            { client.routing.planStream(options, targetResults: 3, maxWindowMinutes: 120) },
            { client.routing.planStreamNext(options, targetResults: 3, maxWindowMinutes: 120, after: "c-next") },
            { client.routing.planStreamPrevious(options, targetResults: 3, maxWindowMinutes: 120, before: "c-prev") },
        ]
        for stream in streams {
            StubStreamProtocol.respond(status: 200, body: declinedStream)
            _ = await collect(stream())
            let body = try XCTUnwrap(try JSONSerialization.jsonObject(with: XCTUnwrap(StubStreamProtocol.requestBody)) as? [String: Any])
            XCTAssertEqual(body["modes"] as? NSDictionary, ["transit": ["exclude": ["RAIL"]]] as NSDictionary)
        }
    }

    func testPlanStreamPostsPreferencesAndTransitOnlyOnEveryCall() async throws {
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(
            origin: .stop("1:A"), destination: .stop("1:B"),
            preferences: RoutePreferences(transferCost: 300, alightSlackSeconds: 30), transitOnly: true
        )
        let streams: [() -> AsyncStream<PlanStreamEvent>] = [
            { client.routing.planStream(options, targetResults: 3, maxWindowMinutes: 120) },
            { client.routing.planStreamNext(options, targetResults: 3, maxWindowMinutes: 120, after: "c-next") },
            { client.routing.planStreamPrevious(options, targetResults: 3, maxWindowMinutes: 120, before: "c-prev") },
        ]
        let preferences: [String: Any] = ["transit": ["transfer": ["cost": 300], "alight": ["slack": "PT30S"]]]
        for stream in streams {
            StubStreamProtocol.respond(status: 200, body: declinedStream)
            _ = await collect(stream())
            let body = try XCTUnwrap(try JSONSerialization.jsonObject(with: XCTUnwrap(StubStreamProtocol.requestBody)) as? [String: Any])
            XCTAssertEqual(body["preferences"] as? NSDictionary, preferences as NSDictionary)
            XCTAssertEqual(body["modes"] as? NSDictionary, ["transitOnly": true] as NSDictionary)
        }
    }

    func testPlanStreamRejectsPreferenceOutOfRangeWithoutRequest() async throws {
        StubStreamProtocol.respond(status: 200, body: "")
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), preferences: RoutePreferences(boardSlackSeconds: 7_200))
        for stream in [
            client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120),
            client.routing.planStreamNext(options, targetResults: 5, maxWindowMinutes: 120, after: "c"),
            client.routing.planStreamPrevious(options, targetResults: 5, maxWindowMinutes: 120, before: "c"),
        ] {
            let events = await collect(stream)
            guard events.count == 1, case .failure(let error) = events[0] else { return XCTFail("expected one failure, got \(events)") }
            XCTAssertEqual(error.code, .badRequest)
            XCTAssertEqual(error.field, "preferences.transit.board.slack")
            XCTAssertEqual(error.message, "preferences.transit.board.slack is out of range")
        }
        XCTAssertNil(StubStreamProtocol.recordedRequest)
    }

    func testPlanStreamRejectsModeReluctanceOutOfRangeWithoutRequest() async throws {
        StubStreamProtocol.respond(status: 200, body: "")
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), preferences: RoutePreferences(modeReluctance: [.bus: 0.05]))
        for stream in [
            client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120),
            client.routing.planStreamNext(options, targetResults: 5, maxWindowMinutes: 120, after: "c"),
            client.routing.planStreamPrevious(options, targetResults: 5, maxWindowMinutes: 120, before: "c"),
        ] {
            let events = await collect(stream)
            guard events.count == 1, case .failure(let error) = events[0] else { return XCTFail("expected one failure, got \(events)") }
            XCTAssertEqual(error.code, .badRequest)
            XCTAssertEqual(error.field, "modes.transit.costs.reluctance")
        }
        XCTAssertNil(StubStreamProtocol.recordedRequest)
    }

    func testPlanStreamIgnoresUnknownEvents() async throws {
        StubStreamProtocol.respond(status: 200, body: """
        : keep-alive

        event: progress
        data: {"frontier":600}

        event: chunk
        data: {"frontier":1200,"found":1,"finalized":1,"results":[{"start":"2026-07-15T08:00:00Z","end":"2026-07-15T08:30:00Z","duration":1800,"waitingTime":0,"numberOfTransfers":0,"legs":[]}]}

        event: error
        data: {"data":null,"errors":[{"message":"boom"}]}

        event: pageInfo
        data: {"startCursor":"p","endCursor":"n","hasNextPage":true,"hasPreviousPage":true,"searchWindowUsed":"PT20M","routingErrors":[]}

        event: done
        data: {"iterations":20,"windowSeconds":1200,"resultCount":1,"stoppedBy":"somethingNew"}


        """)
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let events = await collect(client.routing.planStream(PlanOptions(origin: .stop("1:A"), destination: .stop("1:B")), targetResults: 1, maxWindowMinutes: 120))

        guard events.count == 2, case .result(let itineraries) = events[0], case .done(let done) = events[1] else {
            return XCTFail("expected result then done, got \(events)")
        }
        XCTAssertEqual(itineraries.count, 1)
        XCTAssertEqual(done.pageInfo.endCursor, "n")
    }

    func testPlanStreamCutBeforePageInfoIsANetworkFailure() async throws {
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"))
        let chunk = "event: chunk\ndata: {\"frontier\":1200,\"found\":1,\"finalized\":1,\"results\":[{\"start\":\"2026-07-15T08:00:00Z\",\"end\":\"2026-07-15T08:30:00Z\",\"duration\":1800,\"waitingTime\":0,\"numberOfTransfers\":0,\"legs\":[]}]}\n\n"
        let pageInfo = "event: pageInfo\ndata: {\"hasNextPage\":false,\"hasPreviousPage\":false,\"routingErrors\":[]}\n"
        let cases: [(body: String, results: Int)] = [
            (chunk, 1),
            (chunk + "event: chunk\ndata: {\"results\":[", 1),
            (chunk + "event: pageInfo\ndata: {\"hasNextPage\":fa", 1),
            (chunk + pageInfo, 1),
            ("", 0),
        ]
        for (body, results) in cases {
            StubStreamProtocol.respond(status: 200, body: body)
            let events = await collect(client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120))
            guard events.count == results + 1, case .failure(let error) = events[results] else {
                return XCTFail("expected \(results) result(s) then a failure, got \(events)")
            }
            XCTAssertEqual(error.code, .network, body)
            XCTAssertEqual(error.message, "plan-stream ended before pageInfo")
        }

        StubStreamProtocol.respond(status: 200, contentType: "application/json", body: #"{"itineraries":[]}"#)
        let json = await collect(client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120))
        guard json.count == 1, case .failure(let jsonError) = json[0] else { return XCTFail("expected one failure, got \(json)") }
        XCTAssertEqual(jsonError.code, .network)
    }

    func testPlanStreamDecodingFailureIsTerminal() async throws {
        StubStreamProtocol.respond(status: 200, body: """
        event: chunk
        data: {"results":"nope"}

        """ + declinedStream)
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let events = await collect(client.routing.planStream(PlanOptions(origin: .stop("1:A"), destination: .stop("1:B")), targetResults: 5, maxWindowMinutes: 120))

        guard events.count == 1, case .failure(let error) = events[0] else { return XCTFail("expected one failure, got \(events)") }
        XCTAssertEqual(error.code, .decoding)
    }

    // A plan-limit refusal is the gateway's plain JSON 403, sent before the stream opens; the stream ends with the
    // same failure the batch calls return, carrying the body's message.
    func testPlanStreamPlanLimitRefusalFailsBeforeTheStream() async throws {
        let cases: [(body: String, code: SpiderErrorCode, message: String)] = [
            (#"{"error":"planning_limit_reached","message":"trip planning limit reached"}"#, .planningLimitReached, "trip planning limit reached"),
            (#"{"error":"agreement_inactive","message":"agreement is not active"}"#, .agreementInactive, "agreement is not active"),
            (#"{"code":"planning_limit_reached","error":"planning_limit_reached","message":"limit"}"#, .planningLimitReached, "limit"),
        ]
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"))
        for (body, code, message) in cases {
            StubStreamProtocol.respond(status: 403, contentType: "application/json", body: body)
            let events = await collect(client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120))

            guard events.count == 1, case .failure(let error) = events[0] else { return XCTFail("expected one failure, got \(events)") }
            XCTAssertEqual(error.code, code)
            XCTAssertEqual(error.httpStatus, 403)
            XCTAssertEqual(error.serverCode, code.rawValue)
            XCTAssertEqual(error.message, message)
        }
    }

    // Without a plan-limit code a pre-stream 403 stays unauthorized.
    func testPlanStreamPlain403StaysUnauthorized() async throws {
        StubStreamProtocol.respond(status: 403, contentType: "application/json", body: #"{"error":"forbidden","message":"access denied"}"#)
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"))
        let events = await collect(client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 120))

        guard events.count == 1, case .failure(let error) = events[0] else { return XCTFail("expected one failure, got \(events)") }
        XCTAssertEqual(error.code, .unauthorized)
        XCTAssertEqual(error.httpStatus, 403)
    }

    func testPlanStream400FailsAsBadRequestWithField() async throws {
        StubStreamProtocol.respond(status: 400, contentType: "application/json", body: """
        {"code":"bad_request","message":"targetResults is out of range","field":"targetResults"}
        """)
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"))
        let events = await collect(client.routing.planStream(options, targetResults: 500, maxWindowMinutes: 120))

        guard events.count == 1, case .failure(let error) = events[0] else { return XCTFail("expected one failure, got \(events)") }
        XCTAssertEqual(error.code, .badRequest)
        XCTAssertEqual(error.httpStatus, 400)
        XCTAssertEqual(error.field, "targetResults")
        XCTAssertTrue(error.message.contains("targetResults is out of range"))
    }

    func testPlanStreamRejectsInputsOutsideFixedLimitsWithoutRequest() async throws {
        StubStreamProtocol.respond(status: 200, body: "")
        let client = SpiderClient(baseURL: "https://\(StubStreamProtocol.host)", apiKey: "k")
        let options = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"))
        let viaOptions = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), via: [.passThrough(stopIds: [])])
        let coordinateVisit = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), via: [.visit(.coordinate(49.2, 16.6))])
        let bothModes = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), allowedTransitModes: [.bus], excludedTransitModes: [.tram])
        let longVisit = PlanOptions(origin: .stop("1:A"), destination: .stop("1:B"), via: [.visit(.stop("1:V"), minimumWaitSeconds: 3_601)])
        let cases: [(AsyncStream<PlanStreamEvent>, String, String)] = [
            (client.routing.planStream(options, targetResults: 5, maxWindowMinutes: 119), "maxWindow", "maxWindow is out of range"),
            (client.routing.planStreamNext(options, targetResults: 5, maxWindowMinutes: 0, after: "c"), "maxWindow", "maxWindow is out of range"),
            (client.routing.planStreamPrevious(options, targetResults: 5, maxWindowMinutes: -120, before: "c"), "maxWindow", "maxWindow is out of range"),
            (client.routing.planStream(viaOptions, targetResults: 5, maxWindowMinutes: 120), "via", "via is out of range"),
            (client.routing.planStream(longVisit, targetResults: 5, maxWindowMinutes: 120), "via.visit.minimumWaitTime", "via.visit.minimumWaitTime is out of range"),
            (client.routing.planStream(coordinateVisit, targetResults: 5, maxWindowMinutes: 120), "via", "via is invalid"),
            (client.routing.planStreamNext(coordinateVisit, targetResults: 5, maxWindowMinutes: 120, after: "c"), "via", "via is invalid"),
            (client.routing.planStream(bothModes, targetResults: 5, maxWindowMinutes: 120), "modes.transit", "modes.transit is invalid"),
            (client.routing.planStreamNext(bothModes, targetResults: 5, maxWindowMinutes: 120, after: "c"), "modes.transit", "modes.transit is invalid"),
            (client.routing.planStreamPrevious(bothModes, targetResults: 5, maxWindowMinutes: 120, before: "c"), "modes.transit", "modes.transit is invalid"),
        ]
        for (stream, field, message) in cases {
            let events = await collect(stream)
            guard events.count == 1, case .failure(let error) = events[0] else { return XCTFail("expected one failure, got \(events)") }
            XCTAssertEqual(error.code, .badRequest)
            XCTAssertEqual(error.field, field)
            XCTAssertEqual(error.message, message)
        }
        XCTAssertNil(StubStreamProtocol.recordedRequest)
    }
}

final class StubStreamProtocol: URLProtocol {
    static let host = "stream.test"
    private static let lock = NSLock()
    private static var status = 200
    private static var contentType = "text/event-stream"
    private static var body = ""
    private static var lastRequest: URLRequest?
    private static var recordedBody: Data?

    static func respond(status: Int, contentType: String = "text/event-stream", body: String) {
        lock.lock(); defer { lock.unlock() }
        self.status = status
        self.contentType = contentType
        self.body = body
        lastRequest = nil
        recordedBody = nil
    }

    static var recordedRequest: URLRequest? {
        lock.lock(); defer { lock.unlock() }
        return lastRequest
    }

    static var requestBody: Data? {
        lock.lock(); defer { lock.unlock() }
        return recordedBody
    }

    override class func canInit(with request: URLRequest) -> Bool { request.url?.host == host }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let sent = request.httpBody ?? request.httpBodyStream.map(Self.readAll)
        Self.lock.lock()
        Self.lastRequest = request
        Self.recordedBody = sent
        let status = Self.status
        let contentType = Self.contentType
        let body = Self.body
        Self.lock.unlock()
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: ["content-type": contentType])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func readAll(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return data
    }
}
