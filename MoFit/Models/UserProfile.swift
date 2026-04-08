import Foundation
import SwiftData

enum Gender: String, Codable, CaseIterable {
    case male = "남성"
    case female = "여성"
}

enum BodyType: String, Codable, CaseIterable {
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

@Model
final class UserProfile {
    var gender: String
    var heightCm: Double
    var weightKg: Double
    var bodyType: String
    var goal: String
    var createdAt: Date

    init(gender: Gender, heightCm: Double, weightKg: Double, bodyType: BodyType, goal: String) {
        self.gender = gender.rawValue
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.bodyType = bodyType.rawValue
        self.goal = goal
        self.createdAt = Date()
    }

    var genderEnum: Gender {
        Gender(rawValue: gender) ?? .male
    }

    var bodyTypeEnum: BodyType {
        BodyType(rawValue: bodyType) ?? .normal
    }
}
