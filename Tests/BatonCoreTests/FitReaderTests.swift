import Foundation
import Testing
@testable import BatonCore

struct FitReaderTests {
    private let fixture = Bundle.module.url(forResource: "zwift-ride", withExtension: "fit", subdirectory: "Fixtures")!

    @Test func readsTheSessionOfAZwiftRide() throws {
        let summary = try FitReader.summary(of: fixture)

        #expect(summary.start == ISO8601DateFormatter().date(from: "2026-12-04T12:58:52Z"))
        #expect(summary.elapsed == 1517)
        #expect(summary.distance == 13142.84)
        #expect(summary.averagePower == 147)
        #expect(summary.averageHeartRate == 155)
        #expect(summary.ascent == 53)
        #expect(summary.isVirtualRide)
    }

    @Test func rejectsAFileThatIsNotFit() {
        #expect(throws: FitError.notFit) {
            try FitReader.summary(of: Data("not a fit file at all".utf8))
        }
    }

    @Test func rejectsATruncatedFile() throws {
        let data = try Data(contentsOf: fixture)
        var header = data.prefix(14)
        header.append(data[14..<20])
        #expect(throws: FitError.truncated) {
            try FitReader.summary(of: header)
        }
    }
}
