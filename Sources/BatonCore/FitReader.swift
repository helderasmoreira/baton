import Foundation

public struct FitSummary: Equatable, Sendable {
    public var start: Date
    public var elapsed: TimeInterval?
    public var distance: Double?
    public var averagePower: Int?
    public var averageHeartRate: Int?
    public var ascent: Int?
    public var isVirtualRide: Bool
}

public enum FitError: Error, Equatable {
    case notFit
    case truncated
    case noStartTime
}

public enum FitReader {
    private static let fitEpoch: TimeInterval = 631_065_600
    private static let sessionMessage: UInt16 = 18
    private static let fileIDMessage: UInt16 = 0

    private struct Definition {
        let global: UInt16
        let bigEndian: Bool
        let fields: [(number: UInt8, size: Int)]
        let length: Int
    }

    public static func summary(of url: URL) throws -> FitSummary {
        try summary(of: Data(contentsOf: url))
    }

    public static func summary(of data: Data) throws -> FitSummary {
        let bytes = [UInt8](data)
        guard bytes.count >= 12, Array(bytes[8..<12]) == Array(".FIT".utf8) else { throw FitError.notFit }

        let headerSize = Int(bytes[0])
        let dataSize = Int(unsigned(bytes, at: 4, size: 4, bigEndian: false) ?? 0)
        let end = min(headerSize + dataSize, bytes.count)

        var definitions: [UInt8: Definition] = [:]
        var session: [UInt8: UInt64] = [:]
        var created: UInt64?
        var index = headerSize

        while index < end {
            let header = bytes[index]
            index += 1

            if header & 0x80 != 0 {
                guard let definition = definitions[(header >> 5) & 0x03] else { throw FitError.truncated }
                index += definition.length
                continue
            }

            let local = header & 0x0F
            if header & 0x40 != 0 {
                guard index + 5 <= end else { throw FitError.truncated }
                let bigEndian = bytes[index + 1] == 1
                let global = UInt16(unsigned(bytes, at: index + 2, size: 2, bigEndian: bigEndian) ?? 0xFFFF)
                let count = Int(bytes[index + 4])
                index += 5

                var fields: [(number: UInt8, size: Int)] = []
                for _ in 0..<count {
                    guard index + 3 <= end else { throw FitError.truncated }
                    fields.append((bytes[index], Int(bytes[index + 1])))
                    index += 3
                }

                var developerLength = 0
                if header & 0x20 != 0 {
                    guard index < end else { throw FitError.truncated }
                    let developerCount = Int(bytes[index])
                    index += 1
                    for _ in 0..<developerCount {
                        guard index + 3 <= end else { throw FitError.truncated }
                        developerLength += Int(bytes[index + 1])
                        index += 3
                    }
                }

                definitions[local] = Definition(
                    global: global,
                    bigEndian: bigEndian,
                    fields: fields,
                    length: fields.reduce(0) { $0 + $1.size } + developerLength
                )
            } else {
                guard let definition = definitions[local] else { throw FitError.truncated }
                guard index + definition.length <= end else { throw FitError.truncated }

                if definition.global == sessionMessage || definition.global == fileIDMessage {
                    var values: [UInt8: UInt64] = [:]
                    var offset = index
                    for field in definition.fields {
                        if let value = unsigned(bytes, at: offset, size: field.size, bigEndian: definition.bigEndian) {
                            values[field.number] = value
                        }
                        offset += field.size
                    }
                    if definition.global == sessionMessage {
                        session = values
                    } else {
                        created = values[4]
                    }
                }
                index += definition.length
            }
        }

        guard let startValue = session[2] ?? created else { throw FitError.noStartTime }

        return FitSummary(
            start: Date(timeIntervalSince1970: TimeInterval(startValue) + fitEpoch),
            elapsed: session[7].map { TimeInterval($0) / 1000 },
            distance: session[9].map { Double($0) / 100 },
            averagePower: session[20].map(Int.init),
            averageHeartRate: session[16].map(Int.init),
            ascent: session[22].map(Int.init),
            isVirtualRide: session[5] == 2 && session[6] == 58
        )
    }

    private static func unsigned(_ bytes: [UInt8], at offset: Int, size: Int, bigEndian: Bool) -> UInt64? {
        guard (1...8).contains(size), offset + size <= bytes.count else { return nil }
        let slice = bytes[offset..<offset + size]
        if slice.allSatisfy({ $0 == 0xFF }) { return nil }
        let ordered = bigEndian ? Array(slice) : slice.reversed()
        return ordered.reduce(0) { ($0 << 8) | UInt64($1) }
    }
}
