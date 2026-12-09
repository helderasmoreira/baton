import AppKit
import BatonCore
import SwiftUI

struct RidesView: View {
    @Environment(RidesModel.self) private var model

    var body: some View {
        Group {
            if let error = model.folderError {
                ContentUnavailableView(error, systemImage: "folder.badge.questionmark", description: Text("Check that Zwift is installed and that Baton may read your Documents folder."))
            } else if model.rides.isEmpty {
                ContentUnavailableView("No rides in the last 14 days", systemImage: "bicycle", description: Text("Zwift rides appear here after you save them."))
            } else {
                List {
                    if let error = model.remoteError {
                        Text(error)
                            .font(.subheadline)
                            .foregroundStyle(.red)
                    }
                    if !model.toUpload.isEmpty {
                        Section("To upload") {
                            ForEach(model.toUpload) { RideRow(ride: $0) }
                        }
                    }
                    if !model.inIntervals.isEmpty {
                        Section("In intervals.icu") {
                            ForEach(model.inIntervals) { RideRow(ride: $0) }
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button("Refresh", systemImage: "arrow.clockwise") { model.reload() }
                SettingsLink { Label("Settings", systemImage: "key") }
            }
        }
        .onAppear { model.reload() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.reload()
        }
    }
}

struct RideRow: View {
    @Environment(RidesModel.self) private var model
    let ride: Ride

    private var record: UploadRecord? { model.records[ride.id] }
    private var isUploading: Bool { model.uploading.contains(ride.id) }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "bicycle")
                .font(.system(size: 15, weight: .medium))
                .frame(width: 32, height: 32)
                .background(.quaternary, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(ride.start, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                    .font(.headline)
                Text(Self.details(ride.summary))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                status
            }
            .lineLimit(1)
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }

            Spacer(minLength: 8)
            action
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([ride.fileURL]) }
        }
    }

    private var existing: IntervalsClient.Activity? { model.existing(ride) }

    @ViewBuilder private var status: some View {
        if isUploading {
            EmptyView()
        } else if record?.outcome != .uploaded, existing != nil {
            Text("Already in intervals.icu")
                .font(.subheadline)
                .foregroundStyle(.green)
        } else if let record {
            switch record.outcome {
            case .uploaded:
                Text("Uploaded \(record.at.formatted(.dateTime.day().month(.abbreviated).hour().minute()))")
                    .font(.subheadline)
                    .foregroundStyle(.green)
            case .failed:
                Text(record.error ?? "Upload failed.")
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .lineLimit(2)
                    .help(record.error ?? "")
            }
        }
    }

    @ViewBuilder private var action: some View {
        if isUploading {
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Uploading").foregroundStyle(.secondary)
            }
        } else if let url = record?.outcome == .uploaded ? record?.activityURL : existing?.url {
            Link(destination: url) { Label("Open", systemImage: "arrow.up.right") }
        } else {
            Button(record?.outcome == .failed ? "Retry" : "Upload") {
                Task { await model.upload(ride) }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    static func details(_ summary: FitSummary?) -> String {
        guard let summary else { return "Couldn't read this file" }
        var parts: [String] = []
        if let elapsed = summary.elapsed {
            parts.append(Duration.seconds(elapsed).formatted(.time(pattern: elapsed >= 3600 ? .hourMinuteSecond : .minuteSecond)))
        }
        if let distance = summary.distance {
            parts.append(String(format: "%.1f km", distance / 1000))
        }
        if let power = summary.averagePower { parts.append("\(power) W") }
        if let heartRate = summary.averageHeartRate { parts.append("\(heartRate) bpm") }
        if let ascent = summary.ascent { parts.append("\(ascent) m") }
        return parts.joined(separator: " · ")
    }
}
