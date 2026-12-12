//
//  ConnectionStatusLabel.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import SwiftUI

public struct ConnectionStatusLabel: View {
    private let status: ConnectionStatus

    public init(status: ConnectionStatus) {
        self.status = status
    }

    public var body: some View {
        Label {
            VStack(alignment: .leading) {
                Text(status.title)
                Text(status.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: status.systemImage)
        }
    }
}

private extension ConnectionStatus {
    var title: LocalizedStringKey {
        switch self {
        case .preparing: "準備中"
        case .bluetoothUnavailable: "Bluetoothを利用できません"
        case .unregistered: "血圧計が未登録です"
        case .searching: "血圧計を探しています"
        case .waiting: "測定を待っています"
        case .connecting: "接続しています"
        case .connected: "接続済み"
        case .disconnected: "未接続"
        }
    }

    var message: LocalizedStringKey {
        switch self {
        case .preparing: "Bluetoothの状態を確認しています。"
        case .bluetoothUnavailable: "Bluetoothをオンにし、設定でこのアプリの使用を許可してください。"
        case .unregistered: "測定値を受信するには、血圧計を登録してください。"
        case .searching: "血圧計を近くに置いてください。"
        case .waiting: "測定するか、血圧計の「⇋」ボタンを押すと受信します。"
        case .connecting, .connected: "測定値を受信できます。"
        case .disconnected: "血圧計との接続を停止しています。"
        }
    }

    var systemImage: String {
        switch self {
        case .preparing, .searching, .connecting: "antenna.radiowaves.left.and.right"
        case .bluetoothUnavailable, .unregistered, .disconnected: "antenna.radiowaves.left.and.right.slash"
        case .waiting: "clock"
        case .connected: "checkmark.circle"
        }
    }
}

#Preview {
    ConnectionStatusLabel(status: .waiting)
}
