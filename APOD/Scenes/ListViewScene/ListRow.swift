//
//  ListRow.swift
//  APOD
//
//  One row in the day-driven list:
//   - `.entry`       a complete, cached entry (image cached, or a video)
//   - `.downloading` metadata is known but the image is still downloading
//   - `.missing`     a day that hasn't been loaded (needs a connection)
//

import Foundation

enum ListRow: Identifiable, Hashable {
    case entry(AstroModel)
    case downloading(AstroModel)
    case missing(dateString: String, date: Date?)

    var id: String {
        switch self {
        case .entry(let model): return model.id
        case .downloading(let model): return model.id
        case .missing(let dateString, _): return dateString
        }
    }

    /// The domain model, if this row has one.
    var model: AstroModel? {
        switch self {
        case .entry(let model), .downloading(let model): return model
        case .missing: return nil
        }
    }

    /// True only for a complete, cached entry.
    var isEntry: Bool {
        if case .entry = self { return true }
        return false
    }

    /// Human-friendly date shown on the row.
    var displayDate: String {
        switch self {
        case .entry(let model), .downloading(let model):
            return model.displayDate
        case .missing(let dateString, let date):
            guard let date else { return dateString }
            return date.formatted(.dateTime.month(.wide).day().year())
        }
    }
}
