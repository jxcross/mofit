import SwiftUI

struct ProfileEditView: View {
    @Bindable var profile: UserProfile
    @Environment(\.dismiss) private var dismiss

    @State private var heightText: String = ""
    @State private var weightText: String = ""
    @State private var apiKeyText: String = ""
    @State private var selectedModel: String = ""
    @State private var maxCoachingPerDay: Int = 2

    private let availableModels = ["gpt-4o-mini", "gpt-4o", "gpt-4.1-mini", "gpt-4.1-nano"]

    private var hasApiKey: Bool { !apiKeyText.isEmpty }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    Spacer()
                    Text("프로필 수정")
                        .font(.headline)
                        .foregroundStyle(AppColors.textPrimary)
                    Spacer()
                    // Invisible balance
                    Image(systemName: "xmark")
                        .font(.title3.weight(.semibold))
                        .hidden()
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)

                ScrollView {
                    VStack(spacing: 24) {
                        genderSection
                        bodyInfoSection
                        bodyTypeSection
                        goalSection

                        Divider()
                            .background(AppColors.surfaceLight)

                        workoutSettingsSection

                        Divider()
                            .background(AppColors.surfaceLight)

                        aiSettingsSection
                    }
                    .padding(.horizontal, 20)
                }

                saveButton
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                    .padding(.top, 16)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            heightText = profile.heightCm > 0 ? String(format: "%.0f", profile.heightCm) : ""
            weightText = profile.weightKg > 0 ? String(format: "%.0f", profile.weightKg) : ""
            apiKeyText = UserDefaults.standard.string(forKey: "openai_api_key") ?? ""
            selectedModel = UserDefaults.standard.string(forKey: "openai_model") ?? AppConstants.openAIModel
            let saved = UserDefaults.standard.integer(forKey: "max_coaching_per_day")
            maxCoachingPerDay = saved > 0 ? saved : AppConstants.maxCoachingPerDay
        }
    }

    // MARK: - Gender

    private var genderSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("성별")
                .font(.subheadline)
                .foregroundStyle(AppColors.textSecondary)

            HStack(spacing: 12) {
                ForEach(UserProfile.Gender.allCases, id: \.self) { g in
                    Button {
                        profile.gender = g.rawValue
                    } label: {
                        Text(g.rawValue)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(profile.gender == g.rawValue ? .black : AppColors.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                profile.gender == g.rawValue ? AppColors.accent : AppColors.surface,
                                in: RoundedRectangle(cornerRadius: 10)
                            )
                    }
                }
            }
        }
    }

    // MARK: - Body Info

    private var bodyInfoSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text("키")
                    .foregroundStyle(AppColors.textSecondary)
                TextField("cm", text: $heightText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(AppColors.textPrimary)
                    .onChange(of: heightText) { _, newValue in
                        if let val = Double(newValue) { profile.heightCm = val }
                    }
                Text("cm")
                    .foregroundStyle(AppColors.textSecondary)
            }
            .padding()
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))

            HStack {
                Text("몸무게")
                    .foregroundStyle(AppColors.textSecondary)
                TextField("kg", text: $weightText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(AppColors.textPrimary)
                    .onChange(of: weightText) { _, newValue in
                        if let val = Double(newValue) { profile.weightKg = val }
                    }
                Text("kg")
                    .foregroundStyle(AppColors.textSecondary)
            }
            .padding()
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Body Type

    private var bodyTypeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("체형")
                .font(.subheadline)
                .foregroundStyle(AppColors.textSecondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(UserProfile.BodyType.allCases, id: \.self) { type in
                    Button {
                        profile.bodyType = type.rawValue
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: type.icon)
                                .font(.title3)
                            Text(type.rawValue)
                                .font(.caption)
                        }
                        .foregroundStyle(profile.bodyType == type.rawValue ? .black : AppColors.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            profile.bodyType == type.rawValue ? AppColors.accent : AppColors.surface,
                            in: RoundedRectangle(cornerRadius: 10)
                        )
                    }
                }
            }
        }
    }

    // MARK: - Goal

    private var goalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("목표")
                .font(.subheadline)
                .foregroundStyle(AppColors.textSecondary)

            TextField("예: 3개월 안에 5kg 감량", text: $profile.goal)
                .foregroundStyle(AppColors.textPrimary)
                .padding()
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Workout Settings

    private var workoutSettingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("운동 설정")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppColors.textPrimary)

            HStack {
                Text("휴식 시간")
                    .foregroundStyle(AppColors.textSecondary)

                Spacer()

                HStack(spacing: 16) {
                    Button {
                        let newValue = profile.restDurationSeconds - AppConstants.restDurationStep
                        if newValue >= AppConstants.minRestDuration {
                            profile.restDurationSeconds = newValue
                        }
                    } label: {
                        Image(systemName: "minus")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(profile.restDurationSeconds <= AppConstants.minRestDuration ? AppColors.textSecondary : AppColors.textPrimary)
                            .frame(width: 36, height: 36)
                            .background(AppColors.surface, in: Circle())
                    }
                    .disabled(profile.restDurationSeconds <= AppConstants.minRestDuration)

                    Text("\(profile.restDurationSeconds)초")
                        .font(.body.weight(.medium))
                        .foregroundStyle(AppColors.textPrimary)
                        .frame(width: 50)

                    Button {
                        let newValue = profile.restDurationSeconds + AppConstants.restDurationStep
                        if newValue <= AppConstants.maxRestDuration {
                            profile.restDurationSeconds = newValue
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(profile.restDurationSeconds >= AppConstants.maxRestDuration ? AppColors.textSecondary : AppColors.textPrimary)
                            .frame(width: 36, height: 36)
                            .background(AppColors.surface, in: Circle())
                    }
                    .disabled(profile.restDurationSeconds >= AppConstants.maxRestDuration)
                }
            }
            .padding()
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - AI Settings

    private var aiSettingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AI 설정")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppColors.textPrimary)

            // 하루 코칭 횟수
            VStack(alignment: .leading, spacing: 6) {
                Text("하루 코칭 횟수")
                    .font(.caption)
                    .foregroundStyle(AppColors.textSecondary)

                HStack {
                    HStack(spacing: 16) {
                        Button { if maxCoachingPerDay > 1 { maxCoachingPerDay -= 1 } } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(hasApiKey && maxCoachingPerDay > 1 ? AppColors.accent : AppColors.textSecondary.opacity(0.3))
                        }
                        .disabled(!hasApiKey || maxCoachingPerDay <= 1)

                        Text("\(maxCoachingPerDay)회")
                            .font(.body.weight(.bold).monospacedDigit())
                            .foregroundStyle(AppColors.textPrimary)
                            .frame(width: 40)

                        Button { if maxCoachingPerDay < 20 { maxCoachingPerDay += 1 } } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(hasApiKey && maxCoachingPerDay < 20 ? AppColors.accent : AppColors.textSecondary.opacity(0.3))
                        }
                        .disabled(!hasApiKey || maxCoachingPerDay >= 20)
                    }

                    Spacer()

                    if !hasApiKey {
                        Text("API Key 필요")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
                .padding()
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("OpenAI API Key")
                    .font(.caption)
                    .foregroundStyle(AppColors.textSecondary)

                SecureField("sk-...", text: $apiKeyText)
                    .foregroundStyle(AppColors.textPrimary)
                    .padding()
                    .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("모델")
                    .font(.caption)
                    .foregroundStyle(AppColors.textSecondary)

                HStack(spacing: 8) {
                    ForEach(availableModels, id: \.self) { model in
                        Button {
                            selectedModel = model
                        } label: {
                            Text(model.replacingOccurrences(of: "gpt-", with: ""))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(selectedModel == model ? .black : AppColors.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    selectedModel == model ? AppColors.accent : AppColors.surface,
                                    in: RoundedRectangle(cornerRadius: 8)
                                )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Save Button

    private var saveButton: some View {
        Button {
            UserDefaults.standard.set(apiKeyText, forKey: "openai_api_key")
            UserDefaults.standard.set(selectedModel, forKey: "openai_model")
            UserDefaults.standard.set(maxCoachingPerDay, forKey: "max_coaching_per_day")
            dismiss()
        } label: {
            Text("저장")
                .font(.headline)
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(AppColors.accent, in: RoundedRectangle(cornerRadius: 14))
        }
    }
}
