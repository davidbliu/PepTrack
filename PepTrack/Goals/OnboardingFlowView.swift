//
//  OnboardingFlowView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import FirebaseAuth
import FirebaseFirestore
import SwiftUI

struct OnboardingFlowView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("onboardingData") private var onboardingDataJSON: String = ""

    private enum Step: Int, CaseIterable {
        case welcome = 0
        case goal
        case metrics
        case weight
        case finish
    }

    @State private var step: Step = .welcome

    @State private var selectedGoal: PrimaryGoal? = nil
    @State private var selectedMetrics: Set<MetricPreference> = []

    @State private var weightUnit: WeightUnit = .lb
    @State private var currentWeightText: String = ""
    @State private var goalWeightText: String = ""

    @EnvironmentObject var viewModel: AuthViewModel
    @EnvironmentObject var nutritionData: NutritionData

    private var uid: String? {
        Auth.auth().currentUser?.uid
    }

    private var onboardingDataKey: String {
        "onboardingData.\(uid ?? "unknown")"
    }

    private var hasCompletedOnboardingKey: String {
        "hasCompletedOnboarding.\(uid ?? "unknown")"
    }

    private var goalAchievementPromptKey: String {
        "goalAchievementPrompt.\(uid ?? "unknown")"
    }

    private var perUserOnboardingDataJSON: String {
        get { UserDefaults.standard.string(forKey: onboardingDataKey) ?? "" }
        nonmutating set { UserDefaults.standard.set(newValue, forKey: onboardingDataKey) }
    }

    private var perUserHasCompletedOnboarding: Bool {
        get { UserDefaults.standard.bool(forKey: hasCompletedOnboardingKey) }
        nonmutating set { UserDefaults.standard.set(newValue, forKey: hasCompletedOnboardingKey) }
    }

    private var totalSteps: Int { 3 }

    private var currentStepIndex: Int {
        switch step {
        case .welcome: return 0
        case .goal:    return 1
        case .metrics: return 2
        case .weight:  return 3
        case .finish:  return 3
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                headerBar

                ScrollView {
                    VStack(spacing: 24) {
                        switch step {
                        case .welcome:  welcomeStep
                        case .goal:     goalStep
                        case .metrics:  metricsStep
                        case .weight:   weightStep
                        case .finish:   finishStep
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal)
                    .padding(.top, 16)
                    .padding(.bottom, 32)
                }

                bottomBar
                    .padding()
                    .background(.ultraThinMaterial)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Step Hero Icon (middle steps)
    // Matches the circle + gradient style of welcome and finish heroes
    func stepHeroIcon(systemName: String, colors: [Color]) -> some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [colors[0].opacity(0.15), colors[1].opacity(0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 100, height: 100)

            Image(systemName: systemName)
                .font(.system(size: 46))
                .foregroundStyle(
                    LinearGradient(
                        colors: colors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 4)
    }
}

// MARK: - Header

private extension OnboardingFlowView {
    var headerBar: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button {
                    goBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 36, height: 36)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(Circle())
                }
                .disabled(step == .welcome)
                .opacity(step == .welcome ? 0 : 1)

                Spacer()

                VStack(spacing: 2) {
                    Text("Set up PepTrack")
                        .font(.title3)
                        .fontWeight(.semibold)
                    Text(progressText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Color.clear
                    .frame(width: 36, height: 36)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            // Progress bar (hidden on welcome + finish)
            if step != .welcome && step != .finish {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color(.systemFill))
                            .frame(height: 4)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.blue)
                            .frame(width: geo.size.width * CGFloat(currentStepIndex) / CGFloat(totalSteps), height: 4)
                            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: currentStepIndex)
                    }
                }
                .frame(height: 4)
                .padding(.horizontal)
            }
        }
        .padding(.bottom, 10)
    }

    var progressText: String {
        switch step {
        case .welcome: return "Let's get started"
        case .goal:    return "Step 1 of 3"
        case .metrics: return "Step 2 of 3"
        case .weight:  return "Step 3 of 3"
        case .finish:  return "All done!"
        }
    }

    func goBack() {
        switch step {
        case .welcome: break
        case .goal:    step = .welcome
        case .metrics: step = .goal
        case .weight:  step = .metrics
        case .finish:  step = .weight
        }
    }

    func goNext() {
        switch step {
        case .welcome: step = .goal
        case .goal:    step = .metrics
        case .metrics: step = .weight
        case .weight:  step = .finish
        case .finish:  break
        }
    }
}

