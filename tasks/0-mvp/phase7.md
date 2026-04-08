# Phase 7: records

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/flow.md` — 기록탭, 기록 상세 화면
- `/docs/prd.md` — 기록 요구사항
- `/docs/data-schema.md` — WorkoutSession, CoachingRecord 스키마

그리고 이전 phase의 작업물을 반드시 확인하라:

- `MoFit/Models/WorkoutSession.swift` — 세션 필드, computed props
- `MoFit/Models/CoachingRecord.swift` — 코칭 기록 필드
- `MoFit/Utilities/Constants.swift` — AppColors

## 작업 내용

### 1. RecordsViewModel.swift

`MoFit/ViewModels/RecordsViewModel.swift`:

```swift
struct DayRecord: Identifiable {
    var id: Date { date }
    let date: Date
    let sessions: [WorkoutSession]
    let coachingRecords: [CoachingRecord]
    var totalReps: Int
    var totalSets: Int
    var totalDuration: Int
}

@Observable
class RecordsViewModel {
    var dayRecords: [DayRecord] = []
    
    func load(context: ModelContext)
}
```

구현 규칙:
- 모든 WorkoutSession을 조회하여 날짜별(Calendar.current.startOfDay)로 그룹핑
- 같은 날의 CoachingRecord도 함께 묶기
- 최신순 정렬
- DayRecord의 totalReps/Sets/Duration은 해당 날짜의 모든 세션 합산

### 2. RecordsView.swift

`MoFit/Views/Records/RecordsView.swift`:

기록탭 메인 화면.

**레이아웃:**
- 상단: "운동 기록" 타이틀
- List: 날짜별 항목
  - 각 행: 날짜 텍스트 + "N세트 · N개 · N분" + > 화살표
  - 오늘이면 "4월 8일 (오늘)" 표시
  - NavigationLink → RecordDetailView
- **빈 상태**: "아직 운동 기록이 없어요\n첫 운동을 시작해보세요!" + [운동 시작] 버튼
  - 운동 시작 버튼 탭 시 → onStartWorkout 클로저 호출 (부모에서 탭 전환 + 트래킹 시작)

```swift
struct RecordsView: View {
    var onStartWorkout: () -> Void
    // ...
}
```

**날짜 포맷:**
- 올해: "M월 d일"
- 작년 이전: "yyyy년 M월 d일"
- 오늘: "M월 d일 (오늘)"

### 3. RecordDetailView.swift

`MoFit/Views/Records/RecordDetailView.swift`:

기록 상세 화면 (NavigationLink push).

```swift
struct RecordDetailView: View {
    let dayRecord: DayRecord
}
```

**레이아웃:**
- 네비게이션 바: 뒤로 버튼 + 날짜 타이틀
- **운동 요약**: 운동 시간, 총 스쿼트 수

- **세션별 기록** (하루에 여러 세션 가능):
  - 세션 헤더: "오전 10:30" (DateFormatter "a h:mm")
  - 각 세트: "세트 1: 12개"
  - 세션이 1개면 헤더 생략

- **AI 코칭 섹션** (coachingRecords가 있을 때만):
  - 구분선 + "AI 코칭" 섹션 헤더
  - 각 코칭: 아이콘 + "운동 전 (오전 10:30)" + 코칭 메시지 텍스트
  - 코칭 없으면 이 섹션 전체 숨김

**색상:**
- 배경: AppColors.background
- 텍스트: AppColors.textPrimary / textSecondary
- 숫자 강조: AppColors.accent

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 7 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- RecordsView는 NavigationStack 안에 있어야 한다 (RecordDetailView push 위해). MainTabView에서 NavigationStack으로 감싸줄 예정이지만, 이 phase에서 RecordsView 자체에 NavigationStack을 포함하라.
- @Query로 WorkoutSession, CoachingRecord를 직접 가져오거나, ViewModel에서 FetchDescriptor 사용. 둘 다 가능.
- List 스타일: .plain, 배경색 커스텀이 필요하면 .listRowBackground(AppColors.background) 사용.
- DayRecord는 SwiftData @Model이 아니라 일반 struct이다. 뷰 표시용 데이터 구조체.
