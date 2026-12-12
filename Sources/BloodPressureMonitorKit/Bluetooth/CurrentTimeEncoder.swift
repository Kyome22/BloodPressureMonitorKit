//
//  CurrentTimeEncoder.swift
//  BloodPressureMonitorKit
//
//  Created by Takuto Nakamura on 2026/12/12.
//

import Foundation

struct CurrentTimeEncoder {
    var timeZone = TimeZone.current

    func encode(_ date: Date) -> Data {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second, .weekday],
            from: date
        )
        let year = UInt16(components.year!)
        let mondayBasedWeekday = (components.weekday! + 5) % 7 + 1
        let fractionsOfSecond: UInt8 = 0
        let adjustReason: UInt8 = 0
        return Data([
            UInt8(year & 0xFF),
            UInt8(year >> 8),
            UInt8(components.month!),
            UInt8(components.day!),
            UInt8(components.hour!),
            UInt8(components.minute!),
            UInt8(components.second!),
            UInt8(mondayBasedWeekday),
            fractionsOfSecond,
            adjustReason,
        ])
    }
}
