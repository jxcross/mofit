import SwiftUI
import SwiftData

struct OnboardingView: View {
    var onComplete: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = OnboardingViewModel()

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                dotIndicator
                    .padding(.top, 20)

                TabView(selection: $viewModel.currentStep) {
                    genderStep.tag(0)
                    bodyInfoStep.tag(1)
                    bodyTypeStep.tag(2)
                    goalStep.tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: viewModel.currentStep)

                navigationButtons
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Dot Indicator

    private var dotIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<4, id: \.self) { index in
                Circle()
                    .fill(index == viewModel.currentStep ? AppColors.accent : AppColors.textSecondary)
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.bottom, 20)
    }

    // MARK: - Navigation Buttons

    private var navigationButtons: some View {
        HStack {
            if viewModel.currentStep > 0 {
                Button {
                    viewModel.previous()
                } label: {
                    Text("이전")
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
            } else {
                Spacer().frame(maxWidth: .infinity)
            }

            Button {
                if viewModel.currentStep == 3 {
                    viewModel.save(modelContext: modelContext)
                    onComplete()
                } else {
                    viewModel.next()
                }
            } label: {
                Text(viewModel.currentStep == 3 ? "시작하기" : "다음")
                    .fontWeight(.bold)
                    .foregroundStyle(AppColors.background)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        viewModel.canProceed ? AppColors.accent : AppColors.surfaceLight,
                        in: RoundedRectangle(cornerRadius: 12)
                    )
            }
            .disabled(!viewModel.canProceed)
        }
    }

    // MARK: - Step 0: Gender

    private var genderStep: some View {
        VStack(spacing: 32) {
            Text("성별을 선택해주세요")
                .font(.title2).bold()
                .foregroundStyle(AppColors.textPrimary)

            HStack(spacing: 16) {
                ForEach(UserProfile.Gender.allCases, id: \.self) { g in
                    Button {
                        viewModel.gender = g
                    } label: {
                        Text(g.rawValue)
                            .font(.headline)
                            .foregroundStyle(viewModel.gender == g ? AppColors.background : AppColors.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                            .background(
                                viewModel.gender == g ? AppColors.accent : AppColors.surface,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(viewModel.gender == g ? AppColors.accent : Color.clear, lineWidth: 2)
                            )
                    }
                }
            }
            .padding(.horizontal, 24)

            Spacer()
        }
        .padding(.top, 40)
    }

    // MARK: - Step 1: Body Info

    private var bodyInfoStep: some View {
        VStack(spacing: 32) {
            Text("신체 정보를 입력해주세요")
                .font(.title2).bold()
                .foregroundStyle(AppColors.textPrimary)

            VStack(spacing: 16) {
                HStack {
                    Text("키")
                        .foregroundStyle(AppColors.textSecondary)
                    TextField("cm", text: $viewModel.heightCm)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(AppColors.textPrimary)
                    Text("cm")
                        .foregroundStyle(AppColors.textSecondary)
                }
                .padding()
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))

                HStack {
                    Text("몸무게")
                        .foregroundStyle(AppColors.textSecondary)
                    TextField("kg", text: $viewModel.weightKg)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(AppColors.textPrimary)
                    Text("kg")
                        .foregroundStyle(AppColors.textSecondary)
                }
                .padding()
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 24)

            Spacer()
        }
        .padding(.top, 40)
    }

    // MARK: - Step 2: Body Type

    private var bodyTypeStep: some View {
        VStack(spacing: 32) {
            Text("체형을 선택해주세요")
                .font(.title2).bold()
                .foregroundStyle(AppColors.textPrimary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(UserProfile.BodyType.allCases, id: \.self) { type in
                    Button {
                        viewModel.bodyType = type
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: type.icon)
                                .font(.title)
                            Text(type.rawValue)
                                .font(.subheadline)
                        }
                        .foregroundStyle(viewModel.bodyType == type ? AppColors.background : AppColors.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                        .background(
                            viewModel.bodyType == type ? AppColors.accent : AppColors.surface,
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(viewModel.bodyType == type ? AppColors.accent : Color.clear, lineWidth: 2)
                        )
                    }
                }
            }
            .padding(.horizontal, 24)

            Spacer()
        }
        .padding(.top, 40)
    }

    // MARK: - Step 3: Goal

    private var goalStep: some View {
        VStack(spacing: 32) {
            Text("운동 목표를 알려주세요")
                .font(.title2).bold()
                .foregroundStyle(AppColors.textPrimary)

            TextField("예: 3개월 안에 5kg 감량", text: $viewModel.goal)
                .foregroundStyle(AppColors.textPrimary)
                .padding()
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 24)

            Spacer()
        }
        .padding(.top, 40)
    }
}
