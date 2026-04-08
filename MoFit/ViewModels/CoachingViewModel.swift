import Foundation
import SwiftData

@Observable
@MainActor
class CoachingViewModel {
    var todayCoachings: [CoachingRecord] = []
    var remainingCount: Int = AppConstants.maxCoachingPerDay
    var isLoading: Bool = false
    var errorMessage: String?
    var hasTodayWorkout: Bool = false

    func loadToday(context: ModelContext) {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!

        let coachingDescriptor = FetchDescriptor<CoachingRecord>(
            predicate: #Predicate { record in
                record.date >= startOfDay && record.date < endOfDay
            },
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )

        let sessionDescriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { session in
                session.date >= startOfDay && session.date < endOfDay
            }
        )

        do {
            todayCoachings = try context.fetch(coachingDescriptor)
            remainingCount = AppConstants.maxCoachingPerDay - todayCoachings.count
            hasTodayWorkout = !(try context.fetch(sessionDescriptor)).isEmpty
        } catch {
            todayCoachings = []
            remainingCount = AppConstants.maxCoachingPerDay
            hasTodayWorkout = false
        }
    }

    func requestCoaching(type: CoachingRecord.CoachingType, context: ModelContext) async {
        guard remainingCount > 0 else { return }
        guard !(type == .after && !hasTodayWorkout) else { return }

        isLoading = true
        errorMessage = nil

        do {
            let profileDescriptor = FetchDescriptor<UserProfile>()
            guard let profile = try context.fetch(profileDescriptor).first else { return }

            let contextDaysAgo = Calendar.current.date(
                byAdding: .day,
                value: -AppConstants.coachingContextDays,
                to: Date()
            )!
            let sessionDescriptor = FetchDescriptor<WorkoutSession>(
                predicate: #Predicate { session in
                    session.date >= contextDaysAgo
                },
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
            let recentSessions = try context.fetch(sessionDescriptor)

            let message = try await OpenAIService().requestCoaching(
                type: type,
                profile: profile,
                recentSessions: recentSessions
            )

            let record = CoachingRecord(type: type.rawValue, message: message)
            context.insert(record)
            loadToday(context: context)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
