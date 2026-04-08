import Foundation
import SwiftData

struct DayRecord: Identifiable {
    var id: Date { date }
    let date: Date
    let sessions: [WorkoutSession]
    let coachingRecords: [CoachingRecord]
    var totalReps: Int
    var totalSets: Int
    var totalDuration: Int
}

@Observable
@MainActor
class RecordsViewModel {
    var dayRecords: [DayRecord] = []

    func load(context: ModelContext) {
        let sessionDescriptor = FetchDescriptor<WorkoutSession>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        let coachingDescriptor = FetchDescriptor<CoachingRecord>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )

        do {
            let sessions = try context.fetch(sessionDescriptor)
            let coachings = try context.fetch(coachingDescriptor)

            let calendar = Calendar.current

            // Group sessions by day
            let sessionsByDay = Dictionary(grouping: sessions) { session in
                calendar.startOfDay(for: session.date)
            }

            // Group coachings by day
            let coachingsByDay = Dictionary(grouping: coachings) { record in
                calendar.startOfDay(for: record.date)
            }

            // Merge all dates
            let allDates = Set(sessionsByDay.keys).union(Set(coachingsByDay.keys))

            dayRecords = allDates.map { date in
                let daySessions = sessionsByDay[date] ?? []
                let dayCoachings = coachingsByDay[date] ?? []
                return DayRecord(
                    date: date,
                    sessions: daySessions.sorted { $0.date < $1.date },
                    coachingRecords: dayCoachings.sorted { $0.date < $1.date },
                    totalReps: daySessions.reduce(0) { $0 + $1.totalReps },
                    totalSets: daySessions.reduce(0) { $0 + $1.totalSets },
                    totalDuration: daySessions.reduce(0) { $0 + $1.durationSeconds }
                )
            }.sorted { $0.date > $1.date }
        } catch {
            dayRecords = []
        }
    }
}
