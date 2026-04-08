import Foundation
import SwiftData

@Model
final class UserProfile {
    var gender: String
    var heightCm: Double
    var weightKg: Double
    var bodyType: String
    var goal: String
    var restDurationSeconds: Int
    var createdAt: Date

    init(
        gender: String,
        heightCm: Double,
        weightKg: Double,
        bodyType: String,
        goal: String = "",
        restDurationSeconds: Int = 60,
        createdAt: Date = .now
    ) {
        self.gender = gender
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.bodyType = bodyType
        self.goal = goal
        self.restDurationSeconds = restDurationSeconds
        self.createdAt = createdAt
    }

    // MARK: - Gender

    enum Gender: String, CaseIterable {
        case male = "남성"
        case female = "여성"
    }

    var genderEnum: Gender? {
        Gender(rawValue: gender)
    }

    // MARK: - BodyType

    enum BodyType: String, CaseIterable {
        case slim = "마른"
        case normal = "보통"
        case muscular = "근육질"
        case overweight = "과체중"

        var icon: String {
            switch self {
            case .slim: return "figure.stand"
            case .normal: return "figure.walk"
            case .muscular: return "figure.strengthtraining.traditional"
            case .overweight: return "figure.arms.open"
            }
        }
    }

    var bodyTypeEnum: BodyType? {
        BodyType(rawValue: bodyType)
    }
}
