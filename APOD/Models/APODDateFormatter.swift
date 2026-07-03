//
//  APODDateFormatter.swift
//  APOD
//
//  Shared formatter for APOD's `yyyy-MM-dd` date strings (UTC). Used for
//  building API queries, parsing entry dates, and persistence conversions.
//

import Foundation

nonisolated enum APODDateFormatter {
    static let utc: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
