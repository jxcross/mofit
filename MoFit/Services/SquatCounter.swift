import Vision

enum SquatPhase {
    case standing
    case squatting
}

@Observable
class SquatCounter {
    var count: Int = 0
    var phase: SquatPhase = .standing

    func update(joints: [VNHumanBodyPoseObservation.JointName: CGPoint]) {
        let leftAngle = kneeAngle(
            hip: joints[.leftHip],
            knee: joints[.leftKnee],
            ankle: joints[.leftAnkle]
        )
        let rightAngle = kneeAngle(
            hip: joints[.rightHip],
            knee: joints[.rightKnee],
            ankle: joints[.rightAnkle]
        )

        let angle: Double
        if let left = leftAngle, let right = rightAngle {
            angle = (left + right) / 2.0
        } else if let left = leftAngle {
            angle = left
        } else if let right = rightAngle {
            angle = right
        } else {
            return
        }

        switch phase {
        case .standing:
            if angle < AppConstants.squatDownAngle {
                phase = .squatting
            }
        case .squatting:
            if angle > AppConstants.squatUpAngle {
                phase = .standing
                count += 1
            }
        }
    }

    func reset() {
        count = 0
        phase = .standing
    }

    // MARK: - Private

    private func kneeAngle(hip: CGPoint?, knee: CGPoint?, ankle: CGPoint?) -> Double? {
        guard let hip, let knee, let ankle else { return nil }

        let vecA = CGVector(dx: hip.x - knee.x, dy: hip.y - knee.y)
        let vecB = CGVector(dx: ankle.x - knee.x, dy: ankle.y - knee.y)

        let dot = vecA.dx * vecB.dx + vecA.dy * vecB.dy
        let magA = sqrt(vecA.dx * vecA.dx + vecA.dy * vecA.dy)
        let magB = sqrt(vecB.dx * vecB.dx + vecB.dy * vecB.dy)

        guard magA > 0, magB > 0 else { return nil }

        let cosAngle = max(-1, min(1, dot / (magA * magB)))
        return acos(cosAngle) * 180.0 / Double.pi
    }
}
