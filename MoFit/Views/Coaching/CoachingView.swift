import SwiftUI
import SwiftData

struct CoachingView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = CoachingViewModel()
    @Binding var targetSets: Int
    @Binding var targetRepsPerSet: Int
    @State private var showAppliedToast = false

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    header
                    remainingBadge
                    beforeButton
                    afterButton
                    maxReachedNotice
                    todayResults
                    recommendationView
                    errorView
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
        }
        .onAppear { viewModel.loadToday(context: modelContext) }
    }

    // MARK: - Header

    private var header: some View {
        Text("AI 코칭")
            .font(.title.weight(.bold))
            .foregroundStyle(AppColors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Remaining Badge

    private var remainingBadge: some View {
        Text("오늘 \(viewModel.remainingCount)/\(AppConstants.maxCoachingPerDay) 남음")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(AppColors.accent, in: Capsule())
    }

    // MARK: - Before Button

    private var beforeButton: some View {
        let used = viewModel.todayCoachings.contains { $0.type == CoachingRecord.CoachingType.before.rawValue }
        let enabled = viewModel.remainingCount > 0 && !used && !viewModel.isLoading

        return Button {
            Task {
                await viewModel.requestCoaching(type: .before, context: modelContext)
            }
        } label: {
            ZStack {
                Text("운동 전 코칭 받기")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(enabled ? .black : AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        enabled ? AppColors.accent : AppColors.surface,
                        in: RoundedRectangle(cornerRadius: 14)
                    )
                    .opacity(viewModel.isLoading ? 0.5 : 1)

                if viewModel.isLoading {
                    ProgressView()
                        .tint(AppColors.textPrimary)
                }
            }
        }
        .disabled(!enabled)
    }

    // MARK: - After Button

    @ViewBuilder
    private var afterButton: some View {
        let used = viewModel.todayCoachings.contains { $0.type == CoachingRecord.CoachingType.after.rawValue }
        let enabled = viewModel.remainingCount > 0 && !used && viewModel.hasTodayWorkout && !viewModel.isLoading

        Button {
            Task {
                await viewModel.requestCoaching(type: .after, context: modelContext)
            }
        } label: {
            ZStack {
                Text("운동 후 코칭 받기")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(enabled ? .black : AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        enabled ? AppColors.accent : AppColors.surface,
                        in: RoundedRectangle(cornerRadius: 14)
                    )
                    .opacity(viewModel.isLoading ? 0.5 : 1)

                if viewModel.isLoading {
                    ProgressView()
                        .tint(AppColors.textPrimary)
                }
            }
        }
        .disabled(!enabled)

        if !viewModel.hasTodayWorkout {
            Text("오늘 운동을 먼저 시작해보세요")
                .font(.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
    }

    // MARK: - Max Reached Notice

    @ViewBuilder
    private var maxReachedNotice: some View {
        if viewModel.remainingCount <= 0 {
            Text("내일 다시 이용할 수 있어요")
                .font(.subheadline)
                .foregroundStyle(AppColors.textSecondary)
                .padding(.top, 4)
        }
    }

    // MARK: - Today Results

    @ViewBuilder
    private var todayResults: some View {
        if !viewModel.todayCoachings.isEmpty {
            VStack(alignment: .leading, spacing: 16) {
                Text("오늘의 코칭 결과")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppColors.textPrimary)

                ForEach(viewModel.todayCoachings, id: \.date) { record in
                    coachingCard(record)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
        }
    }

    private func coachingCard(_ record: CoachingRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: record.coachingType == .before ? "sun.rise.fill" : "moon.fill")
                    .foregroundStyle(AppColors.accent)

                Text(coachingLabel(record))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppColors.textSecondary)
            }

            Text(record.message)
                .font(.body)
                .foregroundStyle(AppColors.textPrimary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
    }

    private func coachingLabel(_ record: CoachingRecord) -> String {
        let typeText = record.coachingType == .before ? "운동 전" : "운동 후"
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "\(typeText) (\(formatter.string(from: record.date)))"
    }

    // MARK: - Recommendation

    @ViewBuilder
    private var recommendationView: some View {
        if let rec = viewModel.lastRecommendation {
            VStack(spacing: 12) {
                Text("AI 추천: \(rec.sets)세트 \(rec.reps)개")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppColors.textPrimary)

                Button {
                    targetSets = rec.sets
                    targetRepsPerSet = rec.reps
                    showAppliedToast = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        showAppliedToast = false
                    }
                } label: {
                    Text(showAppliedToast ? "적용됨!" : "홈에 적용하기")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(AppColors.accent, in: Capsule())
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Error View

    @ViewBuilder
    private var errorView: some View {
        if viewModel.errorMessage != nil {
            VStack(spacing: 12) {
                Text("연결을 확인해주세요")
                    .font(.subheadline)
                    .foregroundStyle(AppColors.textSecondary)

                Button {
                    viewModel.errorMessage = nil
                } label: {
                    Text("다시 시도")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppColors.accent)
                }
            }
            .padding(.top, 8)
        }
    }
}
