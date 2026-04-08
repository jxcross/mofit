# Phase 6: home

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/flow.md` — 홈탭 레이아웃, 프로필 수정 흐름
- `/docs/prd.md` — 홈탭 요구사항
- `/docs/data-schema.md` — UserProfile, WorkoutSession 스키마

그리고 이전 phase의 작업물을 반드시 확인하라:

- `MoFit/Models/UserProfile.swift` — 프로필 필드, Gender/BodyType enum
- `MoFit/Models/WorkoutSession.swift` — 세션 필드, computed props
- `MoFit/Utilities/Constants.swift` — AppColors, 휴식 시간 상수
- `MoFit/Views/Tracking/TrackingView.swift` — TrackingView 인터페이스 (restDuration, onComplete)
- `MoFit/Views/Components/ResultSummarySheet.swift` — ResultSummarySheet 인터페이스
- `MoFit/ViewModels/TrackingViewModel.swift` — 트래킹 VM 구조 확인

## 작업 내용

### 1. HomeViewModel.swift

`MoFit/ViewModels/HomeViewModel.swift`:

```swift
@Observable
class HomeViewModel {
    var todaySessions: [WorkoutSession] = []
    var todayTotalReps: Int
    var todayTotalSets: Int
    var todayTotalDuration: Int  // 초
    
    func loadTodaySessions(context: ModelContext)
}
```

구현 규칙:
- loadTodaySessions: 오늘 날짜(Calendar.current.startOfDay)부터 내일까지 범위로 WorkoutSession 쿼리
- todaySessions를 시간순 정렬
- todayTotalReps/Sets/Duration은 computed 또는 load 시 계산

### 2. HomeView.swift

`MoFit/Views/Home/HomeView.swift`:

```swift
struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    // ...
}
```

**레이아웃:**

**상단 바:**
- 좌: ⚙️ 버튼 → 프로필 수정 시트
- 중: "모핏" (bold, 라임 그린)
- 우: 사용자 이름(profile.goal의 첫 단어 또는 "사용자") + 오늘 날짜("M/d")

**오늘의 운동 요약 카드:**
- 기록 있을 때: "{N}세트 · {N}개 · {N}분" (surface 배경 카드)
- 기록 없을 때: "아직 오늘 운동 기록이 없어요" (textSecondary)

**운동 시작 버튼:**
- 크고 눈에 띄는 라임 그린 버튼
- 탭 → fullScreenCover로 TrackingView 표시
- TrackingView의 onComplete에서 세션 저장 + 결과 요약 시트 표시

**오늘 세트 기록 (스크롤):**
- 세션별로 구분: "오전 10:30" 헤더 (DateFormatter — "a h:mm")
- 각 세트: "세트 1: 12개"
- 기록 없으면 이 섹션 숨김

**운동 완료 후 흐름:**
1. TrackingView dismiss
2. 세션이 nil이 아니면 modelContext.insert(session)
3. ResultSummarySheet 표시 (previousSession: 오늘 이전 가장 최근 세션)
4. ResultSummarySheet dismiss → 홈 데이터 리로드

### 3. ProfileEditView.swift

`MoFit/Views/Profile/ProfileEditView.swift`:

프로필 수정 시트.

```swift
struct ProfileEditView: View {
    @Bindable var profile: UserProfile
    @Environment(\.dismiss) private var dismiss
}
```

**레이아웃:**
- 상단: ✕ 닫기 버튼 + "프로필 수정" 타이틀
- 성별: 남성/여성 선택 버튼
- 키: TextField (cm)
- 몸무게: TextField (kg)
- 체형: 4개 카드
- 목표: TextField
- 구분선
- "운동 설정" 섹션 헤더
- 휴식 시간: [-] {N}초 [+] 스테퍼 (30초 단위, 30~180초)
- [저장] 버튼 (라임 그린) → dismiss

구현 규칙:
- @Bindable로 직접 UserProfile 수정. SwiftData가 자동 저장.
- 휴식 시간 스테퍼: 30초 단위로 +/-, min 30, max 180
- gender/bodyType은 rawValue String으로 직접 수정

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 6 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- HomeView에서 TrackingView를 fullScreenCover로 띄울 때, isPresented 바인딩을 사용하라.
- ResultSummarySheet도 별도의 .sheet로 표시. TrackingView dismiss 후에 표시해야 하므로, 순서에 주의. onDismiss 콜백 체인이나 상태 변수로 제어.
- @Query는 SwiftData의 자동 쿼리 매크로. FetchDescriptor를 사용해도 된다.
- 날짜 비교: Calendar.current.isDateInToday() 사용하거나 startOfDay 비교.
- 프로필이 없는 경우는 발생하지 않는다 (온보딩 필수). 하지만 profiles.first로 안전하게 접근하라.
