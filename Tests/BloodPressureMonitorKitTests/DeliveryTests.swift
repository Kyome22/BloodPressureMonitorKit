//
//  DeliveryTests.swift
//  BloodPressureMonitorKitTests
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation
import Testing
@testable import BloodPressureMonitorKit

@MainActor
struct DeliveryTests {
    private func makeMeasurement(systolic: Int) -> BloodPressureMeasurement {
        BloodPressureMeasurement(measuredAt: nil, systolic: systolic, diastolic: 80, pulse: nil, rawPacket: Data())
    }

    @Test func deliversMeasurementsReceivedBeforeSubscription() async {
        let delivery = MeasurementDelivery()
        delivery.send(makeMeasurement(systolic: 120))
        delivery.send(makeMeasurement(systolic: 130))
        var iterator = delivery.makeStream().makeAsyncIterator()
        #expect(await iterator.next()?.systolic == 120)
        #expect(await iterator.next()?.systolic == 130)
    }

    @Test func keepsMeasurementsReceivedAfterSubscriptionEnds() async {
        let delivery = MeasurementDelivery()
        let subscription = Task {
            for await _ in delivery.makeStream() {}
        }
        await Task.yield()
        subscription.cancel()
        await subscription.value
        delivery.send(makeMeasurement(systolic: 140))
        var iterator = delivery.makeStream().makeAsyncIterator()
        #expect(await iterator.next()?.systolic == 140)
    }

    @Test func deliversMeasurementToEverySubscriber() async {
        let delivery = MeasurementDelivery()
        var firstIterator = delivery.makeStream().makeAsyncIterator()
        var secondIterator = delivery.makeStream().makeAsyncIterator()
        delivery.send(makeMeasurement(systolic: 120))
        #expect(await firstIterator.next()?.systolic == 120)
        #expect(await secondIterator.next()?.systolic == 120)
    }

    @Test func startsStateStreamWithCurrentState() async {
        let delivery = StateDelivery()
        delivery.state.connectionStatus = .waiting
        var iterator = delivery.makeStream().makeAsyncIterator()
        #expect(await iterator.next()?.connectionStatus == .waiting)
        delivery.state.connectionStatus = .connecting
        delivery.state.connectionStatus = .connected
        #expect(await iterator.next()?.connectionStatus == .connected)
    }
}
