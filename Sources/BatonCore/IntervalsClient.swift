import Foundation

public struct IntervalsClient: Sendable {
    public struct Upload: Equatable, Sendable {
        public let activityID: String

        public var url: URL {
            URL(string: "https://intervals.icu/activities/\(activityID)")!
        }
    }

    public enum UploadError: LocalizedError, Equatable {
        case keyRejected
        case http(status: Int, body: String)
        case unexpectedResponse

        public var errorDescription: String? {
            switch self {
            case .keyRejected:
                "intervals.icu rejected the API key."
            case let .http(status, body):
                "intervals.icu returned an error (\(status)): \(body)"
            case .unexpectedResponse:
                "intervals.icu sent a response Baton couldn't read."
            }
        }
    }

    public struct Activity: Equatable, Sendable {
        public let id: String
        public let start: Date

        public var url: URL { Upload(activityID: id).url }
    }

    private static let endpoint = URL(string: "https://intervals.icu/api/v1/athlete/0/activities")!
    private static let matchTolerance: TimeInterval = 60

    let apiKey: String
    let session: URLSession

    public init(apiKey: String, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.session = session
    }

    public func upload(fileURL: URL) async throws -> Upload {
        let request = Self.request(
            apiKey: apiKey,
            fileName: fileURL.lastPathComponent,
            fileData: try Data(contentsOf: fileURL),
            boundary: UUID().uuidString
        )
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw UploadError.unexpectedResponse }
        return try Self.parse(status: http.statusCode, body: data)
    }

    public func activities(from oldest: Date, to newest: Date) async throws -> [Activity] {
        let (data, response) = try await session.data(for: Self.activitiesRequest(apiKey: apiKey, oldest: oldest, newest: newest))
        guard let http = response as? HTTPURLResponse else { throw UploadError.unexpectedResponse }
        return try Self.parseActivities(status: http.statusCode, body: data)
    }

    public static func match(_ start: Date, in activities: [Activity]) -> Activity? {
        activities
            .filter { abs($0.start.timeIntervalSince(start)) <= matchTolerance }
            .min { abs($0.start.timeIntervalSince(start)) < abs($1.start.timeIntervalSince(start)) }
    }

    static func activitiesRequest(apiKey: String, oldest: Date, newest: Date) -> URLRequest {
        let day = Date.ISO8601FormatStyle(timeZone: .current).year().month().day()
        var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "oldest", value: oldest.formatted(day)),
            URLQueryItem(name: "newest", value: newest.formatted(day)),
        ]
        var request = URLRequest(url: components.url!)
        authorize(&request, apiKey: apiKey)
        return request
    }

    static func parseActivities(status: Int, body: Data) throws -> [Activity] {
        switch status {
        case 200..<300:
            struct Item: Decodable {
                let id: String
                let start_date: String?
            }
            guard let items = try? JSONDecoder().decode([Item].self, from: body) else { throw UploadError.unexpectedResponse }
            return items.compactMap { item in
                guard let text = item.start_date, let start = try? Date(text, strategy: .iso8601) else { return nil }
                return Activity(id: item.id, start: start)
            }
        case 401, 403:
            throw UploadError.keyRejected
        default:
            throw UploadError.http(status: status, body: String(decoding: body.prefix(200), as: UTF8.self))
        }
    }

    private static func authorize(_ request: inout URLRequest, apiKey: String) {
        let credentials = Data("API_KEY:\(apiKey)".utf8).base64EncodedString()
        request.setValue("Basic \(credentials)", forHTTPHeaderField: "Authorization")
    }

    static func request(apiKey: String, fileName: String, fileData: Data, boundary: String) -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        authorize(&request, apiKey: apiKey)
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append(Data("--\(boundary)\r\n".utf8))
        body.append(Data("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".utf8))
        body.append(Data("Content-Type: application/octet-stream\r\n\r\n".utf8))
        body.append(fileData)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        request.httpBody = body
        return request
    }

    static func parse(status: Int, body: Data) throws -> Upload {
        switch status {
        case 200..<300:
            struct Response: Decodable {
                struct Activity: Decodable { let id: String }
                let id: String?
                let activities: [Activity]?
            }
            guard
                let response = try? JSONDecoder().decode(Response.self, from: body),
                let id = response.activities?.first?.id ?? response.id
            else { throw UploadError.unexpectedResponse }
            return Upload(activityID: id)
        case 401, 403:
            throw UploadError.keyRejected
        default:
            let text = String(decoding: body.prefix(200), as: UTF8.self)
            throw UploadError.http(status: status, body: text)
        }
    }
}
