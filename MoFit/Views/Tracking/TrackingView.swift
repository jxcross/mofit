import SwiftUI
import Vision

struct TrackingView: View {
    @Environment(\.modelContext) private var modelContext
    var restDuration: Int
    var targetSets: Int
    var targetRepsPerSet: Int
    var onComplete: (WorkoutSession?) -> Void

    @State private var viewModel: TrackingViewModel
    @State private var showEndConfirmation = false

    init(
        restDuration: Int,
        targetSets: Int = AppConstants.defaultTargetSets,
        targetRepsPerSet: Int = AppConstants.defaultTargetReps,
        onComplete: @escaping (WorkoutSession?) -> Void
    ) {
        self.restDuration = restDuration
        self.targetSets = targetSets
        self.targetRepsPerSet = targetRepsPerSet
        self.onComplete = onComplete
        self._viewModel = State(initialValue: TrackingViewModel(
            restDuration: restDuration,
            targetSets: targetSets,
            targetRepsPerSet: targetRepsPerSet
        ))
    }

    var body: some View {
        ZStack {
            // Camera background
            CameraPreview(session: viewModel.captureSession)
                .ignoresSafeArea()

            // View size tracking
            GeometryReader { geo in
                Color.clear
                    .onAppear { viewModel.viewSize = geo.size }
                    .onChange(of: geo.size) { _, newSize in
                        viewModel.viewSize = newSize
                    }
            }

            // Joint overlay (tracking & frameLost)
            if viewModel.state == .tracking || viewModel.state == .frameLost {
                jointOverlay
            }

            // State overlays
            stateOverlay

            // Close button
            closeButton

            // Full body warning
            if viewModel.showFullBodyWarning && viewModel.state == .tracking {
                fullBodyWarning
            }
        }
        .statusBarHidden()
        .onAppear { viewModel.startSession() }
        .onDisappear { viewModel.stopSession() }
        .onChange(of: viewModel.workoutFinished) { _, finished in
            if finished {
                let session = viewModel.endWorkout()
                onComplete(session)
            }
        }
        .confirmationDialog("운동을 종료할까요?", isPresented: $showEndConfirmation, titleVisibility: .visible) {
            Button("종료", role: .destructive) {
                let session = viewModel.endWorkout()
                onComplete(session)
            }
            Button("계속하기", role: .cancel) {}
        }
    }

    // MARK: - Close Button

    private var closeButton: some View {
        VStack {
            HStack {
                Spacer()
                Button { showEndConfirmation = true } label: {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.black.opacity(0.4))
                        .clipShape(Circle())
                }
                .padding(.trailing, 16)
                .padding(.top, 8)
            }
            Spacer()
        }
    }

    // MARK: - State Overlay

    @ViewBuilder
    private var stateOverlay: some View {
        switch viewModel.state {
        case .waiting:
            waitingOverlay(palmDetected: false)
        case .palmDetected:
            waitingOverlay(palmDetected: true)
        case .countdown(let remaining):
            countdownOverlay(remaining: remaining)
        case .tracking:
            trackingHUD
        case .setComplete(let reps):
            setCompleteOverlay(reps: reps)
        case .resting(let remaining):
            restingOverlay(remaining: remaining)
        case .frameLost:
            ZStack {
                trackingHUD
                frameLostOverlay
            }
        }
    }

    // MARK: - Waiting

    private func waitingOverlay(palmDetected: Bool) -> some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 16) {
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(palmDetected ? AppColors.accent : .white)
                    .offset(y: palmDetected ? 0 : -8)
                    .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: palmDetected)

                Text("손바닥을 보여주세요")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
            }

            Spacer()

            Text("세트 \(viewModel.currentSetNumber) 준비")
                .font(.callout)
                .foregroundStyle(AppColors.textSecondary)
                .padding(.bottom, 48)
        }
    }

    // MARK: - Countdown

    private func countdownOverlay(remaining: Int) -> some View {
        Text("\(remaining)")
            .font(.system(size: 120, weight: .bold))
            .foregroundStyle(.white)
            .scaleEffect(1.0)
            .animation(.spring(duration: 0.3), value: remaining)
            .id(remaining)
            .transition(.scale.combined(with: .opacity))
    }

    // MARK: - Tracking HUD

    private var trackingHUD: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                Text("세트 \(viewModel.currentSetNumber)/\(viewModel.targetSets)")
                    .font(.caption)
                    .foregroundStyle(.white)

                Spacer()

                VStack(spacing: 4) {
                    Text("\(viewModel.currentSetReps)/\(viewModel.targetRepsPerSet)")
                        .font(.system(size: 54, weight: .bold))
                        .foregroundStyle(AppColors.accent)

                    Text(formatTime(viewModel.setTimerSeconds))
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.7))
                }

                Spacer()

                Text(formatTime(viewModel.totalTimerSeconds))
                    .font(.caption)
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)

            Spacer()
        }
    }

    // MARK: - Set Complete

    private func setCompleteOverlay(reps: Int) -> some View {
        VStack(spacing: 12) {
            Text("세트 \(viewModel.currentSetNumber) 완료!")
                .font(.title.weight(.bold))
                .foregroundStyle(AppColors.accent)

            Text("\(reps)개")
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(AppColors.accent)
        }
    }

    // MARK: - Resting

    private func restingOverlay(remaining: Int) -> some View {
        VStack(spacing: 24) {
            Spacer()

            Text("\(remaining)")
                .font(.system(size: 80, weight: .bold))
                .foregroundStyle(.white)

            Text("손바닥을 보여주면 바로 시작")
                .font(.callout)
                .foregroundStyle(AppColors.textSecondary)

            Spacer()
        }
    }

    // MARK: - Frame Lost

    private var frameLostOverlay: some View {
        VStack {
            Spacer()
            Text("화면에 보이게 서주세요")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Spacer()
        }
    }

    // MARK: - Full Body Warning

    private var fullBodyWarning: some View {
        VStack {
            Spacer()
            Text("전신이 보이도록 거리를 조절해주세요")
                .font(.callout.weight(.medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.orange.opacity(0.8))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.bottom, 80)
        }
    }

    // MARK: - Joint Overlay

    private var jointOverlay: some View {
        Canvas { context, size in
            let joints = viewModel.bodyJoints

            // Draw connection lines
            let connections: [(VNHumanBodyPoseObservation.JointName, VNHumanBodyPoseObservation.JointName)] = [
                (.nose, .neck),
                (.neck, .leftShoulder), (.neck, .rightShoulder),
                (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
                (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
                (.neck, .root),
                (.root, .leftHip), (.root, .rightHip),
                (.leftHip, .leftKnee), (.leftKnee, .leftAnkle),
                (.rightHip, .rightKnee), (.rightKnee, .rightAnkle)
            ]

            for (from, to) in connections {
                guard let p1 = joints[from], let p2 = joints[to] else { continue }
                var path = Path()
                path.move(to: p1)
                path.addLine(to: p2)
                context.stroke(path, with: .color(AppColors.accent), lineWidth: 2)
            }

            // Draw joint points
            for (_, point) in joints {
                let rect = CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10)
                context.fill(Path(ellipseIn: rect), with: .color(AppColors.accent))
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Helpers

    private func formatTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%02d:%02d", m, s)
    }
}
