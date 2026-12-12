# BloodPressureMonitorKit

A Swift library for receiving measurements directly from a blood pressure monitor over Bluetooth Low Energy.
It uses the standard Blood Pressure Profile defined by the Bluetooth SIG, and needs no vendor app, account, or server.

> [!NOTE]
> This is an unofficial project. It is not affiliated with, endorsed by, or supported by OMRON.

## Requirements

- Development with Xcode 27.2+
- Written in Swift 6.2
- Compatible with iOS 18.0+

## Supported Devices

| Device | Status |
|---|---|
| OMRON HEM-7600T | Tested |

The library looks for devices whose advertised name starts with `BLEsmart_`.
Other devices have not been tested.

## Features

- Registers a monitor and reconnects to it automatically
- Receives systolic and diastolic pressure, pulse rate, and the time of measurement
- Sets the monitor's clock when the monitor allows it
- Provides SwiftUI views for the pairing steps and the connection status

The text in the views and the error messages is currently available in Japanese only.
The pairing steps in `PairingGuideView` are written for the HEM-7600T.

## Usage

Add `NSBluetoothAlwaysUsageDescription` to your app's Info.plist.

### Receive measurements

```swift
import BloodPressureMonitorKit

let monitor = BloodPressureMonitor.shared

Task {
    for await measurement in monitor.measurementStream() {
        print(measurement.systolic, measurement.diastolic, measurement.pulse as Any)
    }
}

// Pass the identifier you saved, or nil if no monitor is registered yet.
monitor.startMonitoring(registeredIdentifier: savedIdentifier)
```

> [!IMPORTANT]
> The HEM-7600T deletes a measurement once it has been transferred, so save each one as soon as you receive it.
> Measurements that arrive while nothing is subscribed are kept in memory only, and are lost when the app quits.

### Register a monitor

Registration can start once Bluetooth is ready, after `startMonitoring(registeredIdentifier:)`.
The library does not store the identifier, so save `registeredIdentifier` from the state and pass it at the next launch.

```swift
import BloodPressureMonitorKit
import SwiftUI

struct RegistrationView: View {
    @State private var state = BloodPressureMonitor.shared.currentState

    var body: some View {
        PairingGuideView(state: state) {
            BloodPressureMonitor.shared.startRegistration()
        }
        .task {
            BloodPressureMonitor.shared.startRegistration()
            for await newState in BloodPressureMonitor.shared.stateStream() {
                state = newState
                // Save newState.registeredIdentifier here.
            }
        }
        .onDisappear {
            BloodPressureMonitor.shared.finishRegistration()
        }
    }
}
```

## Disclaimer

This library only receives and passes on measurements.
It is not a medical device, and it is not intended for diagnosis, treatment, or prevention of any disease.

OMRON is a trademark or registered trademark of its respective owner.
The Bluetooth® word mark is a registered trademark owned by Bluetooth SIG, Inc.
These names are used only to describe compatibility.

## License

BloodPressureMonitorKit is available under the [Apache License 2.0](LICENSE).
