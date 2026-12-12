//
//  MeasurementDelivery.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation

@MainActor
final class MeasurementDelivery {
    private var continuations: [UUID: AsyncStream<BloodPressureMeasurement>.Continuation] = [:]
    private var undeliveredMeasurements: [BloodPressureMeasurement] = []

    func makeStream() -> AsyncStream<BloodPressureMeasurement> {
        let (stream, continuation) = AsyncStream<BloodPressureMeasurement>.makeStream()
        let identifier = UUID()
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in
                self?.continuations[identifier] = nil
            }
        }
        undeliveredMeasurements.forEach { continuation.yield($0) }
        undeliveredMeasurements.removeAll()
        continuations[identifier] = continuation
        return stream
    }

    func send(_ measurement: BloodPressureMeasurement) {
        var isDelivered = false
        for (identifier, continuation) in continuations {
            if case .terminated = continuation.yield(measurement) {
                continuations[identifier] = nil
            } else {
                isDelivered = true
            }
        }
        if !isDelivered {
            undeliveredMeasurements.append(measurement)
        }
    }
}