// MARK: - Steps

private extension OnboardingFlowView {

    // MARK: Welcome
    var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Icon hero
            HStack {
                Spacer()
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.blue.opacity(0.15), Color.green.opacity(0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)

                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .green],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                Spacer()
            }
            .padding(.top, 8)

            VStack(alignment: .leading, spacing: 8) {
                Text("Let's figure out your health goals.")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("We'll personalize your dashboard based on what you pick.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
            }

            // Feature highlights
            VStack(spacing: 0) {
                featureRow(
                    icon: "chart.bar.fill",
                    color: .orange,
                    title: "Track your macros",
                    subtitle: "Calories, protein, carbs & fat"
                )

                Divider().padding(.leading, 56)

                featureRow(
                    icon: "flame.fill",
                    color: .red,
                    title: "Build streaks",
                    subtitle: "Stay consistent day after day"
                )

                Divider().padding(.leading, 56)

                featureRow(
                    icon: "trophy.fill",
                    color: Color(red: 0.85, green: 0.65, blue: 0.13),
                    title: "Set your goal",
                    subtitle: "Personalized to you"
                )
            }
            .padding(.vertical, 4)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
            )

            HStack(spacing: 6) {
                Image(systemName: "gearshape")
                    .font(.caption)
                Text("You can change everything later in Settings.")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    func featureRow(icon: String, color: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(color.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: Goal
    var goalStep: some View {
        VStack(alignment: .center, spacing: 20) {
            stepHeroIcon(
                systemName: "trophy.fill",
                colors: [Color.orange, Color.yellow]
            )

            VStack(spacing: 8) {
                Text("Are you trying to…")
                    .font(.title2)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)

                Text("Pick the option that matches your main goal right now.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            VStack(spacing: 10) {
                goalOptionCard(
                    goal: .loseWeight,
                    icon: "arrow.down.circle.fill",
                    color: .blue,
                    subtitle: "Calorie deficit, higher protein"
                )
                goalOptionCard(
                    goal: .maintainWeight,
                    icon: "equal.circle.fill",
                    color: .green,
                    subtitle: "Balanced macros for maintenance"
                )
                goalOptionCard(
                    goal: .gainWeight,
                    icon: "arrow.up.circle.fill",
                    color: .orange,
                    subtitle: "Calorie surplus, more carbs"
                )
            }
        }
        .frame(maxWidth: .infinity)
    }

    func goalOptionCard(goal: PrimaryGoal, icon: String, color: Color, subtitle: String) -> some View {
        let isSelected = selectedGoal == goal

        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                selectedGoal = goal
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isSelected ? color.opacity(0.20) : Color(.tertiarySystemFill))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(isSelected ? color : Color(.secondaryLabel))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(goal.rawValue)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? color : Color(.tertiaryLabel))
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isSelected ? color.opacity(0.08) : Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? color.opacity(0.45) : Color(.separator).opacity(0.25), lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
    }

    // MARK: Metrics
    var metricsStep: some View {
        VStack(alignment: .center, spacing: 20) {
            stepHeroIcon(
                systemName: "chart.bar.fill",
                colors: [Color.orange, Color.yellow]
            )

            VStack(spacing: 8) {
                Text("What matters to you?")
                    .font(.title2)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)

                Text("Select the metrics you want to track on your dashboard.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            VStack(spacing: 10) {
                metricOptionCard(
                    metric: .calories,
                    icon: "flame.fill",
                    color: .orange,
                    subtitle: "Total energy intake"
                )
                metricOptionCard(
                    metric: .protein,
                    icon: "p.circle.fill",
                    color: .green,
                    subtitle: "Muscle building & recovery"
                )
                metricOptionCard(
                    metric: .carbs,
                    icon: "c.circle.fill",
                    color: .blue,
                    subtitle: "Your main energy source"
                )
                metricOptionCard(
                    metric: .fat,
                    icon: "f.circle.fill",
                    color: .yellow,
                    subtitle: "Essential fats & hormones"
                )
                metricOptionCard(
                    metric: .hydration,
                    icon: "drop.fill",
                    color: Color(red: 0.66, green: 0.86, blue: 1.0),
                    subtitle: "Daily water intake"
                )
            }

            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle")
                    .font(.caption)
                Text("Select at least one to continue.")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    func metricOptionCard(metric: MetricPreference, icon: String, color: Color, subtitle: String) -> some View {
        let isChecked = selectedMetrics.contains(metric)

        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                toggleMetric(metric)
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isChecked ? color.opacity(0.20) : Color(.tertiarySystemFill))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(isChecked ? color : Color(.secondaryLabel))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(metric.rawValue)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: isChecked ? "checkmark.square.fill" : "square")
                    .font(.system(size: 20))
                    .foregroundStyle(isChecked ? color : Color(.tertiaryLabel))
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isChecked ? color.opacity(0.08) : Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isChecked ? color.opacity(0.45) : Color(.separator).opacity(0.25), lineWidth: isChecked ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isChecked)
    }

    // MARK: Weight
    var weightStep: some View {
        VStack(alignment: .center, spacing: 20) {
            stepHeroIcon(
                systemName: "scalemass.fill",
                colors: [Color.green, Color.blue]
            )

            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Text("Weight goals")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Optional")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Capsule())
                }

                Text("Add your current and goal weight to track your progress. You can skip this and add it later.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            VStack(spacing: 0) {
                Picker("Units", selection: $weightUnit) {
                    Text("lbs").tag(WeightUnit.lb)
                    Text("kg").tag(WeightUnit.kg)
                }
                .pickerStyle(.segmented)
                .padding(14)

                Divider()

                HStack(spacing: 12) {
                    Image(systemName: "scalemass")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 24)
                    TextField("Current weight (\(weightUnit.displayName))", text: $currentWeightText)
                        .keyboardType(.decimalPad)
                }
                .padding(14)

                Divider()

                HStack(spacing: 12) {
                    Image(systemName: "trophy")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 24)
                    TextField("Goal weight (\(weightUnit.displayName))", text: $goalWeightText)
                        .keyboardType(.decimalPad)
                }
                .padding(14)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
            )
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Finish
    var finishStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Icon hero
            HStack {
                Spacer()
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.green.opacity(0.15), Color.blue.opacity(0.10)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.green, .blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                Spacer()
            }
            .padding(.top, 8)

            VStack(alignment: .leading, spacing: 8) {
                Text("You're all set!")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("Here's a summary of your setup.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 0) {
                summaryRow(label: "Goal", value: selectedGoal?.rawValue ?? "—", icon: "target", color: .blue)

                Divider().padding(.leading, 50)

                summaryRow(label: "Metrics", value: metricsSummary, icon: "chart.bar.fill", color: .orange)

                if let weightSummaryText {
                    Divider().padding(.leading, 50)
                    summaryRow(label: "Weight", value: weightSummaryText, icon: "scalemass", color: .green)
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
            )

            Text("Tap Finish to go to your dashboard.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    func summaryRow(label: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(color.opacity(0.15))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(color)
            }
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
                .multilineTextAlignment(.trailing)
        }
        .padding(14)
    }

    var metricsSummary: String {
        if selectedMetrics.isEmpty { return "—" }
        return selectedMetrics.map(\.rawValue).sorted().joined(separator: ", ")
    }

    var weightSummaryText: String? {
        let current = parseOptionalDouble(currentWeightText)
        let goal = parseOptionalDouble(goalWeightText)
        if current == nil, goal == nil { return nil }
        let unit = weightUnit.displayName
        if let current, let goal {
            return "\(formatWeight(current)) → \(formatWeight(goal)) \(unit)"
        } else if let current {
            return "\(formatWeight(current)) \(unit)"
        } else if let goal {
            return "Goal: \(formatWeight(goal)) \(unit)"
        } else {
            return nil
        }
    }

    func formatWeight(_ value: Double) -> String {
        value == floor(value) ? String(format: "%.0f", value) : String(format: "%.1f", value)
    }
}

