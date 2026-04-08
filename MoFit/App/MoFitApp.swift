import SwiftUI
import SwiftData

@main
struct MoFitApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [
            UserProfile.self,
            WorkoutSession.self,
            CoachingRecord.self
        ])
    }
}

struct ContentView: View {
    @Query private var profiles: [UserProfile]
    @State private var onboardingComplete: Bool = false

    var body: some View {
        Group {
            if profiles.isEmpty && !onboardingComplete {
                OnboardingView(onComplete: { onboardingComplete = true })
            } else {
                MainTabView()
            }
        }
        .preferredColorScheme(.dark)
    }
}
