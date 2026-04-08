import SwiftUI

struct ResultSummarySheet: View {
    let session: WorkoutSession
    let previousSession: WorkoutSession?
    var onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Text("운동 완료!")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(AppColors.accent)
                .padding(.top, 32)

            Text(encouragementMessage)
                .font(.body)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            VStack(spacing: 8) {
                Text("총 \(session.totalSets)세트 \u{00B7} \(session.totalReps)개")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)

                Text(formatDuration(session.durationSeconds))
                    .font(.title3)
                    .foregroundStyle(AppColors.textSecondary)
            }

            VStack(spacing: 8) {
                ForEach(Array(session.setReps.enumerated()), id: \.offset) { index, reps in
                    HStack {
                        Text("세트 \(index + 1)")
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(reps)개")
                            .foregroundStyle(.white)
                    }
                    .font(.body)
                    .padding(.horizontal, 32)
                }
            }

            Spacer()

            Button(action: onDismiss) {
                Text("확인")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(AppColors.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .background(AppColors.background)
    }

    // MARK: - Encouragement

    private var encouragementMessage: String {
        guard let previous = previousSession else {
            return "첫 운동 완료! 대단해요!"
        }

        let diff = session.totalReps - previous.totalReps
        if diff > 0 {
            return "지난번보다 \(diff)개 더 했어요!"
        } else if diff < 0 {
            return "꾸준히 하는 게 중요해요! 다음에 더 힘내봐요"
        } else {
            return "안정적으로 유지하고 있어요!"
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return "\(m)분 \(s)초"
    }
}
