# Phase 5: tracking

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/flow.md` — 트래킹 상태머신 전이도, 상태별 화면, 엣지 케이스 전부
- `/docs/code-architecture.md` — TrackingViewModel 설계, 데이터 흐름
- `/docs/adr.md` — ADR-07(10fps), ADR-08(상태별 Vision 분리), ADR-09(스쿼트 각도)
- `/docs/prd.md` — 완료 기준

그리고 이전 phase의 작업물을 **반드시 전부** 확인하라:

- `MoFit/Services/CameraService.swift` — start/stop, onFrameCaptured
- `MoFit/Services/PoseDetectionService.swift` — DetectedBody, DetectedHand, detectPose/detectHand/detectBoth
- `MoFit/Services/SquatCounter.swift` — update(joints:), count, reset()
- `MoFit/Models/WorkoutSession.swift` — @Model 구조
- `MoFit/Models/UserProfile.swift` — restDurationSeconds
- `MoFit/Utilities/Constants.swift` — 모든 상수 확인
- `MoFit/Views/Tracking/CameraPreview.swift` — 카메라 프리뷰 사용법

이 phase는 앱의 핵심이다. 이전 코드를 완벽히 이해한 뒤 작업하라.

## 작업 내용

### 1. TrackingViewModel.swift

`MoFit/ViewModels/TrackingViewModel.swift`:

트래킹 화면의 전체 상태를 관리하는 핵심 ViewModel.

```swift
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
class TrackingViewModel {
    // 상태
    var state: TrackingState = .waiting
    var currentSetReps: Int = 0
    var completedSets: [Int] = []
    var setTimerSeconds: Int = 0
    var totalTimerSeconds: Int = 0
    var currentSetNumber: Int = 1
    
    // 서비스
    private let cameraService: CameraService
    private let poseService: PoseDetectionService
    private let squatCounter: SquatCounter
    
    // 관절 오버레이용
    var bodyJoints: [VNHumanBodyPoseObservation.JointName: CGPoint]
    var viewSize: CGSize
    
