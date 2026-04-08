# Phase 8: coaching-integration

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/flow.md` — AI 코칭탭 흐름, 앱 진입 분기
- `/docs/prd.md` — 코칭 요구사항, 화면 목록
- `/docs/code-architecture.md` — 전체 구조
- `/docs/adr.md` — ADR-04(OpenAI), ADR-10(온보딩=UserProfile존재), ADR-14(7일 컨텍스트)

그리고 이전 phase의 작업물을 **반드시 전부** 확인하라. 이 phase에서 전체 앱을 통합한다:

- `MoFit/App/MoFitApp.swift` — 현재 앱 진입점
- `MoFit/Services/OpenAIService.swift` — requestCoaching 인터페이스
- `MoFit/Models/CoachingRecord.swift` — CoachingType enum
- `MoFit/Models/UserProfile.swift` — 프로필 구조
- `MoFit/Models/WorkoutSession.swift` — 세션 구조
- `MoFit/Views/Onboarding/OnboardingView.swift` — onComplete 인터페이스
- `MoFit/Views/Home/HomeView.swift` — 홈 구조
- `MoFit/Views/Records/RecordsView.swift` — onStartWorkout 인터페이스
- `MoFit/Views/Tracking/TrackingView.swift` — 트래킹 구조

## 작업 내용

### 1. CoachingViewModel.swift

`MoFit/ViewModels/CoachingViewModel.swift`:

```swift
@Observable
class CoachingViewModel {
    var todayCoachings: [CoachingRecord] = []
    var remainingCount: Int  // 2 - todayCoachings.count
    var isLoading: Bool = false
    var errorMessage: String?
    var hasTodayWorkout: Bool = false
    
    func loadToday(context: ModelContext)
    func requestCoaching(type: CoachingType, context: ModelContext) async
}
```

구현 규칙:
- loadToday: 당일 CoachingRecord 조회 → todayCoachings 업데이트. 당일 WorkoutSession 존재 여부 → hasTodayWorkout.
- remainingCount = AppConstants.maxCoachingPerDay - todayCoachings.count
- requestCoaching:
  1. remainingCount <= 0이면 리턴
  2. type == .after && !hasTodayWorkout이면 리턴
  3. isLoading = true
  4. UserProfile 조회, 최근 7일(AppConstants.coachingContextDays) WorkoutSession 조회
  5. OpenAIService().requestCoaching() 호출
  6. 성공 시: CoachingRecord 생성 → modelContext.insert → todayCoachings 리로드
  7. 실패 시: errorMessage 설정 (횟수 차감하지 않음)
  8. isLoading = false

### 2. CoachingView.swift

`MoFit/Views/Coaching/CoachingView.swift`:

AI 코칭탭 화면.

**레이아웃:**
- 상단: "AI 코칭" 타이틀
- 남은 횟수 배지: "오늘 {N}/2 남음" (라임 그린 배경 캡슐)

- **[운동 전 코칭 받기]** 버튼
  - remainingCount > 0이고 해당 타입 미사용 시 활성
  - 로딩 중: 버튼 위에 ProgressView() 스피너

- **[운동 후 코칭 받기]** 버튼
  - hasTodayWorkout == false면 비활성 + "오늘 운동을 먼저 시작해보세요" 안내
  - remainingCount > 0이고 해당 타입 미사용 시 활성

- 2회 소진 시: 두 버튼 모두 비활성 + "내일 다시 이용할 수 있어요" 안내

- **오늘의 코칭 결과** (todayCoachings가 있을 때):
  - 각 코칭: 타입 아이콘 + "운동 전/후 (시간)" + 메시지 텍스트

- **에러 표시**: errorMessage가 있으면 "연결을 확인해주세요" + [다시 시도] 버튼

### 3. MainTabView.swift

`MoFit/Views/MainTabView.swift`:

3탭 메인 화면.

```swift
struct MainTabView: View {
    @State private var selectedTab: Int = 0
    // ...
}
```

- Tab 0: 홈 (icon: "house.fill", label: "홈")
- Tab 1: 기록 (icon: "list.clipboard.fill", label: "기록")
- Tab 2: AI 코칭 (icon: "brain.fill", label: "AI코칭")

**탭바 스타일:**
- 선택된 탭: AppColors.accent (라임 그린)
- 미선택: Color.gray
- `.tint(AppColors.accent)` 적용

**탭 간 연동:**
- RecordsView의 onStartWorkout → selectedTab = 0 + 홈에서 트래킹 시작 트리거

### 4. MoFitApp.swift 업데이트

`MoFit/App/MoFitApp.swift` 수정:

```swift
@main
struct MoFitApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [UserProfile.self, WorkoutSession.self, CoachingRecord.self])
    }
}

struct ContentView: View {
    @Query private var profiles: [UserProfile]
    @State private var onboardingComplete: Bool = false
    
    var body: some View {
        if profiles.isEmpty && !onboardingComplete {
            OnboardingView(onComplete: { onboardingComplete = true })
        } else {
            MainTabView()
        }
    }
}
```

- UserProfile 존재 여부로 온보딩/메인 분기 (ADR-10)
- preferredColorScheme(.dark) 적용 (ADR-11)

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 8 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- 이 phase는 통합 phase다. 이전 모든 phase의 코드를 꼼꼼히 읽고, 인터페이스가 맞는지 확인하라. 타입 불일치나 missing parameter가 있으면 이 phase에서 수정하라.
- MoFitApp.swift의 기존 임시 코드(Text("MoFit"))를 완전히 교체하라.
- MainTabView에서 각 탭의 View를 감싸는 NavigationStack이 필요한지 확인하라. RecordsView는 이미 NavigationStack을 포함하고 있을 수 있다. 중복 방지.
- CoachingView에서 async 호출은 .task {} 또는 Button action 내 Task {} 사용.
- preferredColorScheme(.dark)를 WindowGroup 또는 ContentView에 적용하여 다크 모드 고정.
- 탭 간 상태 공유가 필요하면 @State를 MainTabView에 두고 하위 뷰에 바인딩으로 전달.
- 모든 뷰에서 AppColors 상수를 일관되게 사용하라. 하드코딩된 색상 금지.
