import AVFoundation
import Foundation
import Vision

enum TrackingState: Equatable {
    case waiting
    case palmDetected
    case countdown(remaining: Int)
    case tracking
    case setComplete(reps: Int)
    case resting(remaining: Int)
    case frameLost
}

@Observable
@MainActor
class TrackingViewModel {
    // MARK: - Public State

    var state: TrackingState = .waiting
    var currentSetReps: Int = 0
    var completedSets: [Int] = []
    var setTimerSeconds: Int = 0
    var totalTimerSeconds: Int = 0
    var currentSetNumber: Int = 1
    var bodyJoints: [VNHumanBodyPoseObservation.JointName: CGPoint] = [:]
    var viewSize: CGSize = .zero
    var showFullBodyWarning: Bool = false
    var workoutFinished: Bool = false

    // MARK: - Targets

    let targetSets: Int
    let targetRepsPerSet: Int

    // MARK: - Services

    private let cameraService = CameraService()
    private let poseService = PoseDetectionService()
    private let squatCounter = SquatCounter()
    private let restDuration: Int

    // MARK: - Internal State

    private var palmDetectedTime: Date?
    private var frameLostTime: Date?
    private var sessionStartDate: Date?
    private var totalTimer: Timer?
    private var setTimer: Timer?
    private var countdownTimer: Timer?
    private var restTimer: Timer?
    private var setCompleteTimer: Timer?

    nonisolated var captureSession: AVCaptureSession { cameraService.captureSession }

    // MARK: - Init

    init(
        restDuration: Int = AppConstants.defaultRestDuration,
        targetSets: Int = AppConstants.defaultTargetSets,
        targetRepsPerSet: Int = AppConstants.defaultTargetReps
    ) {
        self.restDuration = restDuration
        self.targetSets = targetSets
        self.targetRepsPerSet = targetRepsPerSet
    }

    // MARK: - Session Lifecycle

    func startSession() {
        sessionStartDate = Date()
        state = .waiting
        currentSetNumber = 1
        completedSets = []
        totalTimerSeconds = 0
        setTimerSeconds = 0
        currentSetReps = 0

        cameraService.onFrameCaptured = { [weak self] buffer in
            guard let self else { return }
            Task { @MainActor in
                self.processFrame(buffer)
            }
        }

        cameraService.start()
        startTotalTimer()
    }

    func stopSession() {
        cameraService.onFrameCaptured = nil
        cameraService.stop()
        invalidateAllTimers()
    }

    func endWorkout() -> WorkoutSession? {
        if currentSetReps > 0 {
            completedSets.append(currentSetReps)
        }

        stopSession()

        guard !completedSets.isEmpty else { return nil }

        return WorkoutSession(
            date: sessionStartDate ?? Date(),
            setReps: completedSets,
            durationSeconds: totalTimerSeconds
        )
    }

    // MARK: - Frame Processing

    private func processFrame(_ buffer: CMSampleBuffer) {
        processDetectionResults()

        switch state {
        case .waiting, .palmDetected:
            poseService.detectHand(in: buffer)
        case .tracking, .frameLost:
            poseService.detectBoth(in: buffer, viewSize: viewSize)
        case .resting:
            poseService.detectHand(in: buffer)
        case .countdown, .setComplete:
            break
        }
    }

    /// 손바닥이 의도적으로 들어올려졌는지 확인.
    /// wristY는 Vision 정규화 좌표(0=하단, 1=상단). 0.45 이상이면 가슴 높이 이상으로 판단.
    private var isPalmRaised: Bool {
        guard let hand = poseService.detectedHand,
              hand.isOpenPalm,
              hand.wristY >= 0.45 else { return false }
        return true
    }

