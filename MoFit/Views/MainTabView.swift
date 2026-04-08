import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Int = 0
    @State private var shouldStartWorkout: Bool = false
    @State private var targetSets: Int = AppConstants.defaultTargetSets
    @State private var targetRepsPerSet: Int = AppConstants.defaultTargetReps

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(
                startWorkoutTrigger: $shouldStartWorkout,
                targetSets: $targetSets,
                targetRepsPerSet: $targetRepsPerSet
            )
            .tabItem {
                Image(systemName: "house.fill")
                Text("홈")
            }
            .tag(0)

            RecordsView {
                shouldStartWorkout = true
                selectedTab = 0
            }
            .tabItem {
                Image(systemName: "list.clipboard.fill")
                Text("기록")
            }
            .tag(1)

            CoachingView(
                targetSets: $targetSets,
                targetRepsPerSet: $targetRepsPerSet
            )
            .tabItem {
                Image(systemName: "brain.fill")
                Text("AI코칭")
            }
            .tag(2)
        }
        .tint(AppColors.accent)
    }
}
