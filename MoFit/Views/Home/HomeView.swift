import SwiftUI
import SwiftData

struct ExerciseType: Identifiable {
    let id: String
    let name: String
    let icon: String
    let isAvailable: Bool
}

private let exerciseTypes: [ExerciseType] = [
    ExerciseType(id: "squat", name: "스쿼트", icon: "figure.strengthtraining.traditional", isAvailable: true),
    ExerciseType(id: "pushup", name: "푸쉬업", icon: "figure.cooldown", isAvailable: false),
    ExerciseType(id: "lunge", name: "런지", icon: "figure.walk", isAvailable: false),
    ExerciseType(id: "plank", name: "플랭크", icon: "figure.core.training", isAvailable: false),
]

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
    @State private var selectedExercise: String = "squat"
    @Binding var targetSets: Int
    @Binding var targetRepsPerSet: Int

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                ScrollView {
                    VStack(spacing: 20) {
                        exerciseSelector
                        workoutConfigCard
                        startButton
                        todayRecordCard
                        exerciseGrid
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 32)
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
            TrackingView(
                restDuration: profile?.restDurationSeconds ?? AppConstants.defaultRestDuration,
                targetSets: targetSets,
                targetRepsPerSet: targetRepsPerSet
            ) { session in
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
            Text("모핏")
                .font(.title2.weight(.bold))
                .foregroundStyle(AppColors.textPrimary)

            Spacer()

            Button { showProfileEdit = true } label: {
                Image(systemName: "person.circle")
                    .font(.title2)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }

    // MARK: - Exercise Selector Pill

    private var exerciseSelector: some View {
        HStack(spacing: 6) {
            Text(exerciseTypes.first { $0.id == selectedExercise }?.name ?? "스쿼트")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppColors.textPrimary)
            Image(systemName: "chevron.down")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppColors.textSecondary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(AppColors.surface, in: Capsule())
    }

    // MARK: - Workout Config

    private var workoutConfigCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text("세트 수")
                    .font(.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                Spacer()
                HStack(spacing: 16) {
                    Button { if targetSets > 1 { targetSets -= 1 } } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(targetSets > 1 ? AppColors.accent : AppColors.textSecondary.opacity(0.3))
                    }
                    .disabled(targetSets <= 1)

                    Text("\(targetSets)")
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppColors.textPrimary)
                        .frame(width: 30)

                    Button { if targetSets < 10 { targetSets += 1 } } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(targetSets < 10 ? AppColors.accent : AppColors.textSecondary.opacity(0.3))
                    }
                    .disabled(targetSets >= 10)
                }
            }

            Divider().background(AppColors.surfaceLight)

            HStack {
                Text("세트당 횟수")
                    .font(.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                Spacer()
                HStack(spacing: 16) {
                    Button { if targetRepsPerSet > 5 { targetRepsPerSet -= 5 } } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(targetRepsPerSet > 5 ? AppColors.accent : AppColors.textSecondary.opacity(0.3))
                    }
                    .disabled(targetRepsPerSet <= 5)

                    Text("\(targetRepsPerSet)")
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppColors.textPrimary)
                        .frame(width: 30)

                    Button { if targetRepsPerSet < 50 { targetRepsPerSet += 5 } } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(targetRepsPerSet < 50 ? AppColors.accent : AppColors.textSecondary.opacity(0.3))
                    }
                    .disabled(targetRepsPerSet >= 50)
                }
            }
        }
        .padding(16)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Start Button

    private var startButton: some View {
        Button {
            showTracking = true
        } label: {
            Text("운동 시작")
                .font(.title3.weight(.bold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(AppColors.accent, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Today Record Card

    private var todayRecordCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("오늘의 기록")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppColors.textSecondary)

            if viewModel.todaySessions.isEmpty {
                Text("첫 운동을 시작해보세요!")
                    .font(.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 8) {
                    HStack {
                        Text("\(viewModel.todayTotalSets)세트 · \(viewModel.todayTotalReps)개 · \(viewModel.todayTotalDuration / 60)분")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(AppColors.textPrimary)
                        Spacer()
                    }

                    ForEach(viewModel.todaySessions, id: \.date) { session in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(sessionTimeString(session.date))
                                .font(.caption)
                                .foregroundStyle(AppColors.textSecondary)

                            ForEach(Array(session.setReps.enumerated()), id: \.offset) { index, reps in
                                HStack {
                                    Text("세트 \(index + 1)")
                                        .font(.subheadline)
                                        .foregroundStyle(AppColors.textSecondary)
                                    Spacer()
                                    Text("\(reps)개")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AppColors.textPrimary)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Exercise Grid

    private var exerciseGrid: some View {
        VStack(spacing: 16) {
            Text("운동 선택")
                .font(.body.weight(.semibold))
                .foregroundStyle(AppColors.textPrimary)

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                ForEach(exerciseTypes) { exercise in
                    exerciseCard(exercise)
                }
            }
        }
    }

    private func exerciseCard(_ exercise: ExerciseType) -> some View {
        let isSelected = exercise.id == selectedExercise

        return Button {
            guard exercise.isAvailable else { return }
            selectedExercise = exercise.id
        } label: {
            VStack(spacing: 10) {
                Image(systemName: exercise.icon)
                    .font(.system(size: 36))
                    .foregroundStyle(isSelected ? AppColors.accent : (exercise.isAvailable ? AppColors.textSecondary : AppColors.textSecondary.opacity(0.4)))

                Text(exercise.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(isSelected ? AppColors.accent : (exercise.isAvailable ? AppColors.textPrimary : AppColors.textSecondary.opacity(0.4)))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 110)
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? AppColors.accent : Color.clear, lineWidth: 1.5)
            )
        }
        .disabled(!exercise.isAvailable)
    }

    // MARK: - Helpers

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
