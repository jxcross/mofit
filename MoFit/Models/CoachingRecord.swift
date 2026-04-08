import Foundation
import SwiftData

@Model
final class CoachingRecord {
    var date: Date
    var type: String
    var message: String

    init(
        date: Date = .now,
        type: String,
        message: String
    ) {
        self.date = date
        self.type = type
        self.message = message
    }

    enum CoachingType: String {
        case before = "before"
        case after = "after"
    }

    var coachingType: CoachingType? {
        CoachingType(rawValue: type)
    }
}
