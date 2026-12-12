//
//  PairingGuideView.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import SwiftUI

public struct PairingGuideView: View {
    private let state: BloodPressureMonitorState
    private let onRetry: () -> Void

    public init(state: BloodPressureMonitorState, onRetry: @escaping () -> Void) {
        self.state = state
        self.onRetry = onRetry
    }

    public var body: some View {
        Form {
            Section("手順") {
                Label("血圧計の電源が切れた状態にします。", systemImage: "1.circle")
                Label("START/STOPの左隣にある小さな「⇋」ボタンを長押しし、表示部に「P」が出たらすぐ離します。10秒以上押すとBluetoothがオフになります。", systemImage: "2.circle")
                Label("iPhoneやiPadにペアリングの確認が出たら許可します。", systemImage: "3.circle")
            }
            Section {
                if state.isRegistering {
                    HStack {
                        ProgressView()
                        Text(state.connectionStatus == .searching ? "血圧計を探しています" : "登録しています")
                    }
                } else {
                    Button("もう一度探す", action: onRetry)
                }
                if let error = state.error {
                    Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
            }
        }
    }
}

#Preview("探索中") {
    PairingGuideView(state: .init(connectionStatus: .searching, isRegistering: true)) {}
}

#Preview("失敗") {
    PairingGuideView(state: .init(connectionStatus: .unregistered, error: .unsupportedDevice)) {}
}
