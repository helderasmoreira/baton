import Foundation
import Testing
@testable import BatonCore

struct IntervalsClientTests {
    @Test func buildsAMultipartUploadWithTheAPIKey() throws {
        let request = IntervalsClient.request(apiKey: "secret", fileName: "ride.fit", fileData: Data([1, 2, 3]), boundary: "B")

        #expect(request.url?.absoluteString == "https://intervals.icu/api/v1/athlete/0/activities")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Basic " + Data("API_KEY:secret".utf8).base64EncodedString())
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "multipart/form-data; boundary=B")

        let body = try #require(request.httpBody)
        var expected = Data("--B\r\nContent-Disposition: form-data; name=\"file\"; filename=\"ride.fit\"\r\nContent-Type: application/octet-stream\r\n\r\n".utf8)
        expected.append(Data([1, 2, 3]))
        expected.append(Data("\r\n--B--\r\n".utf8))
        #expect(body == expected)
    }

    @Test(arguments: [201, 200])
    func readsTheActivityID(status: Int) throws {
        let body = Data(#"{"icu_athlete_id":"i1","id":"u9","activities":[{"id":"i42"}]}"#.utf8)
        let upload = try IntervalsClient.parse(status: status, body: body)

        #expect(upload.activityID == "i42")
        #expect(upload.url.absoluteString == "https://intervals.icu/activities/i42")
    }

    @Test func reportsARejectedKey() {
        #expect(throws: IntervalsClient.UploadError.keyRejected) {
            try IntervalsClient.parse(status: 403, body: Data())
        }
    }

    @Test func reportsOtherErrorsWithTheirBody() {
        #expect(throws: IntervalsClient.UploadError.http(status: 422, body: "Unsupported file")) {
            try IntervalsClient.parse(status: 422, body: Data("Unsupported file".utf8))
        }
    }

    @Test func requestsActivitiesForADateRange() throws {
        let oldest = try Date("2026-11-25T10:00:00Z", strategy: .iso8601)
        let newest = try Date("2026-12-10T10:00:00Z", strategy: .iso8601)
        let request = IntervalsClient.activitiesRequest(apiKey: "secret", oldest: oldest, newest: newest)

        let items = URLComponents(url: try #require(request.url), resolvingAgainstBaseURL: false)?.queryItems
        #expect(items == [URLQueryItem(name: "oldest", value: "2026-11-25"), URLQueryItem(name: "newest", value: "2026-12-10")])
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Basic " + Data("API_KEY:secret".utf8).base64EncodedString())
    }

    @Test func readsActivitiesAndSkipsStravaStubs() throws {
        let body = Data(#"[{"id":"i1","source":"ZWIFT","start_date":"2026-12-04T12:58:52Z"},{"id":"212","source":"STRAVA","start_date":null}]"#.utf8)
        let activities = try IntervalsClient.parseActivities(status: 200, body: body)

        #expect(activities == [IntervalsClient.Activity(id: "i1", start: try Date("2026-12-04T12:58:52Z", strategy: .iso8601))])
    }

    @Test func matchesTheClosestActivityWithinAMinute() throws {
        let start = try Date("2026-12-04T12:33:23Z", strategy: .iso8601)
        let near = IntervalsClient.Activity(id: "near", start: start.addingTimeInterval(8))
        let nearer = IntervalsClient.Activity(id: "nearer", start: start.addingTimeInterval(-2))
        let far = IntervalsClient.Activity(id: "far", start: start.addingTimeInterval(61))

        #expect(IntervalsClient.match(start, in: [near, far, nearer]) == nearer)
        #expect(IntervalsClient.match(start, in: [far]) == nil)
    }

    @Test func reportsAnUnreadableSuccess() {
        #expect(throws: IntervalsClient.UploadError.unexpectedResponse) {
            try IntervalsClient.parse(status: 201, body: Data("<html>".utf8))
        }
    }
}
