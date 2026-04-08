import SwiftUI
import SwiftData

@main
struct MoFitApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [
            UserProfile.self,
            WorkoutSession.self,
            CoachingRecord.self
        ])
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @State private var onboardingComplete = false

    var body: some View {
        if profiles.isEmpty && !onboardingComplete {
            OnboardingView {
                onboardingComplete = true
            }
        } else {
            HomeView()
        }
    }
}
