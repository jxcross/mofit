import Foundation
import SwiftData

@Observable
class OnboardingViewModel {
    var currentStep: Int = 0
    var gender: UserProfile.Gender?
    var heightCm: String = ""
    var weightKg: String = ""
    var bodyType: UserProfile.BodyType?
    var goal: String = ""

    var canProceed: Bool {
        switch currentStep {
        case 0: return gender != nil
        case 1: return Double(heightCm) != nil && Double(weightKg) != nil
        case 2: return bodyType != nil
        case 3: return true
        default: return false
        }
    }

    func next() {
        if currentStep < 3 {
            currentStep += 1
        }
    }

    func previous() {
        if currentStep > 0 {
            currentStep -= 1
        }
    }

    func save(modelContext: ModelContext) {
        let profile = UserProfile(
            gender: gender?.rawValue ?? "",
            heightCm: Double(heightCm) ?? 0,
            weightKg: Double(weightKg) ?? 0,
            bodyType: bodyType?.rawValue ?? "",
            goal: goal
        )
        modelContext.insert(profile)
    }
}