    private func processDetectionResults() {
        switch state {
        case .waiting:
            if isPalmRaised {
                palmDetectedTime = Date()
                state = .palmDetected
            }

        case .palmDetected:
            if isPalmRaised {
                if let palmTime = palmDetectedTime,
                   Date().timeIntervalSince(palmTime) >= AppConstants.palmHoldDuration {
                    startCountdown()
                }
            } else {
                palmDetectedTime = nil
                state = .waiting
            }

        case .tracking:
            if let body = poseService.detectedBody {
                bodyJoints = body.joints
                squatCounter.update(joints: body.joints)
                currentSetReps = squatCounter.count
                frameLostTime = nil

                let totalJointCount = 19
                showFullBodyWarning = body.joints.count < totalJointCount / 2

                // 목표 횟수 도달 시 자동 세트 완료
                if currentSetReps >= targetRepsPerSet {
                    completeSet()
                    return
                }
            } else {
                if frameLostTime == nil {
                    frameLostTime = Date()
                } else if let lostTime = frameLostTime,
                          Date().timeIntervalSince(lostTime) >= 2.0 {
                    state = .frameLost
                }
            }

            checkPalmForSetComplete()

        case .frameLost:
            if let body = poseService.detectedBody {
                bodyJoints = body.joints
                frameLostTime = nil
                state = .tracking
            }

        case .resting:
            if isPalmRaised {
                if palmDetectedTime == nil {
                    palmDetectedTime = Date()
                } else if let palmTime = palmDetectedTime,
                          Date().timeIntervalSince(palmTime) >= AppConstants.palmHoldDuration {
                    restTimer?.invalidate()
                    restTimer = nil
                    palmDetectedTime = nil
                    startCountdown()
                }
            } else {
                palmDetectedTime = nil
            }

        default:
            break
        }
    }

    private func checkPalmForSetComplete() {
        if isPalmRaised {
            if palmDetectedTime == nil {
                palmDetectedTime = Date()
            } else if let palmTime = palmDetectedTime,
                      Date().timeIntervalSince(palmTime) >= AppConstants.palmHoldDuration {
                completeSet()
            }
        } else {
            palmDetectedTime = nil
        }
    }

    // MARK: - State Transitions

    private func startCountdown() {
        palmDetectedTime = nil
        var remaining = AppConstants.countdownSeconds
        state = .countdown(remaining: remaining)

        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                remaining -= 1
                if remaining <= 0 {
                    self.countdownTimer?.invalidate()
                    self.countdownTimer = nil
                    self.enterTracking()
                } else {
                    self.state = .countdown(remaining: remaining)
                }
            }
        }
    }

    private func enterTracking() {
        squatCounter.reset()
        currentSetReps = 0
        setTimerSeconds = 0
        showFullBodyWarning = false
        frameLostTime = nil
        palmDetectedTime = nil
        state = .tracking
        startSetTimer()
    }

    private func completeSet() {
        let reps = currentSetReps
        state = .setComplete(reps: reps)
        completedSets.append(reps)
        palmDetectedTime = nil
        setTimer?.invalidate()
        setTimer = nil

        setCompleteTimer?.invalidate()
        setCompleteTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.setCompleteTimer = nil

                // 모든 목표 세트 완료 시 자동 종료
                if self.completedSets.count >= self.targetSets {
                    self.workoutFinished = true
                    return
                }

                self.currentSetNumber += 1
                self.startResting()
            }
        }
    }

    private func startResting() {
        var remaining = restDuration
        state = .resting(remaining: remaining)
        palmDetectedTime = nil

        restTimer?.invalidate()
        restTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                remaining -= 1
                if remaining <= 0 {
                    self.restTimer?.invalidate()
                    self.restTimer = nil
                    self.state = .waiting
                } else {
                    self.state = .resting(remaining: remaining)
                }
            }
        }
    }

    // MARK: - Timers

    private func startTotalTimer() {
        totalTimer?.invalidate()
        totalTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.totalTimerSeconds += 1
            }
        }
    }

    private func startSetTimer() {
        setTimer?.invalidate()
        setTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.setTimerSeconds += 1
            }
        }
    }

    private func invalidateAllTimers() {
        totalTimer?.invalidate(); totalTimer = nil
        setTimer?.invalidate(); setTimer = nil
        countdownTimer?.invalidate(); countdownTimer = nil
        restTimer?.invalidate(); restTimer = nil
        setCompleteTimer?.invalidate(); setCompleteTimer = nil
    }
}
