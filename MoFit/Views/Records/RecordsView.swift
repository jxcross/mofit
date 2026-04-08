import SwiftUI
import SwiftData

struct RecordsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = RecordsViewModel()
    var onStartWorkout: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                if viewModel.dayRecords.isEmpty {
                    emptyState
                } else {
                    recordsList
                }
            }
            .navigationTitle("운동 기록")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .onAppear { viewModel.load(context: modelContext) }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Text("아직 운동 기록이 없어요\n첫 운동을 시작해보세요!")
                .font(.body)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                onStartWorkout()
            } label: {
                Text("운동 시작")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.black)
                    .frame(width: 200, height: 50)
                    .background(AppColors.accent, in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // MARK: - Records List

    private var recordsList: some View {
        List(viewModel.dayRecords) { record in
            NavigationLink(destination: RecordDetailView(dayRecord: record)) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(dateText(for: record.date))
                            .font(.body.weight(.semibold))
                            .foregroundStyle(AppColors.textPrimary)

                        Text("\(record.totalSets)세트 · \(record.totalReps)개 · \(record.totalDuration / 60)분")
                            .font(.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                    }

                    Spacer()
                }
                .padding(.vertical, 4)
            }
            .listRowBackground(AppColors.background)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    // MARK: - Date Formatting

    private func dateText(for date: Date) -> String {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")

        if calendar.isDateInToday(date) {
            formatter.dateFormat = "M월 d일"
            return formatter.string(from: date) + " (오늘)"
        } else if calendar.component(.year, from: date) == calendar.component(.year, from: Date()) {
            formatter.dateFormat = "M월 d일"
        } else {
            formatter.dateFormat = "yyyy년 M월 d일"
        }

        return formatter.string(from: date)
    }
}
