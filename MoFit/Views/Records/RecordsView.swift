import SwiftUI
import SwiftData

struct RecordsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = RecordsViewModel()
    @State private var selectedDate: Date = Date()
    @State private var displayedMonth: Date = Date()
    var onStartWorkout: () -> Void

    private var workoutDates: Set<String> {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return Set(viewModel.dayRecords.map { formatter.string(from: $0.date) })
    }

    private var selectedDayRecord: DayRecord? {
        let cal = Calendar.current
        return viewModel.dayRecords.first { cal.isDate($0.date, inSameDayAs: selectedDate) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    calendarView
                        .padding(.horizontal, 12)
                        .padding(.top, 8)

                    Divider().background(AppColors.surfaceLight).padding(.top, 8)

                    if let record = selectedDayRecord {
                        selectedDayList(record)
                    } else if viewModel.dayRecords.isEmpty {
                        emptyState
                    } else {
                        VStack {
                            Spacer()
                            Text("선택한 날짜에 운동 기록이 없어요")
                                .font(.body)
                                .foregroundStyle(AppColors.textSecondary)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("운동 기록")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .onAppear { viewModel.load(context: modelContext) }
    }

    // MARK: - Calendar

    private var calendarView: some View {
        VStack(spacing: 12) {
            // Month header with arrows
            HStack {
                Button { changeMonth(-1) } label: {
                    Image(systemName: "chevron.left")
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                Text(monthYearString(displayedMonth))
                    .font(.headline)
                    .foregroundStyle(AppColors.textPrimary)

                Spacer()

                Button { changeMonth(1) } label: {
                    Image(systemName: "chevron.right")
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            .padding(.horizontal, 8)

            // Weekday headers
            let weekdays = ["일", "월", "화", "수", "목", "금", "토"]
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 4) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day)
                        .font(.caption2)
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Calendar days
            let days = calendarDays(for: displayedMonth)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 4) {
                ForEach(days, id: \.self) { day in
                    if let day = day {
                        calendarDayCell(day)
                    } else {
                        Text("")
                            .frame(height: 42)
                    }
                }
            }
        }
    }

    private func calendarDayCell(_ date: Date) -> some View {
        let cal = Calendar.current
        let isToday = cal.isDateInToday(date)
        let isSelected = cal.isDate(date, inSameDayAs: selectedDate)
        let dayNum = cal.component(.day, from: date)
        let hasWorkout = workoutDates.contains(dateKey(date))

        return Button {
            selectedDate = date
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(AppColors.accent)
                            .frame(width: 32, height: 32)
                    } else if isToday {
                        Circle()
                            .stroke(AppColors.accent, lineWidth: 1.5)
                            .frame(width: 32, height: 32)
                    }

                    Text("\(dayNum)")
                        .font(.subheadline.weight(isToday || isSelected ? .bold : .regular))
                        .foregroundStyle(isSelected ? .black : (isToday ? AppColors.accent : AppColors.textPrimary))
                }

                Text(hasWorkout ? "🏋️" : " ")
                    .font(.system(size: 10))
            }
            .frame(height: 42)
        }
    }

    // MARK: - Selected Day List

    private func selectedDayList(_ record: DayRecord) -> some View {
        List {
            ForEach(record.sessions, id: \.date) { session in
                NavigationLink(destination: RecordDetailView(dayRecord: record)) {
                    HStack {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .font(.title3)
                            .foregroundStyle(AppColors.accent)
                            .frame(width: 40, height: 40)
                            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 10))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("스쿼트")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(AppColors.textPrimary)
                            Text("\(session.totalSets)세트 · \(session.totalReps)회 · \(formatDuration(session.durationSeconds))")
                                .font(.caption)
                                .foregroundStyle(AppColors.textSecondary)
                        }

                        Spacer()

                        Text(timeString(session.date))
                            .font(.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(AppColors.background)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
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
            Spacer()
        }
    }

    // MARK: - Calendar Helpers

    private func calendarDays(for month: Date) -> [Date?] {
        let cal = Calendar.current
        guard let range = cal.range(of: .day, in: .month, for: month),
              let firstDay = cal.date(from: cal.dateComponents([.year, .month], from: month)) else { return [] }

        let firstWeekday = cal.component(.weekday, from: firstDay) // 1=Sun
        var days: [Date?] = Array(repeating: nil, count: firstWeekday - 1)

        for day in range {
            if let date = cal.date(byAdding: .day, value: day - 1, to: firstDay) {
                days.append(date)
            }
        }

        // Pad to fill last row
        while days.count % 7 != 0 {
            days.append(nil)
        }

        return days
    }

    private func changeMonth(_ delta: Int) {
        if let newMonth = Calendar.current.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = newMonth
        }
    }

    private func monthYearString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy년 M월"
        return formatter.string(from: date)
    }

    private func dateKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func formatDuration(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        if m > 0 { return "\(m):\(String(format: "%02d", s))" }
        return "\(s)초"
    }
}
