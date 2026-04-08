import SwiftUI

// MARK: - Color Hex Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r, g, b: Double
        switch hex.count {
        case 6:
            r = Double((int >> 16) & 0xFF) / 255.0
            g = Double((int >> 8) & 0xFF) / 255.0
            b = Double(int & 0xFF) / 255.0
        default:
            r = 1; g = 1; b = 1
        }
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - Colors

enum AppColors {
    static let accent = Color(hex: "32FF7E")       // 라임 그린
    static let background = Color.black
    static let surface = Color(white: 0.12)
    static let surfaceLight = Color(white: 0.18)
    static let textPrimary = Color.white
    static let textSecondary = Color(white: 0.6)
}

// MARK: - Constants

enum AppConstants {
    static let palmHoldDuration: TimeInterval = 1.0
    static let countdownSeconds: Int = 5
    static let squatDownAngle: Double = 100.0
    static let squatUpAngle: Double = 160.0
    static let maxCoachingPerDay: Int = 2
    static let poseConfidenceThreshold: Float = 0.3
    static let handConfidenceThreshold: Float = 0.5
    static let palmFingerExtendedAngle: Double = 140.0
    static let defaultRestDuration: Int = 60
    static let minRestDuration: Int = 30
    static let maxRestDuration: Int = 180
    static let restDurationStep: Int = 30
    static let defaultTargetSets: Int = 3
    static let defaultTargetReps: Int = 15
    static let frameProcessingRate: Int = 10  // fps
    static let coachingContextDays: Int = 7
    static let openAIAPIKey: String = ""  // placeholder — 빌드 시 주입
    static let openAIModel: String = "gpt-4o-mini"
}
