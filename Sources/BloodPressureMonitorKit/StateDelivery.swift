//
//  StateDelivery.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation

@MainActor
final class StateDelivery {
    private var continuations: [UUID: AsyncStream<BloodPressureMonitorState>.Continuation] = [:]

    var state = BloodPressureMonitorState() {
        didSet {
            guard state != oldValue else { return }
            continuations.values.forEach { $0.yield(state) }
        }
    }

    func makeStream() -> AsyncStream<BloodPressureMonitorState> {
        let (stream, continuation) = AsyncStream<BloodPressureMonitorState>.makeStream(
            bufferingPolicy: .bufferingNewest(1)
        )
        let identifier = UUID()
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in
                self?.continuations[identifier] = nil
            }
        }
        continuation.yield(state)
        continuations[identifier] = continuation
        return stream
    }
}
