import Foundation
import SwiftData

enum CoachingType: String, Codable {
    case before = "운동 전"
    case after = "운동 후"
}

@Model
final class CoachingRecord {
    var date: Date
    var type: String
    var message: String

    init(date: Date = Date(), type: CoachingType, message: String) {
        self.date = date
        self.type = type.rawValue
        self.message = message
    }

    var coachingType: CoachingType {
        CoachingType(rawValue: type) ?? .before
    }
}
