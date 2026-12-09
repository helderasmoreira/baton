import Foundation

enum FitFixture {
    struct Session {
        var start: UInt32 = 1_165_323_532
        var elapsedMilliseconds: UInt32 = 1_517_000
        var distanceCentimetres: UInt32 = 1_314_284
        var averagePower: UInt16 = 147
        var averageHeartRate: UInt8 = 155
        var ascent: UInt16 = 53
        var sport: UInt8 = 2
        var subSport: UInt8 = 58
    }

    static func ride(_ session: Session = Session()) -> Data {
        var records = Data()

        records.append(0x40 | 0x20)
        records.append(contentsOf: [0, 0])
        records.append(contentsOf: le(UInt16(18)))
        let fields: [(UInt8, UInt8, UInt8)] = [
            (2, 4, 0x86), (7, 4, 0x86), (9, 4, 0x86), (20, 2, 0x84),
            (16, 1, 0x02), (22, 2, 0x84), (5, 1, 0x00), (6, 1, 0x00), (17, 1, 0x02),
        ]
        records.append(UInt8(fields.count))
        fields.forEach { records.append(contentsOf: [$0.0, $0.1, $0.2]) }
        records.append(1)
        records.append(contentsOf: [0, 2, 0])

        records.append(0x41)
        records.append(contentsOf: [0, 0])
        records.append(contentsOf: le(UInt16(20)))
        records.append(1)
        records.append(contentsOf: [3, 1, 0x02])

        records.append(0x80 | (1 << 5) | 0x01)
        records.append(150)

        records.append(0x00)
        records.append(contentsOf: le(session.start))
        records.append(contentsOf: le(session.elapsedMilliseconds))
        records.append(contentsOf: le(session.distanceCentimetres))
        records.append(contentsOf: le(session.averagePower))
        records.append(session.averageHeartRate)
        records.append(contentsOf: le(session.ascent))
        records.append(session.sport)
        records.append(session.subSport)
        records.append(0xFF)
        records.append(contentsOf: [0xAB, 0xCD])

        var file = Data([14, 0x20])
        file.append(contentsOf: le(UInt16(2132)))
        file.append(contentsOf: le(UInt32(records.count)))
        file.append(contentsOf: Array(".FIT".utf8))
        file.append(contentsOf: [0, 0])
        file.append(records)
        file.append(contentsOf: [0, 0])
        return file
    }

    private static func le<T: FixedWidthInteger>(_ value: T) -> [UInt8] {
        withUnsafeBytes(of: value.littleEndian, Array.init)
    }
}
