# Phase 3: squat-openai

## 사전 준비

먼저 아래 문서들을 반드시 읽고 프로젝트의 전체 아키텍처와 설계 의도를 완전히 이해하라:

- `/docs/code-architecture.md` — SquatCounter, OpenAIService 설계
- `/docs/adr.md` (ADR-04: OpenAI gpt-4o-mini, ADR-05: API 키 하드코딩, ADR-09: 스쿼트 각도 기반, ADR-14: 코칭 컨텍스트 7일)
- `/docs/data-schema.md` — UserProfile, WorkoutSession 스키마

그리고 이전 phase의 작업물을 반드시 확인하라:

- `MoFit/Services/PoseDetectionService.swift` — DetectedBody 구조체, 관절 좌표 형식
- `MoFit/Utilities/Constants.swift` — squatDownAngle, squatUpAngle, openAIAPIKey, openAIModel
- `MoFit/Models/UserProfile.swift` — 프로필 필드
- `MoFit/Models/WorkoutSession.swift` — 세션 필드

## 작업 내용

### 1. SquatCounter.swift

`MoFit/Services/SquatCounter.swift`:

순수 로직 클래스. Vision/카메라에 의존하지 않는다.

```swift
enum SquatPhase {
    case standing
    case squatting
}

@Observable
class SquatCounter {
    var count: Int = 0
    var phase: SquatPhase = .standing
    
    func update(joints: [VNHumanBodyPoseObservation.JointName: CGPoint])
    func reset()
}
```

구현 규칙:
- **각도 계산**: hip, knee, ankle 3점으로 무릎 각도 계산
  - 벡터 A = hip - knee, 벡터 B = ankle - knee
  - angle = acos(dot(A,B) / (|A| * |B|)) → degree 변환
- **양쪽 다리**: 왼쪽(leftHip-leftKnee-leftAnkle)과 오른쪽(rightHip-rightKnee-rightAnkle) 각각 계산
  - 양쪽 다 감지되면 평균
  - 한쪽만 감지되면 해당 쪽 사용
  - 둘 다 없으면 무시 (update 안 함)
- **상태 전이**:
  - standing 상태에서 각도 < `AppConstants.squatDownAngle`(100°) → squatting으로 전환
  - squatting 상태에서 각도 > `AppConstants.squatUpAngle`(160°) → standing으로 전환, count += 1
- reset(): count = 0, phase = .standing

### 2. OpenAIService.swift

`MoFit/Services/OpenAIService.swift`:

OpenAI gpt-4o-mini에 HTTP 직접 호출하는 서비스.

```swift
class OpenAIService {
    func requestCoaching(
        type: CoachingType,
        profile: UserProfile,
        recentSessions: [WorkoutSession]
    ) async throws -> String
}
```

구현 규칙:
- URL: `https://api.openai.com/v1/chat/completions`
- Authorization: `Bearer {AppConstants.openAIAPIKey}`
- Model: `AppConstants.openAIModel` ("gpt-4o-mini")
- **시스템 프롬프트** (한국어):
  ```
  당신은 전문 운동 코치입니다. 사용자의 프로필과 최근 운동 기록을 바탕으로 맞춤형 코칭을 제공합니다.
  - 간결하고 동기부여가 되는 톤으로 답변하세요.
  - 구체적인 조언을 포함하세요.
  - 3-5문장으로 답변하세요.
  ```
- **유저 메시지**: 프로필 정보(성별, 키, 몸무게, 체형, 목표) + 최근 7일 운동 기록(날짜, 세트 수, 총 개수) + 코칭 타입(운동 전/후)을 구조화된 텍스트로 전송
- URLSession.shared.data(for:) 사용
- JSON 파싱: choices[0].message.content 추출
- 에러 처리: HTTP 상태 코드 확인, API 키 미설정 시 명확한 에러 메시지
- max_tokens: 300

## Acceptance Criteria

```bash
cd /Users/admin/DEVELOP/Y2026/GITHUB/01-JXCROSS/mofit && xcodegen generate && xcodebuild build -scheme MoFit -destination 'platform=iOS Simulator,name=iPhone 17 Pro' 2>&1 | tail -5
```

빌드가 `BUILD SUCCEEDED`로 완료되어야 한다.

## AC 검증 방법

위 AC 커맨드를 실행하라. 모두 통과하면 `/tasks/0-mvp/index.json`의 phase 3 status를 `"completed"`로 변경하라.
수정 3회 이상 시도해도 실패하면 status를 `"error"`로 변경하고, 에러 내용을 index.json의 해당 phase에 `"error_message"` 필드로 기록하라.

## 주의사항

- SquatCounter는 Vision import가 필요하다 (VNHumanBodyPoseObservation.JointName 타입 사용). 하지만 실제 Vision 요청을 수행하지는 않는다.
- OpenAIService에서 API 키가 빈 문자열이면 요청을 보내지 말고 적절한 에러를 throw하라.
- URLSession 호출에서 Sendable 관련 경고가 날 수 있다. async/await 패턴을 사용하면 대부분 해결된다.
- OpenAI 응답 JSON 구조: `{"choices": [{"message": {"content": "..."}}]}` — 이 경로만 파싱하면 된다.
