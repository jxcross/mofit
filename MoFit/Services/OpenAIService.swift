import Foundation

@MainActor
class OpenAIService {

    enum OpenAIError: LocalizedError {
        case apiKeyMissing
        case httpError(Int)
        case invalidResponse

        var errorDescription: String? {
            switch self {
            case .apiKeyMissing:
                return "OpenAI API 키가 설정되지 않았습니다. Constants.swift의 openAIAPIKey를 확인하세요."
            case .httpError(let code):
                return "OpenAI API 요청 실패 (HTTP \(code))"
            case .invalidResponse:
                return "OpenAI API 응답을 파싱할 수 없습니다."
            }
        }
    }

    func requestCoaching(
        type: CoachingRecord.CoachingType,
        profile: UserProfile,
        recentSessions: [WorkoutSession]
    ) async throws -> String {
        let apiKey = UserDefaults.standard.string(forKey: "openai_api_key") ?? AppConstants.openAIAPIKey
        guard !apiKey.isEmpty else { throw OpenAIError.apiKeyMissing }

        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let systemPrompt: String
        if type == .before {
            systemPrompt = """
                당신은 전문 운동 코치입니다. 사용자의 프로필과 최근 운동 기록을 바탕으로 맞춤형 코칭을 제공합니다.
                - 간결하고 동기부여가 되는 톤으로 답변하세요.
                - 구체적인 조언을 포함하세요.
                - 3-5문장으로 답변하세요.
                - 반드시 마지막 줄에 추천 운동량을 다음 형식으로 포함하세요: [추천: N세트 M개]
                  예: [추천: 3세트 15개] 또는 [추천: 4세트 20개]
                """
        } else {
            systemPrompt = """
                당신은 전문 운동 코치입니다. 사용자의 프로필과 최근 운동 기록을 바탕으로 맞춤형 코칭을 제공합니다.
                - 간결하고 동기부여가 되는 톤으로 답변하세요.
                - 구체적인 조언을 포함하세요.
                - 3-5문장으로 답변하세요.
                """
        }

        let userMessage = buildUserMessage(type: type, profile: profile, recentSessions: recentSessions)

        let body: [String: Any] = [
            "model": UserDefaults.standard.string(forKey: "openai_model") ?? AppConstants.openAIModel,
            "max_tokens": 300,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userMessage]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw OpenAIError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw OpenAIError.httpError(httpResponse.statusCode)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw OpenAIError.invalidResponse
        }

        return content
    }

    // MARK: - Private

    private func buildUserMessage(
        type: CoachingRecord.CoachingType,
        profile: UserProfile,
        recentSessions: [WorkoutSession]
    ) -> String {
        let typeLabel = type == .before ? "운동 전" : "운동 후"

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        var sessionsText = "없음"
        if !recentSessions.isEmpty {
            sessionsText = recentSessions.map { session in
                let dateStr = dateFormatter.string(from: session.date)
                return "- \(dateStr): \(session.totalSets)세트, 총 \(session.totalReps)개"
            }.joined(separator: "\n")
        }

        return """
            [코칭 타입] \(typeLabel)

            [사용자 프로필]
            - 성별: \(profile.gender)
            - 키: \(profile.heightCm)cm
            - 몸무게: \(profile.weightKg)kg
            - 체형: \(profile.bodyType)
            - 목표: \(profile.goal.isEmpty ? "미설정" : profile.goal)

            [최근 7일 운동 기록]
            \(sessionsText)
            """
    }
}
