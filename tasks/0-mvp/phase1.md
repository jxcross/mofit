# Phase 1: camera-service

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/code-architecture.md`
- `/docs/adr.md` (ADR-07: 10fps, ADR-08: 상태별 Vision 분리, ADR-13: Camera/Pose 분리)

그리고 이전 phase의 작업물을 반드시 확인하라:

- `MoFit/Utilities/Constants.swift` — frameProcessingRate 등 상수 확인
- `MoFit/App/MoFitApp.swift` — 앱 구조 확인
- `project.yml` — 프로젝트 설정 확인

이전 phase에서 만들어진 코드를 꼼꼼히 읽고, 설계 의도를 이해한 뒤 작업하라.

## 작업 내용

### 1. CameraService.swift

`MoFit/Services/CameraService.swift`:

AVCaptureSession을 관리하는 서비스. @Observable 클래스.

핵심 인터페이스:
```swift
@Observable
class CameraService: NSObject {
    var isRunning: Bool
    var previewLayer: AVCaptureVideoPreviewLayer?
    var onFrameCaptured: ((CMSampleBuffer) -> Void)?
    
    func start()
    func stop()
}
```

구현 규칙:
- 전면 카메라(.front) 사용
- AVCaptureVideoDataOutput으로 프레임 수신
- **10fps 제한**: 마지막 프레임 처리 시각을 기록하고, 100ms(1/10초) 미만이면 스킵. `CACurrentMediaTime()` 사용.
- AVCaptureVideoDataOutputSampleBufferDelegate 구현
- captureOutput에서 onFrameCaptured 콜백 호출
- sessionPreset: .high
- videoOrientation: .portrait

### 2. CameraPreview.swift

`MoFit/Views/Tracking/CameraPreview.swift`:

UIViewRepresentable로 AVCaptureVideoPreviewLayer를 SwiftUI에 표시.

```swift
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    // ...
}
```

- videoGravity: .resizeAspectFill
- 전체 화면을 채우도록 설정

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 1 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- CameraService는 PoseDetectionService와 분리되어야 한다 (ADR-13). Vision 관련 코드를 여기에 넣지 마라.
- AVCaptureSession 설정은 sessionQueue(DispatchQueue)에서 수행하라. 메인 스레드에서 하면 UI가 블록된다.
- 시뮬레이터에서는 카메라가 없으므로 런타임 에러가 발생할 수 있지만, 빌드만 성공하면 된다.
- import AVFoundation, import CoreMedia 필요.
