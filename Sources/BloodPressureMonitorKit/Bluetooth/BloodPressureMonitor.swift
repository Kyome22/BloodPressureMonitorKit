//
//  BloodPressureMonitor.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import CoreBluetooth
import Foundation
import OSLog

@MainActor
public final class BloodPressureMonitor: NSObject {
    public static let shared = BloodPressureMonitor()

    private static let bloodPressureService = CBUUID(string: "1810")
    private static let bloodPressureMeasurement = CBUUID(string: "2A35")
    private static let currentTime = CBUUID(string: "2A2B")
    private static let advertisedNamePrefix = "blesmart_"

    private let stateDelivery = StateDelivery()
    private let measurementDelivery = MeasurementDelivery()
    private let logger = Logger(subsystem: "BloodPressureMonitorKit", category: "Bluetooth")
    private var centralManager: CBCentralManager?
    private var activePeripheral: CBPeripheral?

    public private(set) var currentState: BloodPressureMonitorState {
        get { stateDelivery.state }
        set { stateDelivery.state = newValue }
    }

    override private init() {
        super.init()
    }

    public func stateStream() -> AsyncStream<BloodPressureMonitorState> {
        stateDelivery.makeStream()
    }

    public func measurementStream() -> AsyncStream<BloodPressureMeasurement> {
        measurementDelivery.makeStream()
    }

    public func startMonitoring(registeredIdentifier: UUID?) {
        guard centralManager == nil else { return }
        currentState.registeredIdentifier = registeredIdentifier
        centralManager = CBCentralManager(delegate: self, queue: .main)
    }

    public func startRegistration() {
        guard let centralManager, centralManager.state == .poweredOn else { return }
        releaseActivePeripheral()
        currentState.error = nil
        currentState.isRegistering = true
        currentState.connectionStatus = .searching
        centralManager.scanForPeripherals(withServices: nil)
    }

    public func finishRegistration() {
        guard currentState.connectionStatus != .connected else { return }
        endRegistration()
        releaseActivePeripheral()
        connectToRegisteredMonitor()
    }

    public func connectToRegisteredMonitor() {
        guard let centralManager, centralManager.state == .poweredOn else { return }
        guard let registeredIdentifier = currentState.registeredIdentifier else {
            currentState.connectionStatus = .unregistered
            return
        }
        guard let peripheral = centralManager.retrievePeripherals(withIdentifiers: [registeredIdentifier]).first else {
            currentState.connectionStatus = .unregistered
            currentState.error = .registeredMonitorNotFound
            return
        }
        currentState.error = nil
        currentState.connectionStatus = .waiting
        connect(to: peripheral)
    }

    private func connect(to peripheral: CBPeripheral) {
        activePeripheral = peripheral
        peripheral.delegate = self
        centralManager?.connect(peripheral)
    }

    private func releaseActivePeripheral() {
        guard let peripheral = activePeripheral else { return }
        activePeripheral = nil
        peripheral.delegate = nil
        if centralManager?.state == .poweredOn {
            centralManager?.cancelPeripheralConnection(peripheral)
        }
    }

    private func endRegistration() {
        currentState.isRegistering = false
        if centralManager?.state == .poweredOn {
            centralManager?.stopScan()
        }
    }

    private func stopConnection(error: BloodPressureMonitorError) {
        endRegistration()
        releaseActivePeripheral()
        currentState.connectionStatus = currentState.registeredIdentifier == nil ? .unregistered : .disconnected
        currentState.error = error
    }

    private func log(_ message: @autoclosure () -> String) {
        #if DEBUG
        let text = message()
        logger.debug("\(text, privacy: .public)")
        #endif
    }
}

