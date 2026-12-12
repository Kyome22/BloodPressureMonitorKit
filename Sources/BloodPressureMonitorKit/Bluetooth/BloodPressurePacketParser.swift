//
//  BloodPressurePacketParser.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation

enum BloodPressurePacketError: Error, Equatable {
    case truncated
    case missingPressure
}

struct BloodPressurePacketParser {
    private struct Flags: OptionSet {
        let rawValue: UInt8

        static let kilopascal = Flags(rawValue: 1 << 0)
        static let timeStamp = Flags(rawValue: 1 << 1)
        static let pulseRate = Flags(rawValue: 1 << 2)
    }

    private static let millimetersOfMercuryPerKilopascal = 7.50062

    var timeZone = TimeZone.current

    func parse(_ packet: Data) throws(BloodPressurePacketError) -> BloodPressureMeasurement {
        var remainingBytes = packet[...]
        let flags = Flags(rawValue: try readByte(from: &remainingBytes))
        let systolic = try readShortFloat(from: &remainingBytes)
        let diastolic = try readShortFloat(from: &remainingBytes)
        _ = try readShortFloat(from: &remainingBytes)
        let measuredAt = flags.contains(.timeStamp) ? try readDate(from: &remainingBytes) : nil
        let pulse = flags.contains(.pulseRate) ? try readShortFloat(from: &remainingBytes) : nil

        guard let systolic, let diastolic, systolic > 0, diastolic > 0 else {
            throw .missingPressure
        }
        let pressureScale = flags.contains(.kilopascal) ? Self.millimetersOfMercuryPerKilopascal : 1
        return BloodPressureMeasurement(
            measuredAt: measuredAt,
            systolic: Int((systolic * pressureScale).rounded()),
            diastolic: Int((diastolic * pressureScale).rounded()),
            pulse: pulse.flatMap { $0 > 0 ? Int($0.rounded()) : nil },
            rawPacket: packet
        )
    }

    private func readByte(from bytes: inout Data.SubSequence) throws(BloodPressurePacketError) -> UInt8 {
        guard let byte = bytes.popFirst() else { throw .truncated }
        return byte
    }

    private func readUInt16(from bytes: inout Data.SubSequence) throws(BloodPressurePacketError) -> UInt16 {
        let lowerByte = try readByte(from: &bytes)
        let upperByte = try readByte(from: &bytes)
        return UInt16(upperByte) << 8 | UInt16(lowerByte)
    }

    private func readShortFloat(from bytes: inout Data.SubSequence) throws(BloodPressurePacketError) -> Double? {
        let rawValue = try readUInt16(from: &bytes)
        let specialValues: ClosedRange<UInt16> = 0x07FE...0x0802
        guard !specialValues.contains(rawValue) else { return nil }
        let mantissa = Int16(bitPattern: rawValue << 4) >> 4
        let exponent = Int16(bitPattern: rawValue) >> 12
        return Double(mantissa) * pow(10, Double(exponent))
    }

    private func readDate(from bytes: inout Data.SubSequence) throws(BloodPressurePacketError) -> Date? {
        let year = Int(try readUInt16(from: &bytes))
        let month = Int(try readByte(from: &bytes))
        let day = Int(try readByte(from: &bytes))
        let hour = Int(try readByte(from: &bytes))
        let minute = Int(try readByte(from: &bytes))
        let second = Int(try readByte(from: &bytes))

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = DateComponents(
            year: year, month: month, day: day, hour: hour, minute: minute, second: second
        )
        guard year > 0, components.isValidDate(in: calendar) else { return nil }
        return calendar.date(from: components)
    }
}
