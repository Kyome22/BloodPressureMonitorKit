//
//  BloodPressurePacketParserTests.swift
//  BloodPressureMonitorKitTests
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation
import Testing
@testable import BloodPressureMonitorKit

struct BloodPressurePacketParserTests {
    private let japanTime = TimeZone(identifier: "Asia/Tokyo")!

    private func parse(_ bytes: [UInt8]) throws -> BloodPressureMeasurement {
        try BloodPressurePacketParser(timeZone: japanTime).parse(Data(bytes))
    }

    @Test func parsesAllFields() throws {
        let packet: [UInt8] = [
            0x1E, 0x80, 0x00, 0x50, 0x00, 0x60, 0x00,
            0xEA, 0x07, 0x0C, 0x0C, 0x07, 0x1E, 0x0F,
            0x46, 0x00, 0x01, 0x00, 0x00,
        ]
        let measurement = try parse(packet)
        let expectedDate = try Date("2026-12-12T07:30:15+09:00", strategy: .iso8601)
        #expect(measurement == BloodPressureMeasurement(
            measuredAt: expectedDate, systolic: 128, diastolic: 80, pulse: 70, rawPacket: Data(packet)
        ))
    }

    @Test func parsesWithoutOptionalFields() throws {
        let packet: [UInt8] = [0x00, 0x80, 0x00, 0x50, 0x00, 0x60, 0x00]
        let measurement = try parse(packet)
        #expect(measurement == BloodPressureMeasurement(
            measuredAt: nil, systolic: 128, diastolic: 80, pulse: nil, rawPacket: Data(packet)
        ))
    }

    @Test func convertsKilopascalWithNegativeExponent() throws {
        let measurement = try parse([0x01, 0xB4, 0xF0, 0x71, 0xF0, 0x80, 0xF0])
        #expect(measurement.systolic == 135)
        #expect(measurement.diastolic == 85)
    }

    @Test(arguments: [0x07FE, 0x07FF, 0x0800, 0x0801, 0x0802] as [UInt16])
    func rejectsSpecialPressureValues(rawValue: UInt16) {
        #expect(throws: BloodPressurePacketError.missingPressure) {
            try parse([0x00, UInt8(rawValue & 0xFF), UInt8(rawValue >> 8), 0x50, 0x00, 0x60, 0x00])
        }
    }

    @Test func treatsSpecialPulseValueAsMissing() throws {
        let measurement = try parse([0x04, 0x80, 0x00, 0x50, 0x00, 0x60, 0x00, 0xFF, 0x07])
        #expect(measurement.pulse == nil)
    }

    @Test(arguments: [
        [],
        [0x00, 0x80, 0x00, 0x50],
        [0x02, 0x80, 0x00, 0x50, 0x00, 0x60, 0x00, 0xEA, 0x07],
        [0x04, 0x80, 0x00, 0x50, 0x00, 0x60, 0x00, 0x46],
    ] as [[UInt8]])
    func rejectsTruncatedPacket(bytes: [UInt8]) {
        #expect(throws: BloodPressurePacketError.truncated) {
            try parse(bytes)
        }
    }

    @Test(arguments: [
        [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
        [0xEA, 0x07, 0x02, 0x1E, 0x07, 0x1E, 0x0F],
        [0xEA, 0x07, 0x0C, 0x0C, 0x19, 0x1E, 0x0F],
    ] as [[UInt8]])
    func treatsInvalidDateAsMissing(dateBytes: [UInt8]) throws {
        let measurement = try parse([0x02, 0x80, 0x00, 0x50, 0x00, 0x60, 0x00] + dateBytes)
        #expect(measurement.measuredAt == nil)
        #expect(measurement.systolic == 128)
    }

    @Test func encodesCurrentTime() throws {
        let sunday = try Date("2026-12-13T07:30:15+09:00", strategy: .iso8601)
        let encodedTime = CurrentTimeEncoder(timeZone: japanTime).encode(sunday)
        #expect(encodedTime == Data([0xEA, 0x07, 0x0C, 0x0D, 0x07, 0x1E, 0x0F, 0x07, 0x00, 0x00]))
    }
}
