import Foundation
import SwiftData

@Observable
@MainActor
class HomeViewModel {
    var todaySessions: [WorkoutSession] = []
    var todayTotalReps: Int = 0
    var todayTotalSets: Int = 0
    var todayTotalDuration: Int = 0

    func loadTodaySessions(context: ModelContext) {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!

        let descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { session in
                session.date >= startOfDay && session.date < endOfDay
            },
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )

        do {
            todaySessions = try context.fetch(descriptor)
            todayTotalReps = todaySessions.reduce(0) { $0 + $1.totalReps }
            todayTotalSets = todaySessions.reduce(0) { $0 + $1.totalSets }
            todayTotalDuration = todaySessions.reduce(0) { $0 + $1.durationSeconds }
        } catch {
            todaySessions = []
            todayTotalReps = 0
            todayTotalSets = 0
            todayTotalDuration = 0
        }
    }
}
