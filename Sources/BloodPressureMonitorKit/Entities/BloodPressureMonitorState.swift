//
//  BloodPressureMonitorState.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation

public struct BloodPressureMonitorState: Equatable, Sendable {
    public var connectionStatus: ConnectionStatus
    public var isRegistering: Bool
    public var registeredIdentifier: UUID?
    public var error: BloodPressureMonitorError?

    public init(
        connectionStatus: ConnectionStatus = .preparing,
        isRegistering: Bool = false,
        registeredIdentifier: UUID? = nil,
        error: BloodPressureMonitorError? = nil
    ) {
        self.connectionStatus = connectionStatus
        self.isRegistering = isRegistering
        self.registeredIdentifier = registeredIdentifier
        self.error = error
    }
}