extension BloodPressureMonitor: @MainActor CBCentralManagerDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            connectToRegisteredMonitor()
        case .unknown, .resetting:
            endRegistration()
            releaseActivePeripheral()
            currentState.connectionStatus = .preparing
        default:
            endRegistration()
            releaseActivePeripheral()
            currentState.connectionStatus = .bluetoothUnavailable
        }
    }

    public func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        guard currentState.isRegistering, activePeripheral == nil else { return }
        let advertisedName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let name = advertisedName ?? peripheral.name ?? ""
        guard name.lowercased().hasPrefix(Self.advertisedNamePrefix) else { return }
        log("discovered name=\(name) rssi=\(RSSI) advertisement=\(advertisementData)")
        central.stopScan()
        currentState.connectionStatus = .connecting
        connect(to: peripheral)
    }

    public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard peripheral == activePeripheral else { return }
        log("connected \(peripheral.identifier)")
        currentState.connectionStatus = .connecting
        peripheral.discoverServices(nil)
    }

    public func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral,
        error: (any Error)?
    ) {
        guard peripheral == activePeripheral else { return }
        log("failed to connect: \(String(describing: error))")
        stopConnection(error: .connectionFailed(reason: error?.localizedDescription))
    }

    public func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: (any Error)?
    ) {
        guard peripheral == activePeripheral else { return }
        log("disconnected: \(String(describing: error))")
        if currentState.isRegistering {
            stopConnection(error: .registrationInterrupted(reason: error?.localizedDescription))
        } else if let error = error as? CBError, error.code == .peerRemovedPairingInformation {
            stopConnection(error: .pairingInformationRemoved)
        } else {
            currentState.connectionStatus = .waiting
            connect(to: peripheral)
        }
    }
}

extension BloodPressureMonitor: @MainActor CBPeripheralDelegate {
    public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: (any Error)?) {
        guard peripheral == activePeripheral else { return }
        let services = peripheral.services ?? []
        log("services \(services.map(\.uuid.uuidString)) error=\(String(describing: error))")
        guard services.contains(where: { $0.uuid == Self.bloodPressureService }) else {
            stopConnection(error: .unsupportedDevice)
            return
        }
        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    public func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: (any Error)?
    ) {
        guard peripheral == activePeripheral else { return }
        let characteristics = service.characteristics ?? []
        for characteristic in characteristics {
            log("characteristic \(service.uuid)/\(characteristic.uuid) properties=\(characteristic.properties.rawValue)")
        }
        if let currentTime = characteristics.first(where: { $0.uuid == Self.currentTime }),
           currentTime.properties.contains(.write) {
            peripheral.writeValue(CurrentTimeEncoder().encode(.now), for: currentTime, type: .withResponse)
        }
        guard service.uuid == Self.bloodPressureService else { return }
        guard let measurement = characteristics.first(where: { $0.uuid == Self.bloodPressureMeasurement }) else {
            stopConnection(error: .unsupportedDevice)
            return
        }
        peripheral.setNotifyValue(true, for: measurement)
    }

    public func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateNotificationStateFor characteristic: CBCharacteristic,
        error: (any Error)?
    ) {
        guard peripheral == activePeripheral, characteristic.uuid == Self.bloodPressureMeasurement else { return }
        log("subscribed=\(characteristic.isNotifying) error=\(String(describing: error))")
        if let error {
            stopConnection(error: .subscriptionFailed(reason: error.localizedDescription))
            return
        }
        currentState.registeredIdentifier = peripheral.identifier
        endRegistration()
        currentState.error = nil
        currentState.connectionStatus = .connected
    }

    public func peripheral(
        _ peripheral: CBPeripheral,
        didWriteValueFor characteristic: CBCharacteristic,
        error: (any Error)?
    ) {
        guard peripheral == activePeripheral else { return }
        log("wrote \(characteristic.uuid) error=\(String(describing: error))")
        if error != nil {
            currentState.error = .clockSettingFailed
        }
    }

    public func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: (any Error)?
    ) {
        guard peripheral == activePeripheral, characteristic.uuid == Self.bloodPressureMeasurement else { return }
        if let error {
            currentState.error = .receptionFailed(reason: error.localizedDescription)
            return
        }
        guard let packet = characteristic.value else { return }
        log("received \(packet.hexadecimalString)")
        do {
            measurementDelivery.send(try BloodPressurePacketParser().parse(packet))
        } catch {
            currentState.error = .unreadablePacket(packet)
        }
    }
}
