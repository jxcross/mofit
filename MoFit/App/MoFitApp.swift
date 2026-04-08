import SwiftUI
import SwiftData

@main
struct MoFitApp: App {
    var body: some Scene {
        WindowGroup {
            Text("MoFit")
        }
        .modelContainer(for: [
            UserProfile.self,
            WorkoutSession.self,
            CoachingRecord.self
        ])
    }
}
