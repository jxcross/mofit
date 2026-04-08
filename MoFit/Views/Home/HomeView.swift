import SwiftUI
import SwiftData

struct HomeView: View {
    @Binding var startWorkoutTrigger: Bool

    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]

    @State private var viewModel = HomeViewModel()
    @State private var showTracking = false
    @State private var showProfileEdit = false
    @State private var showResult = false
    @State private var completedSession: WorkoutSession?
    @State private var previousSession: WorkoutSession?

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                ScrollView {
                    VStack(spacing: 24) {
                        summaryCard
                        startButton
                        todaySetRecords
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { viewModel.loadTodaySessions(context: modelContext) }
        .onChange(of: startWorkoutTrigger) { _, newValue in
            if newValue {
                startWorkoutTrigger = false
                showTracking = true
            }
        }
        .fullScreenCover(isPresented: $showTracking, onDismiss: onTrackingDismissed) {
            TrackingView(restDuration: profile?.restDurationSeconds ?? AppConstants.defaultRestDuration) { session in
                completedSession = session
                showTracking = false
            }
        }
        .sheet(isPresented: $showProfileEdit) {
            if let profile {
                ProfileEditView(profile: profile)
            }
        }
        .sheet(isPresented: $showResult, onDismiss: {
            viewModel.loadTodaySessions(context: modelContext)
        }) {
            if let session = completedSession {
                ResultSummarySheet(session: session, previousSession: previousSession) {
                    showResult = false
                }
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button { showProfileEdit = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(AppColors.textSecondary)
            }

            Spacer()

            Text("모핏")
                .font(.title3.weight(.bold))
                .foregroundStyle(AppColors.accent)

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(displayName)
                    .font(.subheadline)
                    .foregroundStyle(AppColors.textPrimary)
                Text(todayDateString)
                    .font(.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }

    // MARK: - Summary Card

    private var summaryCard: some View {
        Group {
            if viewModel.todaySessions.isEmpty {
                Text("아직 오늘 운동 기록이 없어요")
                    .font(.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
            } else {
                Text("\(viewModel.todayTotalSets)세트 · \(viewModel.todayTotalReps)개 · \(viewModel.todayTotalDuration / 60)분")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // MARK: - Start Button

    private var startButton: some View {
        Button {
            showTracking = true
        } label: {
            Text("운동 시작")
                .font(.title2.weight(.bold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .background(AppColors.accent, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Today Set Records

    @ViewBuilder
    private var todaySetRecords: some View {
        if !viewModel.todaySessions.isEmpty {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(viewModel.todaySessions, id: \.date) { session in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(sessionTimeString(session.date))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppColors.textSecondary)

                        ForEach(Array(session.setReps.enumerated()), id: \.offset) { index, reps in
                            HStack {
                                Text("세트 \(index + 1)")
                                    .foregroundStyle(AppColors.textSecondary)
                                Spacer()
                                Text("\(reps)개")
                                    .foregroundStyle(AppColors.textPrimary)
                            }
                            .font(.body)
                        }
                    }
                }
            }
            .padding(.top, 8)
        }
    }

    // MARK: - Helpers

    private var displayName: String {
        guard let goal = profile?.goal, !goal.isEmpty else { return "사용자" }
        return goal.components(separatedBy: " ").first ?? "사용자"
    }

    private var todayDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d"
        return formatter.string(from: Date())
    }

    private func sessionTimeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "a h:mm"
        return formatter.string(from: date)
    }

    private func onTrackingDismissed() {
        guard let session = completedSession else { return }
        modelContext.insert(session)
        previousSession = fetchPreviousSession()
        showResult = true
    }

    private func fetchPreviousSession() -> WorkoutSession? {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { session in
                session.date < startOfDay
            },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try? modelContext.fetch(descriptor).first
    }
}