// MARK: - Bottom Bar

private extension OnboardingFlowView {
    var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                goBack()
            } label: {
                Text("Back")
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color(.separator).opacity(0.3), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .foregroundStyle(step == .welcome ? Color(.tertiaryLabel) : .primary)
            .disabled(step == .welcome)

            Button {
                primaryAction()
            } label: {
                Text(primaryButtonTitle)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(canContinue ? Color.blue : Color.blue.opacity(0.35))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(!canContinue)
            .animation(.easeInOut(duration: 0.2), value: canContinue)
        }
    }

    var primaryButtonTitle: String {
        switch step {
        case .welcome: "Get Started"
        case .goal:    "Next"
        case .metrics: "Next"
        case .weight:  "Next"
        case .finish:  "Finish"
        }
    }

    var canContinue: Bool {
        switch step {
        case .welcome: true
        case .goal:    selectedGoal != nil
        case .metrics: !selectedMetrics.isEmpty
        case .weight:  true
        case .finish:  true
        }
    }

    func primaryAction() {
        switch step {
        case .welcome, .goal, .metrics, .weight:
            goNext()
        case .finish:
            saveAndFinish()
        }
    }

    func parseOptionalDouble(_ s: String) -> Double? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed)
    }

    func toggleMetric(_ metric: MetricPreference) {
        if selectedMetrics.contains(metric) {
            selectedMetrics.remove(metric)
        } else {
            selectedMetrics.insert(metric)
        }
    }

    func saveAndFinish() {
        guard let goal = selectedGoal else { return }

        let data = OnboardingData(
            goal: goal,
            metrics: selectedMetrics,
            weightUnit: weightUnit,
            currentWeight: parseOptionalDouble(currentWeightText),
            goalWeight: parseOptionalDouble(goalWeightText)
        )

        nutritionData.applyMacroTargets(for: goal)

        do {
            let encoded = try JSONEncoder().encode(data)
            perUserOnboardingDataJSON = String(data: encoded, encoding: .utf8) ?? ""
            perUserHasCompletedOnboarding = true
        } catch {
            perUserHasCompletedOnboarding = true
        }

        UserDefaults.standard.removeObject(forKey: goalAchievementPromptKey)

        onboardingDataJSON = ""
        hasCompletedOnboarding = false

        Task {
            if let uid = Auth.auth().currentUser?.uid {
                let payload: [String: Any] = [
                    "goal": goal.rawValue,
                    "metrics": Array(selectedMetrics).map(\.rawValue),
                    "weightUnit": weightUnit.rawValue,
                    "currentWeight": parseOptionalDouble(currentWeightText) as Any,
                    "goalWeight": parseOptionalDouble(goalWeightText) as Any,
                    "updatedAt": Timestamp(date: Date()),
                ]
                do {
                    try await Firestore.firestore()
                        .collection("users")
                        .document(uid)
                        .collection("settings")
                        .document("onboarding")
                        .setData(payload, merge: true)
                } catch {
                    print("DEBUG: Failed to save onboarding settings with error \(error.localizedDescription)")
                }
            }

            await viewModel.setOnboardingCompleted()
        }
    }
}
