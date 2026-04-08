import Foundation
import SwiftData

struct WorkoutRecommendation {
    var sets: Int
    var reps: Int
}

@Observable
@MainActor
class CoachingViewModel {
    var todayCoachings: [CoachingRecord] = []
    var remainingCount: Int = 2
    var maxPerDay: Int = 2
    var isLoading: Bool = false
    var errorMessage: String?
    var hasTodayWorkout: Bool = false
    var lastRecommendation: WorkoutRecommendation?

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
            let saved = UserDefaults.standard.integer(forKey: "max_coaching_per_day")
            maxPerDay = saved > 0 ? saved : AppConstants.maxCoachingPerDay
            remainingCount = maxPerDay - todayCoachings.count
            hasTodayWorkout = !(try context.fetch(sessionDescriptor)).isEmpty
        } catch {
            todayCoachings = []
            let saved = UserDefaults.standard.integer(forKey: "max_coaching_per_day")
            maxPerDay = saved > 0 ? saved : AppConstants.maxCoachingPerDay
            remainingCount = maxPerDay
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

            // "운동 전 코칭"에서 추천값 파싱: [추천: N세트 M개]
            if type == .before {
                lastRecommendation = Self.parseRecommendation(from: message)
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    /// "[추천: 3세트 15개]" 형식에서 세트/횟수 파싱
    static func parseRecommendation(from message: String) -> WorkoutRecommendation? {
        let pattern = #"\[추천:\s*(\d+)\s*세트\s*(\d+)\s*개\]"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: message, range: NSRange(message.startIndex..., in: message)),
              let setsRange = Range(match.range(at: 1), in: message),
              let repsRange = Range(match.range(at: 2), in: message),
              let sets = Int(message[setsRange]),
              let reps = Int(message[repsRange]) else { return nil }
        return WorkoutRecommendation(sets: sets, reps: reps)
    }
}
