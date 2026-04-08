import AVFoundation
import CoreMedia
import QuartzCore

@Observable
class CameraService: NSObject, @unchecked Sendable {
    var isRunning = false
    var previewLayer: AVCaptureVideoPreviewLayer?
    var onFrameCaptured: ((CMSampleBuffer) -> Void)?

    let captureSession = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.mofit.cameraSession")
    private var lastFrameTime: CFTimeInterval = 0
    private let frameInterval: CFTimeInterval = 1.0 / Double(AppConstants.frameProcessingRate)

    func start() {
        sessionQueue.async { [weak self] in
            guard let self, !self.captureSession.isRunning else { return }
            self.configureSession()
            self.captureSession.startRunning()
            DispatchQueue.main.async {
                self.isRunning = true
            }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.captureSession.isRunning else { return }
            self.captureSession.stopRunning()
            DispatchQueue.main.async {
                self.isRunning = false
            }
        }
    }

    private func configureSession() {
        captureSession.beginConfiguration()
        captureSession.sessionPreset = .high

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: camera),
              captureSession.canAddInput(input) else {
            captureSession.commitConfiguration()
            return
        }
        captureSession.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: sessionQueue)
        guard captureSession.canAddOutput(output) else {
            captureSession.commitConfiguration()
            return
        }
        captureSession.addOutput(output)

        if let connection = output.connection(with: .video) {
            connection.videoRotationAngle = 90  // portrait
        }

        captureSession.commitConfiguration()

        DispatchQueue.main.async {
            let layer = AVCaptureVideoPreviewLayer(session: self.captureSession)
            layer.videoGravity = .resizeAspectFill
            layer.connection?.videoRotationAngle = 90
            self.previewLayer = layer
        }
    }
}

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()
        guard now - lastFrameTime >= frameInterval else { return }
        lastFrameTime = now
        onFrameCaptured?(sampleBuffer)
    }
}
