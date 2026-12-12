//
//  ConnectionStatus.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

public enum ConnectionStatus: Equatable, Sendable {
    case preparing
    case bluetoothUnavailable
    case unregistered
    case searching
    case waiting
    case connecting
    case connected
    case disconnected
}
