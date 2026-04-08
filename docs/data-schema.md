# MoFit 데이터 스키마

SwiftData, 로컬 전용. 모델 3개.

## UserProfile
앱에 1개만 존재. 온보딩 시 생성.
```swift
@Model class UserProfile {
    var gender: String              // "남성" | "여성"
    var heightCm: Double
    var weightKg: Double
    var bodyType: String            // "마른" | "보통" | "근육질" | "과체중"
    var goal: String                // 빈 문자열 허용
    var restDurationSeconds: Int    // 기본 60, 범위 30~180, 30초 단위
    var createdAt: Date
}
```
- 온보딩 완료 판단 = UserProfile 존재 여부 (별도 플래그 없음)
- gender, bodyType은 String 저장 + enum 변환 computed property

## WorkoutSession
하루에 여러 개 가능 (오전/오후 각각).
```swift
@Model class WorkoutSession {
    var date: Date                  // 세션 시작 시각
    var setReps: [Int]              // 예: [12, 14, 10]
    var durationSeconds: Int        // 전체 운동 시간(초)
}
```
- `totalReps`: computed (`setReps.reduce(0, +)`)
- `totalSets`: computed (`setReps.count`)
- 0개 완료 세션은 저장하지 않음

## CoachingRecord
하루 최대 2개 (전/후 각 1개).
```swift
@Model class CoachingRecord {
    var date: Date                  // 요청 시각
    var type: String                // "before" | "after"
    var message: String             // AI 응답 전문
}
```
- 하루 코칭 횟수 = 당일 CoachingRecord count
- "운동 후" 코칭은 당일 WorkoutSession 존재 시만 요청 가능

## 관계
모델 간 명시적 관계 없음. 날짜 기반으로 조회 결합.
- 기록 상세: WorkoutSession.date 기준 같은 날의 CoachingRecord 함께 표시
- 코칭 컨텍스트: UserProfile 1개 + 최근 7일 WorkoutSession 조회
