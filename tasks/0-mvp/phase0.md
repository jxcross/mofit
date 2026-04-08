# Phase 0: project-setup

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/prd.md`
- `/docs/data-schema.md`
- `/docs/code-architecture.md`
- `/docs/adr.md`

## 작업 내용

Xcode 프로젝트 기반 구조와 SwiftData 모델, 상수 파일을 생성한다.

### 1. 디렉토리 구조 생성

```
MoFit/
├── App/
├── Models/
├── ViewModels/
├── Views/
│   ├── Onboarding/
│   ├── Home/
│   ├── Tracking/
│   ├── Records/
│   ├── Coaching/
│   ├── Profile/
│   └── Components/
├── Services/
├── Utilities/
└── Resources/
    └── Assets.xcassets/
```

### 2. project.yml (xcodegen 설정)

프로젝트 루트에 `project.yml`을 생성한다:

```yaml
name: MoFit
options:
  bundleIdPrefix: com.mofit
  deploymentTarget:
    iOS: "17.0"
  xcodeVersion: "26.3"
settings:
  base:
    INFOPLIST_FILE: MoFit/Info.plist
    SWIFT_VERSION: "6.0"
targets:
  MoFit:
    type: application
    platform: iOS
    sources:
      - path: MoFit
    settings:
      base:
        INFOPLIST_FILE: MoFit/Info.plist
        PRODUCT_BUNDLE_IDENTIFIER: com.mofit.app
        TARGETED_DEVICE_FAMILY: "1"
        SUPPORTED_PLATFORMS: "iphonesimulator iphoneos"
    info:
      path: MoFit/Info.plist
      properties:
        UILaunchScreen: {}
        NSCameraUsageDescription: "운동 자세를 분석하기 위해 카메라가 필요합니다."
        UIUserInterfaceStyle: Dark
        CFBundleDisplayName: "모핏"
```

주의: xcodegen의 project.yml 스펙에 맞게 작성하라. `info.properties`에 카메라 권한과 다크 모드 고정을 설정한다. `UIUserInterfaceStyle: Dark`로 시스템 설정 무시.

### 3. Info.plist

`MoFit/Info.plist`를 생성한다. xcodegen이 info 속성을 merge하므로, 기본적인 plist 구조만 있으면 된다.

### 4. Constants.swift

`MoFit/Utilities/Constants.swift`:

```swift
import SwiftUI

enum AppColors {
    static let accent = Color(hex: "32FF7E")       // 라임 그린
    static let background = Color.black
    static let surface = Color(white: 0.12)
    static let surfaceLight = Color(white: 0.18)
    static let textPrimary = Color.white
    static let textSecondary = Color(white: 0.6)
}

enum AppConstants {
    static let palmHoldDuration: TimeInterval = 1.0
    static let countdownSeconds: Int = 5
    static let squatDownAngle: Double = 100.0
    static let squatUpAngle: Double = 160.0
    static let maxCoachingPerDay: Int = 2
    static let poseConfidenceThreshold: Float = 0.3
    static let handConfidenceThreshold: Float = 0.5
    static let palmFingerExtendedAngle: Double = 140.0
    static let defaultRestDuration: Int = 60
    static let minRestDuration: Int = 30
    static let maxRestDuration: Int = 180
    static let restDurationStep: Int = 30
    static let frameProcessingRate: Int = 10  // fps
    static let coachingContextDays: Int = 7
    static let openAIAPIKey: String = ""  // placeholder — 빌드 시 주입
    static let openAIModel: String = "gpt-4o-mini"
}
```

Color(hex:) extension도 포함하라.

### 5. SwiftData 모델 3개

`MoFit/Models/UserProfile.swift`:
- @Model class UserProfile
- 프로퍼티: gender(String), heightCm(Double), weightKg(Double), bodyType(String), goal(String), restDurationSeconds(Int, 기본 60), createdAt(Date)
- Gender enum: male("남성"), female("여성") — CaseIterable, String rawValue
- BodyType enum: slim("마른"), normal("보통"), muscular("근육질"), overweight("과체중") — CaseIterable, String rawValue, SF Symbol icon 프로퍼티
- computed property로 genderEnum, bodyTypeEnum 변환

`MoFit/Models/WorkoutSession.swift`:
- @Model class WorkoutSession
- 프로퍼티: date(Date), setReps([Int]), durationSeconds(Int)
- computed: totalReps(setReps.reduce(0,+)), totalSets(setReps.count)

`MoFit/Models/CoachingRecord.swift`:
- @Model class CoachingRecord
- 프로퍼티: date(Date), type(String — "before"/"after"), message(String)
- CoachingType enum: before("before"), after("after")
- computed: coachingType

### 6. MoFitApp.swift (최소 진입점)

`MoFit/App/MoFitApp.swift`:
- @main App 구조체
- SwiftData modelContainer 설정 (UserProfile, WorkoutSession, CoachingRecord)
- body: 임시로 Text("MoFit") 표시 (이후 phase에서 교체)

### 7. Xcode 프로젝트 생성

`xcodegen generate` 실행하여 .xcodeproj 생성.

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 0 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- Assets.xcassets 폴더에 최소한 Contents.json을 생성하라. 비어있으면 xcodegen이 무시할 수 있다.
- AccentColor.colorset을 생성하여 라임 그린(#32FF7E)을 설정하라.
- SwiftData @Model에서 enum을 직접 저장하지 마라. String으로 저장하고 computed property로 변환하라 (ADR-02 참조).
- project.yml의 sources 경로가 실제 디렉토리와 일치해야 한다.
- Swift 6 strict concurrency가 켜져있을 수 있다. @Model 클래스가 Sendable 관련 경고를 내면 @MainActor를 붙이거나 Swift 5 모드로 변경하라.
