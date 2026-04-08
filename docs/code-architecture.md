# MoFit 코드 아키텍처

## 패턴
MVVM. SwiftUI + SwiftData에 최적. 레이어 분리는 하되 과도한 추상화는 없음.

## 구조
```
MoFit/
├── App/
│   └── MoFitApp.swift              # SwiftData 컨테이너, 온보딩 분기
├── Models/
│   ├── UserProfile.swift           # @Model + Gender/BodyType enum
│   ├── WorkoutSession.swift        # @Model + computed props
│   └── CoachingRecord.swift        # @Model + CoachingType enum
├── ViewModels/
│   ├── OnboardingViewModel.swift   # 4단계 상태, 입력 검증
│   ├── HomeViewModel.swift         # 오늘 기록 조회, 세션별 그룹핑
│   ├── TrackingViewModel.swift     # 상태머신, 카메라/포즈 서비스 조율
│   ├── RecordsViewModel.swift      # 날짜별 기록 조회
│   └── CoachingViewModel.swift     # API 호출, 횟수 관리
├── Views/
│   ├── MainTabView.swift           # 3탭 (홈/기록/AI코칭)
│   ├── Onboarding/
│   │   └── OnboardingView.swift    # 4단계 TabView
│   ├── Home/
│   │   └── HomeView.swift
│   ├── Tracking/
│   │   ├── TrackingView.swift      # 상태별 오버레이 분기
│   │   └── CameraPreview.swift     # UIViewRepresentable
│   ├── Records/
│   │   ├── RecordsView.swift
│   │   └── RecordDetailView.swift
│   ├── Coaching/
│   │   └── CoachingView.swift
│   ├── Profile/
│   │   └── ProfileEditView.swift
│   └── Components/
│       └── ResultSummarySheet.swift
├── Services/
│   ├── CameraService.swift         # AVCaptureSession, 프레임 콜백
│   ├── PoseDetectionService.swift  # Vision 포즈+손 감지, 좌표 변환
│   ├── SquatCounter.swift          # 순수 로직: 각도→카운트
│   └── OpenAIService.swift         # gpt-4o-mini HTTP 호출
└── Utilities/
    └── Constants.swift             # 색상, 임계값, API 키 placeholder
```

## 핵심 컴포넌트 설계

### TrackingViewModel (가장 복잡)
상태머신을 enum으로 관리. CameraService → PoseDetectionService → SquatCounter 파이프라인을 조율.
```
TrackingState: waiting | palmDetected | countdown(Int) | tracking | setComplete(Int) | resting(Int) | frameLost
```
- 상태별 Vision 요청 최적화: 대기/휴식은 손만, 추적은 포즈+손
- 타이머: countdown, resting, 세트 타이머, 전체 시간 각각 관리

### CameraService
AVCaptureSession 래퍼. 전면 카메라 설정, 프레임 전달(10fps 제한), 시작/정지.
- PoseDetectionService와 분리 → 카메라 없이 포즈 로직 테스트 가능

### PoseDetectionService
Vision 요청 실행. CMSampleBuffer 입력 → 관절 좌표/손 포인트 출력.
- 정규화 좌표 → 화면 좌표 변환
- 전면 카메라 좌우 미러링 처리
- 손바닥 판정: 5개 손가락 펴짐 각도 > 140°

### SquatCounter
순수 계산 로직. 관절 좌표 입력 → 스쿼트 카운트 출력.
- hip-knee-ankle 각도 계산
- 양쪽 평균, 한쪽만 감지 시 해당 쪽
- 상태: standing(>160°) ↔ squatting(<100°)
- standing→squatting→standing = +1 count

### OpenAIService
gpt-4o-mini 직접 HTTP 호출. 시스템 프롬프트(한국어) + 유저 데이터(프로필, 최근 7일 기록).

## 데이터 흐름
```
카메라 프레임 (10fps)
  → PoseDetectionService (Vision)
  → 관절 좌표 + 손 포인트
  → TrackingViewModel
    → 손바닥 판정 → 상태 전이
    → SquatCounter → 카운트 업데이트
  → TrackingView (SwiftUI 렌더링)
```
