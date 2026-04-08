# Phase 2: pose-detection

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/code-architecture.md` — PoseDetectionService 설계
- `/docs/adr.md` (ADR-06: Apple Vision, ADR-08: 상태별 분리)
- `/docs/flow.md` — 손바닥 판정 흐름

그리고 이전 phase의 작업물을 반드시 확인하라:

- `MoFit/Services/CameraService.swift` — onFrameCaptured 콜백 인터페이스
- `MoFit/Utilities/Constants.swift` — poseConfidenceThreshold, handConfidenceThreshold, palmFingerExtendedAngle

## 작업 내용

### PoseDetectionService.swift

`MoFit/Services/PoseDetectionService.swift`:

Vision 프레임워크로 포즈와 손을 감지하는 서비스.

핵심 인터페이스:
```swift
struct DetectedBody {
    var joints: [VNHumanBodyPoseObservation.JointName: CGPoint]  // 화면 좌표
    var confidence: Float
}

struct DetectedHand {
    var isOpenPalm: Bool
    var confidence: Float
}

@Observable
class PoseDetectionService {
    var detectedBody: DetectedBody?
    var detectedHand: DetectedHand?
    
    func detectPose(in sampleBuffer: CMSampleBuffer, viewSize: CGSize)
    func detectHand(in sampleBuffer: CMSampleBuffer)
    func detectBoth(in sampleBuffer: CMSampleBuffer, viewSize: CGSize)
}
```

구현 규칙:

**포즈 감지 (detectPose):**
- `VNDetectHumanBodyPoseRequest` 사용
- 19개 관절 포인트 추출
- confidence가 `AppConstants.poseConfidenceThreshold` 미만인 관절은 제외
- 정규화 좌표(0~1)를 화면 좌표로 변환: `x * viewSize.width`, `(1 - y) * viewSize.height` (Vision은 좌하단 원점)
- **전면 카메라 미러링**: x 좌표를 `viewSize.width - x`로 반전

**손 감지 (detectHand):**
- `VNDetectHumanHandPoseRequest` 사용
- 손바닥 판정 로직: 5개 손가락(thumb, index, middle, ring, little)의 TIP-DIP-PIP 각도를 계산
- 모든 손가락 각도가 `AppConstants.palmFingerExtendedAngle`(140°) 이상이면 openPalm = true
- 각도 계산: 세 점 A(PIP), B(DIP), C(TIP)에 대해 `atan2(C.y-B.y, C.x-B.x) - atan2(A.y-B.y, A.x-B.x)` → degree 변환 → 절대값

**동시 감지 (detectBoth):**
- detectPose와 detectHand를 모두 실행
- TrackingViewModel의 tracking 상태에서 호출됨 (손바닥으로 세트 전환 감지 + 포즈 추적 동시)

**Vision 요청은 백그라운드 큐에서 실행하라.** 결과를 @Observable 프로퍼티에 반영할 때는 MainActor에서.

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 2 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- import Vision, import CoreMedia 필요.
- VNImageRequestHandler에 `.frontFacing` 옵션이 없다. 미러링은 직접 좌표 변환으로 처리.
- thumb의 관절 구조가 다른 손가락과 다르다 (CMC-MCP-IP-TIP). thumb은 MCP-IP-TIP 각도를 사용하라.
- Vision 요청은 `VNImageRequestHandler(cmSampleBuffer:)` 초기화자를 사용하라.
- `@Observable`과 Vision의 콜백이 다른 스레드에서 올 수 있으므로, detectedBody/detectedHand 업데이트는 반드시 `@MainActor`에서 수행하라.
