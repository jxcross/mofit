import SwiftUI

struct RecordDetailView: View {
    let dayRecord: DayRecord

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                workoutSummary
                sessionRecords
                if !dayRecord.coachingRecords.isEmpty {
                    coachingSection
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
        .background(AppColors.background)
        .navigationTitle(navigationDateText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .preferredColorScheme(.dark)
    }

    // MARK: - Workout Summary

    private var workoutSummary: some View {
        VStack(spacing: 12) {
            HStack(spacing: 32) {
                VStack(spacing: 4) {
                    Text("운동 시간")
                        .font(.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    Text("\(dayRecord.totalDuration / 60)분")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(AppColors.accent)
                }

                VStack(spacing: 4) {
                    Text("총 스쿼트")
                        .font(.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    Text("\(dayRecord.totalReps)개")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(AppColors.accent)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Session Records

    private var sessionRecords: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(dayRecord.sessions.enumerated()), id: \.element.date) { index, session in
                VStack(alignment: .leading, spacing: 8) {
                    if dayRecord.sessions.count > 1 {
                        Text(sessionTimeString(session.date))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppColors.textSecondary)
                    }

                    ForEach(Array(session.setReps.enumerated()), id: \.offset) { setIndex, reps in
                        HStack {
                            Text("세트 \(setIndex + 1)")
                                .foregroundStyle(AppColors.textSecondary)
                            Spacer()
                            Text("\(reps)개")
                                .foregroundStyle(AppColors.accent)
                        }
                        .font(.body)
                    }
                }

                if index < dayRecord.sessions.count - 1 {
                    Divider()
                        .overlay(AppColors.surfaceLight)
                }
            }
        }
    }

    // MARK: - Coaching Section

    private var coachingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()
                .overlay(AppColors.surfaceLight)

            Text("AI 코칭")
                .font(.headline.weight(.bold))
                .foregroundStyle(AppColors.textPrimary)

            ForEach(dayRecord.coachingRecords, id: \.date) { record in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: record.type == "before" ? "figure.walk" : "figure.cooldown")
                            .foregroundStyle(AppColors.accent)
                        Text("\(coachingTypeLabel(record.type)) (\(sessionTimeString(record.date)))")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppColors.textSecondary)
                    }

                    Text(record.message)
                        .font(.body)
                        .foregroundStyle(AppColors.textPrimary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    // MARK: - Helpers

    private var navigationDateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        let calendar = Calendar.current
        if calendar.component(.year, from: dayRecord.date) == calendar.component(.year, from: Date()) {
            formatter.dateFormat = "M월 d일"
        } else {
            formatter.dateFormat = "yyyy년 M월 d일"
        }
        return formatter.string(from: dayRecord.date)
    }

    private func sessionTimeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "a h:mm"
        return formatter.string(from: date)
    }

    private func coachingTypeLabel(_ type: String) -> String {
        type == "before" ? "운동 전" : "운동 후"
    }
}
