import Foundation
import Testing
@testable import BatonCore

struct FitReaderTests {
    @Test func readsTheSessionOfAZwiftRide() throws {
        let summary = try FitReader.summary(of: FitFixture.ride())

        #expect(summary.start == ISO8601DateFormatter().date(from: "2026-12-04T12:58:52Z"))
        #expect(summary.elapsed == 1517)
        #expect(summary.distance == 13142.84)
        #expect(summary.averagePower == 147)
        #expect(summary.averageHeartRate == 155)
        #expect(summary.ascent == 53)
        #expect(summary.isVirtualRide)
    }

    @Test func treatsAnOutdoorRideAsNotVirtual() throws {
        var session = FitFixture.Session()
        session.subSport = 0
        #expect(try FitReader.summary(of: FitFixture.ride(session)).isVirtualRide == false)
    }

    @Test func leavesOutFieldsTheFileMarksInvalid() throws {
        var session = FitFixture.Session()
        session.averagePower = 0xFFFF
        let summary = try FitReader.summary(of: FitFixture.ride(session))
        #expect(summary.averagePower == nil)
        #expect(summary.averageHeartRate == 155)
    }

    @Test func rejectsAFileThatIsNotFit() {
        #expect(throws: FitError.notFit) {
            try FitReader.summary(of: Data("not a fit file at all".utf8))
        }
    }

    @Test func rejectsATruncatedFile() {
        var data = FitFixture.ride()
        data = data.prefix(20)
        data.replaceSubrange(4..<8, with: [0xFF, 0, 0, 0])
        #expect(throws: FitError.truncated) {
            try FitReader.summary(of: data)
        }
    }
}
