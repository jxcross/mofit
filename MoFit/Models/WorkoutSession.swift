import Foundation
import SwiftData

@Model
final class WorkoutSession {
    var date: Date
    var setReps: [Int]
    var totalReps: Int
    var totalSets: Int
    var durationSeconds: Int

    init(date: Date = Date(), setReps: [Int] = [], durationSeconds: Int = 0) {
        self.date = date
        self.setReps = setReps
        self.totalReps = setReps.reduce(0, +)
        self.totalSets = setReps.count
        self.durationSeconds = durationSeconds
    }

    func addSet(reps: Int) {
        setReps.append(reps)
        totalReps = setReps.reduce(0, +)
        totalSets = setReps.count
    }
}
