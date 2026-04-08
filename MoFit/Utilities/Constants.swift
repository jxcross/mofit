import SwiftUI

enum AppColors {
    static let accent = Color(hex: "32FF7E")
    static let background = Color.black
    static let surface = Color(white: 0.12)
    static let surfaceLight = Color(white: 0.18)
    static let textPrimary = Color.white
    static let textSecondary = Color(white: 0.6)
}

enum AppConstants {
    static let palmHoldDuration: TimeInterval = 1.0
    static let countdownSeconds: Int = 5
    static let squatDownAngle: Double = 100.0
    static let squatUpAngle: Double = 160.0
    static let maxCoachingPerDay: Int = 2
    static let poseConfidenceThreshold: Float = 0.3
    static let handConfidenceThreshold: Float = 0.5
    static let palmFingerExtendedAngle: Double = 140.0
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        self.init(
            red: Double((rgbValue >> 16) & 0xFF) / 255.0,
            green: Double((rgbValue >> 8) & 0xFF) / 255.0,
            blue: Double(rgbValue & 0xFF) / 255.0
        )
    }
}
