//
//  BloodPressureMonitorError.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation

public enum BloodPressureMonitorError: Error, Equatable, Sendable {
    case registeredMonitorNotFound
    case connectionFailed(reason: String?)
    case registrationInterrupted(reason: String?)
    case pairingInformationRemoved
    case unsupportedDevice
    case subscriptionFailed(reason: String)
    case clockSettingFailed
    case receptionFailed(reason: String)
    case unreadablePacket(Data)
}

extension BloodPressureMonitorError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .registeredMonitorNotFound:
            "登録済みの血圧計が見つかりません。もう一度登録してください。"
        case let .connectionFailed(reason):
            "血圧計に接続できませんでした。\(reason ?? "")"
        case let .registrationInterrupted(reason):
            "登録が完了する前に接続が切れました。\(reason ?? "")"
        case .pairingInformationRemoved:
            "血圧計側のペアリング情報がありません。もう一度登録してください。"
        case .unsupportedDevice:
            "血圧測定値を受信できない機器です。"
        case let .subscriptionFailed(reason):
            "測定値の受信を開始できませんでした。\(reason)"
        case .clockSettingFailed:
            "血圧計の日時を設定できませんでした。測定日時がずれる可能性があります。"
        case let .receptionFailed(reason):
            "測定値を受信できませんでした。\(reason)"
        case let .unreadablePacket(packet):
            "受信した測定値を解析できませんでした。受信データ: \(packet.hexadecimalString)"
        }
    }
}
