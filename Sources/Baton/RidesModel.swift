import BatonCore
import Foundation
import Observation

struct Ride: Identifiable {
    let fileURL: URL
    let summary: FitSummary?
    let modified: Date

    var id: String { fileURL.lastPathComponent }
    var start: Date { summary?.start ?? modified }
}

@MainActor
@Observable
final class RidesModel {
    static let folder = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Documents/Zwift/Activities")
    static let window: TimeInterval = 14 * 24 * 60 * 60

    private(set) var rides: [Ride] = []
    private(set) var records: [String: UploadRecord]
    private(set) var uploading: Set<String> = []
    private(set) var folderError: String?

    private let log: UploadLog

    init(log: UploadLog = .standard) {
        self.log = log
        records = log.load()
    }

    var toUpload: [Ride] { rides.filter { records[$0.id]?.outcome != .uploaded } }
    var uploaded: [Ride] { rides.filter { records[$0.id]?.outcome == .uploaded } }

    func reload() {
        let files: [URL]
        do {
            files = try FileManager.default.contentsOfDirectory(
                at: Self.folder,
                includingPropertiesForKeys: [.contentModificationDateKey]
            )
            folderError = nil
        } catch {
            rides = []
            folderError = "Baton can't read \(Self.folder.path(percentEncoded: false))."
            return
        }

        let cutoff = Date.now.addingTimeInterval(-Self.window)
        rides = files
            .filter { $0.pathExtension.lowercased() == "fit" && $0.lastPathComponent != "inProgressActivity.fit" }
            .compactMap { url -> Ride? in
                let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
                guard modified >= cutoff else { return nil }
                return Ride(fileURL: url, summary: try? FitReader.summary(of: url), modified: modified)
            }
            .sorted { $0.start > $1.start }
    }

    func upload(_ ride: Ride) async {
        guard let apiKey = Keychain.apiKey, !apiKey.isEmpty else {
            record(UploadRecord(outcome: .failed, error: "Add your intervals.icu API key in Settings."), for: ride)
            return
        }

        uploading.insert(ride.id)
        defer { uploading.remove(ride.id) }

        do {
            let upload = try await IntervalsClient(apiKey: apiKey).upload(fileURL: ride.fileURL)
            record(UploadRecord(outcome: .uploaded, activityID: upload.activityID), for: ride)
        } catch {
            record(UploadRecord(outcome: .failed, error: error.localizedDescription), for: ride)
        }
    }

    private func record(_ record: UploadRecord, for ride: Ride) {
        records[ride.id] = record
        try? log.save(records)
    }
}
