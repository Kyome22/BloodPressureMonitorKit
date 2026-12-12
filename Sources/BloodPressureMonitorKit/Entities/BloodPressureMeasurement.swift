//
//  BloodPressureMeasurement.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation

public struct BloodPressureMeasurement: Equatable, Sendable {
    public let measuredAt: Date?
    public let systolic: Int
    public let diastolic: Int
    public let pulse: Int?
    public let rawPacket: Data

    public init(measuredAt: Date?, systolic: Int, diastolic: Int, pulse: Int?, rawPacket: Data) {
        self.measuredAt = measuredAt
        self.systolic = systolic
        self.diastolic = diastolic
        self.pulse = pulse
        self.rawPacket = rawPacket
    }
}