    func startSession()
    func stopSession()
    func endWorkout() -> WorkoutSession?  // nil이면 0개 완료
}
```

구현 규칙:

**상태 전이 로직:**
1. `waiting`: 카메라 실행, 손 감지만 수행. 손바닥 감지되면 palmDetectedTime 기록.
2. `palmDetected`: 손바닥이 1초(`AppConstants.palmHoldDuration`) 이상 유지되면 → countdown(5). 손바닥 사라지면 → waiting.
3. `countdown(remaining)`: 1초 간격 타이머. remaining이 0이 되면 → tracking. **취소 불가** (손바닥 상태 무시).
4. `tracking`: 포즈+손 동시 감지(detectBoth). squatCounter.update() 호출. currentSetReps = squatCounter.count. 손바닥 1초 감지 시 → setComplete(currentSetReps).
5. `setComplete(reps)`: completedSets에 reps 추가. 2초 표시 후 → resting(restDuration).
6. `resting(remaining)`: 1초 간격 카운트다운. remaining 0이면 → waiting (다음 세트 준비). 휴식 중 손바닥 1초 감지 시 → 즉시 countdown으로 (휴식 스킵).

**frameLost 처리:**
- tracking 상태에서 포즈 감지 실패(detectedBody == nil)가 2초 이상 지속 → frameLost
- frameLost에서 포즈 재감지 → tracking 복귀
- frameLost 중에도 타이머는 계속 진행

**전신 안내:**
- tracking 진입 시, 감지된 관절 수가 전체의 50% 미만이면 "전신이 보이도록 거리를 조절해주세요" 표시용 플래그 설정

**타이머:**
- setTimerSeconds: 세트별 타이머 (tracking 상태에서만 증가)
- totalTimerSeconds: 전체 운동 시간 (세션 시작부터 종료까지)
- Timer.scheduledTimer 또는 Task.sleep으로 1초 간격 업데이트

**endWorkout() → WorkoutSession?:**
- 진행 중인 세트가 있고 currentSetReps > 0이면 completedSets에 추가
- completedSets가 비어있으면 nil 반환 (저장 안 함)
- WorkoutSession(date: sessionStartDate, setReps: completedSets, durationSeconds: totalTimerSeconds) 반환

**카메라 프레임 처리:**
- startSession()에서 cameraService.onFrameCaptured에 클로저 설정
- 상태에 따라 detectHand만 또는 detectBoth 호출

**휴식 시간:**
- UserProfile의 restDurationSeconds 사용. 외부에서 주입받거나, startSession 시 파라미터로 전달.

### 2. TrackingView.swift

`MoFit/Views/Tracking/TrackingView.swift`:

트래킹 화면 전체. 카메라 프리뷰 위에 상태별 오버레이.

```swift
struct TrackingView: View {
    @Environment(\.modelContext) private var modelContext
    var restDuration: Int  // UserProfile에서 가져온 휴식 시간
    var onComplete: (WorkoutSession?) -> Void
    // ...
}
```

**레이아웃:**
- 전체 화면 CameraPreview (배경)
- 우상단: ✕ 종료 버튼 (흰색, 반투명 원형 배경)
- 상태별 오버레이 (ZStack)

**상태별 오버레이:**

- `waiting`:
  - 중앙: 손바닥 SF Symbol(`hand.raised.fill`) 애니메이션 (상하 반복) + "손바닥을 보여주세요" 텍스트
  - 하단: "세트 {N} 준비" 텍스트

- `palmDetected`:
  - waiting과 동일하되 손바닥 아이콘이 라임 그린으로 변경

- `countdown(remaining)`:
  - 중앙: 큰 숫자 (font .system(size: 120, weight: .bold))
  - 스케일 애니메이션 (숫자 바뀔 때마다)

- `tracking`:
  - **관절 오버레이**: bodyJoints의 각 포인트에 라임 그린 원(직경 10pt) 그리기. Canvas 또는 ZStack으로 구현.
  - **관절 연결선**: 주요 관절 쌍을 라임 그린 선으로 연결 (head-neck, neck-shoulders, shoulder-elbow-wrist, hip-knee-ankle 등)
  - **HUD** (상단 SafeArea 안):
    - 좌: "세트 {N}" (font .caption, 흰색)
    - 중: 현재 개수 (font .system(size: 64, weight: .bold), 라임 그린)
    - 우: 전체 시간 "MM:SS" (font .caption, 흰색)
    - 중 하단: 세트 타이머 "MM:SS" (font .title3, 흰색 70% opacity)

- `setComplete(reps)`:
  - 중앙: "세트 {N} 완료!" + "{reps}개" (라임 그린, 큰 텍스트)

- `resting(remaining)`:
  - 중앙: 큰 숫자 (남은 초)
  - 하단: "손바닥을 보여주면 바로 시작" (작은 텍스트)

- `frameLost`:
  - tracking의 HUD 유지
  - 중앙: "화면에 보이게 서주세요" (반투명 배경 위 텍스트)

**종료 버튼:**
- 탭 시 confirmationDialog 표시: "운동을 종료할까요?" / [종료] / [계속하기]
- [종료] 시 endWorkout() 호출 → onComplete에 결과 전달

### 3. ResultSummarySheet.swift

`MoFit/Views/Components/ResultSummarySheet.swift`:

운동 완료 후 결과 요약 시트.

```swift
struct ResultSummarySheet: View {
    let session: WorkoutSession
    let previousSession: WorkoutSession?  // 격려 문구 비교용
    var onDismiss: () -> Void
}
```

**레이아웃:**
- 타이틀: "운동 완료!"
- 격려 문구 (규칙 기반):
  - previousSession == nil → "첫 운동 완료! 대단해요!"
  - totalReps > previous.totalReps → "지난번보다 {차이}개 더 했어요!"
  - totalReps < previous.totalReps → "꾸준히 하는 게 중요해요! 다음에 더 힘내봐요"
  - 동일 → "안정적으로 유지하고 있어요!"
- 요약: "총 {N}세트 · {N}개"
- 운동 시간: "MM분 SS초"
- 세트별 리스트: "세트 1: {N}개" ...
- [확인] 버튼 (라임 그린) → onDismiss()

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 5 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- TrackingViewModel은 이 앱에서 가장 복잡한 컴포넌트다. 상태 전이가 정확해야 한다. flow.md의 상태 전이도를 반드시 따르라.
- 카메라 프레임 콜백은 백그라운드 스레드에서 온다. UI 업데이트는 MainActor에서 수행하라.
- Timer는 RunLoop.main에 스케줄하거나, Task { @MainActor in } 패턴 사용.
- 관절 오버레이에서 GeometryReader를 사용하여 viewSize를 TrackingViewModel에 전달하라.
- TrackingView는 fullScreenCover로 표시될 예정이므로 NavigationStack이 필요 없다.
- CameraPreview의 session은 cameraService.session을 전달하라 (CameraService에 session 프로퍼티 노출 필요 시 추가하라).
- 관절 연결선 쌍 목록: [(nose, neck), (neck, leftShoulder), (neck, rightShoulder), (leftShoulder, leftElbow), (leftElbow, leftWrist), (rightShoulder, rightElbow), (rightElbow, rightWrist), (neck, root), (root, leftHip), (root, rightHip), (leftHip, leftKnee), (leftKnee, leftAnkle), (rightHip, rightKnee), (rightKnee, rightAnkle)]
