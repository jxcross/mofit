import Vision
import CoreMedia
import ImageIO

struct DetectedBody {
    var joints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    var confidence: Float
}

struct DetectedHand {
    var isOpenPalm: Bool
    var confidence: Float
    var wristY: CGFloat  // 0 = bottom, 1 = top (normalized Vision coords)
}

@Observable
class PoseDetectionService {
    var detectedBody: DetectedBody?
    var detectedHand: DetectedHand?

    private let visionQueue = DispatchQueue(label: "com.mofit.visionProcessing", qos: .userInteractive)

    // Front camera in portrait: native image is landscape-right, so orientation is .right
    // This tells Vision how to interpret the pixel buffer orientation
    private let imageOrientation: CGImagePropertyOrientation = .right

    func detectPose(in sampleBuffer: CMSampleBuffer, viewSize: CGSize) {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: imageOrientation)

        visionQueue.async { [weak self] in
            try? handler.perform([request])

            guard let observation = request.results?.first else {
                DispatchQueue.main.async { self?.detectedBody = nil }
                return
            }

            let joints = self?.extractJoints(from: observation, viewSize: viewSize) ?? [:]
            let body = DetectedBody(joints: joints, confidence: observation.confidence)
            DispatchQueue.main.async { self?.detectedBody = body }
        }
    }

    func detectHand(in sampleBuffer: CMSampleBuffer) {
        let request = VNDetectHumanHandPoseRequest()
        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: imageOrientation)

        visionQueue.async { [weak self] in
            try? handler.perform([request])

            guard let observation = request.results?.first else {
                DispatchQueue.main.async { self?.detectedHand = nil }
                return
            }

            let isOpen = Self.isOpenPalm(observation: observation)
            let wristY = (try? observation.recognizedPoint(.wrist))?.location.y ?? 0
            let hand = DetectedHand(isOpenPalm: isOpen, confidence: observation.confidence, wristY: wristY)
            DispatchQueue.main.async { self?.detectedHand = hand }
        }
    }

    func detectBoth(in sampleBuffer: CMSampleBuffer, viewSize: CGSize) {
        let poseRequest = VNDetectHumanBodyPoseRequest()
        let handRequest = VNDetectHumanHandPoseRequest()
        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: imageOrientation)

        visionQueue.async { [weak self] in
            try? handler.perform([poseRequest, handRequest])

            let body: DetectedBody? = {
                guard let observation = poseRequest.results?.first else { return nil }
                let joints = self?.extractJoints(from: observation, viewSize: viewSize) ?? [:]
                return DetectedBody(joints: joints, confidence: observation.confidence)
            }()

            let hand: DetectedHand? = {
                guard let observation = handRequest.results?.first else { return nil }
                let wristY = (try? observation.recognizedPoint(.wrist))?.location.y ?? 0
                return DetectedHand(isOpenPalm: Self.isOpenPalm(observation: observation), confidence: observation.confidence, wristY: wristY)
            }()

            DispatchQueue.main.async {
                self?.detectedBody = body
                self?.detectedHand = hand
            }
        }
    }

    // MARK: - Joint Extraction

    private func extractJoints(from observation: VNHumanBodyPoseObservation, viewSize: CGSize) -> [VNHumanBodyPoseObservation.JointName: CGPoint] {
        let allJointNames: [VNHumanBodyPoseObservation.JointName] = [
            .nose, .leftEye, .rightEye, .leftEar, .rightEar,
            .leftShoulder, .rightShoulder, .leftElbow, .rightElbow,
            .leftWrist, .rightWrist, .leftHip, .rightHip,
            .leftKnee, .rightKnee, .leftAnkle, .rightAnkle,
            .neck, .root
        ]

        var joints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
        for jointName in allJointNames {
            guard let point = try? observation.recognizedPoint(jointName),
                  point.confidence >= AppConstants.poseConfidenceThreshold else { continue }

            // Vision returns normalized coords (0-1) with origin at bottom-left
            // With orientation .right, Vision already accounts for portrait rotation
            // Mirror X for front camera (preview is mirrored with isVideoMirrored)
            let screenX = (1 - point.location.x) * viewSize.width
            let screenY = (1 - point.location.y) * viewSize.height
            joints[jointName] = CGPoint(x: screenX, y: screenY)
        }

        return joints
    }

    // MARK: - Palm Detection

    private static func isOpenPalm(observation: VNHumanHandPoseObservation) -> Bool {
        guard observation.confidence >= AppConstants.handConfidenceThreshold else { return false }

        let thumbJoints: (VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName) = (.thumbMP, .thumbIP, .thumbTip)

        let fingerJoints: [(VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName)] = [
            (.indexPIP, .indexDIP, .indexTip),
            (.middlePIP, .middleDIP, .middleTip),
            (.ringPIP, .ringDIP, .ringTip),
            (.littlePIP, .littleDIP, .littleTip)
        ]

        guard let angle = jointAngle(observation: observation, a: thumbJoints.0, b: thumbJoints.1, c: thumbJoints.2),
              angle >= AppConstants.palmFingerExtendedAngle else { return false }

        for (pip, dip, tip) in fingerJoints {
            guard let angle = jointAngle(observation: observation, a: pip, b: dip, c: tip),
                  angle >= AppConstants.palmFingerExtendedAngle else { return false }
        }

        return true
    }

    private static func jointAngle(
        observation: VNHumanHandPoseObservation,
        a: VNHumanHandPoseObservation.JointName,
        b: VNHumanHandPoseObservation.JointName,
        c: VNHumanHandPoseObservation.JointName
    ) -> Double? {
        guard let pointA = try? observation.recognizedPoint(a),
              let pointB = try? observation.recognizedPoint(b),
              let pointC = try? observation.recognizedPoint(c),
              pointA.confidence >= AppConstants.handConfidenceThreshold,
              pointB.confidence >= AppConstants.handConfidenceThreshold,
              pointC.confidence >= AppConstants.handConfidenceThreshold else { return nil }

        let radians = atan2(pointC.location.y - pointB.location.y, pointC.location.x - pointB.location.x)
            - atan2(pointA.location.y - pointB.location.y, pointA.location.x - pointB.location.x)
        let degrees = abs(radians * 180.0 / .pi)
        return degrees > 180 ? 360 - degrees : degrees
    }
}
