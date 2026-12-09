import Foundation

public struct UploadRecord: Codable, Equatable, Sendable {
    public enum Outcome: String, Codable, Sendable {
        case uploaded
        case failed
    }

    public var outcome: Outcome
    public var activityID: String?
    public var error: String?
    public var at: Date

    public init(outcome: Outcome, activityID: String? = nil, error: String? = nil, at: Date = .now) {
        self.outcome = outcome
        self.activityID = activityID
        self.error = error
        self.at = at
    }

    public var activityURL: URL? {
        activityID.map { IntervalsClient.Upload(activityID: $0).url }
    }
}

public struct UploadLog: Sendable {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public static var standard: UploadLog {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return UploadLog(fileURL: support.appending(path: "Baton/uploads.json"))
    }

    public func load() -> [String: UploadRecord] {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        return (try? decoder.decode([String: UploadRecord].self, from: data)) ?? [:]
    }

    public func save(_ records: [String: UploadRecord]) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoder.encode(records).write(to: fileURL, options: .atomic)
    }

    private var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    private var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
