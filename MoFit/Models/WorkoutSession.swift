import Foundation
import SwiftData

@Model
final class WorkoutSession {
    var date: Date
    var setReps: [Int]
    var durationSeconds: Int

    init(
        date: Date = .now,
        setReps: [Int] = [],
        durationSeconds: Int = 0
    ) {
        self.date = date
        self.setReps = setReps
        self.durationSeconds = durationSeconds
    }

    var totalReps: Int {
        setReps.reduce(0, +)
    }

    var totalSets: Int {
        setReps.count
    }
}
