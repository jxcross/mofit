# Phase 4: onboarding

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/flow.md` — 온보딩 흐름
- `/docs/prd.md` — 온보딩 요구사항
- `/docs/code-architecture.md` — MVVM 구조

그리고 이전 phase의 작업물을 반드시 확인하라:

- `MoFit/Models/UserProfile.swift` — Gender, BodyType enum, @Model 구조
- `MoFit/Utilities/Constants.swift` — AppColors, AppConstants
- `MoFit/App/MoFitApp.swift` — SwiftData 컨테이너 설정

## 작업 내용

### 1. OnboardingViewModel.swift

`MoFit/ViewModels/OnboardingViewModel.swift`:

```swift
@Observable
class OnboardingViewModel {
    var currentStep: Int = 0  // 0~3
    var gender: Gender?
    var heightCm: String = ""
    var weightKg: String = ""
    var bodyType: BodyType?
    var goal: String = ""
    
    var canProceed: Bool  // 현재 단계의 필수값 충족 여부
    
    func next()
    func previous()
    func save(modelContext: ModelContext)
}
```

구현 규칙:
- step 0 (성별): gender != nil이면 canProceed = true
- step 1 (신체): heightCm과 weightKg가 유효한 숫자이면 canProceed = true
- step 2 (체형): bodyType != nil이면 canProceed = true
- step 3 (목표): 항상 canProceed = true (목표는 선택사항)
- save(): UserProfile 생성 후 modelContext.insert. heightCm/weightKg는 Double로 변환. goal이 빈 문자열이면 그대로 저장.

### 2. OnboardingView.swift

`MoFit/Views/Onboarding/OnboardingView.swift`:

4단계 온보딩 화면. TabView(selection:)으로 구현.

**공통 레이아웃:**
- 배경: AppColors.background
- 상단: 진행률 dot indicator (4개 원, 현재 단계는 라임 그린, 나머지 회색)
- 하단: [이전](step 0에서는 숨김) / [다음 or 시작하기](canProceed이 false면 비활성)

**Step 0 — 성별:**
- 타이틀: "성별을 선택해주세요"
- 남성/여성 버튼 2개. 선택 시 라임 그린 테두리/배경.

**Step 1 — 신체 정보:**
- 타이틀: "신체 정보를 입력해주세요"
- 키(cm) TextField, 몸무게(kg) TextField — keyboardType: .decimalPad

**Step 2 — 체형:**
- 타이틀: "체형을 선택해주세요"
- 4개 카드 (SF Symbol + 텍스트). 선택 시 라임 그린.

**Step 3 — 목표:**
- 타이틀: "운동 목표를 알려주세요"
- TextField, placeholder: "예: 3개월 안에 5kg 감량"
- 버튼 텍스트: "시작하기"

**시작하기 탭 시:** viewModel.save() 호출. onComplete 클로저 호출 (부모 뷰에서 온보딩 완료 처리).

```swift
struct OnboardingView: View {
    var onComplete: () -> Void
    // ...
}
```

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 4 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- TabView에서 `.tabViewStyle(.page(indexDisplayMode: .never))`를 사용하여 기본 page indicator를 숨기고, 커스텀 dot indicator를 사용하라.
- isUserInteractionEnabled 대신 SwiftUI의 `gesture` 비활성화나 TabView의 programmatic navigation을 사용하여 스와이프를 막아라. 버튼으로만 이동 가능하게.
- @Environment(\.modelContext) 사용하여 SwiftData context 접근.
- 색상은 반드시 AppColors 상수를 사용하라.
