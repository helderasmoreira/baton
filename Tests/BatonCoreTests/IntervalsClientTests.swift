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

    @Test func reportsAnUnreadableSuccess() {
        #expect(throws: IntervalsClient.UploadError.unexpectedResponse) {
            try IntervalsClient.parse(status: 201, body: Data("<html>".utf8))
        }
    }
}
