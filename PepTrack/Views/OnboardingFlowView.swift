//
//  OnboardingFlowView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct OnboardingFlowView: View {
    // App-level flag: show onboarding only once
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

    // Collected answers (in-memory until finish)
    @State private var selectedGoal: PrimaryGoal? = nil
    @State private var selectedMetrics: Set<MetricPreference> = []

    @State private var weightUnit: WeightUnit = .lb
    @State private var currentWeightText: String = ""
    @State private var goalWeightText: String = ""

    @EnvironmentObject var viewModel: AuthViewModel
    @EnvironmentObject var nutritionData: NutritionData

    private var uid: String? { Auth.auth().currentUser?.uid }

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

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                headerBar

                ScrollView {
                    VStack(spacing: 16) {
                        switch step {
                        case .welcome:
                            welcomeStep
                        case .goal:
                            goalStep
                        case .metrics:
                            metricsStep
                        case .weight:
                            weightStep
                        case .finish:
                            finishStep
                        }
                    }
                    .padding()
                }

                bottomBar
                    .padding()
                    .background(.ultraThinMaterial)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private extension OnboardingFlowView {

    var headerBar: some View {
        HStack(spacing: 12) {
            Button {
                goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 44, height: 44)
            }
            .disabled(step == .welcome)
            .opacity(step == .welcome ? 0.3 : 1.0)

            VStack(alignment: .leading, spacing: 2) {
                Text("Set up PepTrack")
                    .font(.headline)
                Text(progressText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    var progressText: String {
        switch step {
        case .welcome: return "Step 0 of 3"
        case .goal: return "Step 1 of 3"
        case .metrics: return "Step 2 of 3"
        case .weight: return "Step 3 of 3"
        case .finish: return "Done"
        }
    }

    func goBack() {
        switch step {
        case .welcome:
            break
        case .goal:
            step = .welcome
        case .metrics:
            step = .goal
        case .weight:
            step = .metrics
        case .finish:
            step = .weight
        }
    }

    func goNext() {
        switch step {
        case .welcome:
            step = .goal
        case .goal:
            step = .metrics
        case .metrics:
            step = .weight
        case .weight:
            step = .finish
        case .finish:
            break
        }
    }
}

// Steps UI
private extension OnboardingFlowView {

    var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Let’s figure out your health goals.")
                .font(.title2)
                .fontWeight(.semibold)

            Text("We’ll personalize your dashboard based on what you pick.")
                .font(.body)
                .foregroundStyle(.secondary)

            onboardingCard {
                HStack {
                    Text("You can change this later in Settings.")
                    Spacer()
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var goalStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Are you trying to…")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Pick the option that matches your main goal right now.")
                .foregroundStyle(.secondary)

            VStack(spacing: 10) {
                ForEach(PrimaryGoal.allCases, id: \.self) { goal in
                    selectableRow(
                        title: goal.rawValue,
                        isSelected: selectedGoal == goal
                    ) {
                        selectedGoal = goal
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var metricsStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What metrics are important to you?")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Select all that you want to see on your dashboard.")
                .foregroundStyle(.secondary)

            VStack(spacing: 10) {
                ForEach(MetricPreference.allCases, id: \.self) { metric in
                    checkboxRow(
                        title: metric.rawValue,
                        isChecked: selectedMetrics.contains(metric)
                    ) {
                        toggleMetric(metric)
                    }
                }
            }

            onboardingCard {
                Text("You can change these later.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var weightStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Optional: Weight goals")
                .font(.title2)
                .fontWeight(.semibold)

            Text("You can skip this now and add it later.")
                .foregroundStyle(.secondary)

            onboardingCard {
                VStack(alignment: .leading, spacing: 12) {

                    Picker("Units", selection: $weightUnit) {
                        Text("lbs").tag(WeightUnit.lb)
                        Text("kg").tag(WeightUnit.kg)
                    }
                    .pickerStyle(.segmented)

                    TextField("Current weight (\(weightUnit.displayName))", text: $currentWeightText)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)

                    TextField("Goal weight (\(weightUnit.displayName))", text: $goalWeightText)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var finishStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("You’re all set!")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Here’s what we’ll start with:")
                .foregroundStyle(.secondary)

            onboardingCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Goal")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(selectedGoal?.rawValue ?? "—")
                            .fontWeight(.semibold)
                    }

                    Divider()

                    HStack(alignment: .top) {
                        Text("Metrics")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(metricsSummary)
                            .multilineTextAlignment(.trailing)
                            .fontWeight(.semibold)
                    }

                    if let weightSummaryText {
                        Divider()

                        HStack(alignment: .top) {
                            Text("Weight")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(weightSummaryText)
                                .multilineTextAlignment(.trailing)
                                .fontWeight(.semibold)
                        }
                    }
                }
            }

            Text("Tap Finish to go to your dashboard.")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var metricsSummary: String {
        if selectedMetrics.isEmpty { return "—" }
        return selectedMetrics
            .map { $0.rawValue }
            .sorted()
            .joined(separator: ", ")
    }

    var weightSummaryText: String? {
        let current = parseOptionalDouble(currentWeightText)
        let goal = parseOptionalDouble(goalWeightText)

        if current == nil && goal == nil { return nil }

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
        if value == floor(value) {
            return String(format: "%.0f", value)
        } else {
            return String(format: "%.1f", value)
        }
    }
}

private extension OnboardingFlowView {

    var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                goBack()
            } label: {
                Text("Back")
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
            }
            .buttonStyle(.bordered)
            .disabled(step == .welcome)

            Button {
                primaryAction()
            } label: {
                Text(primaryButtonTitle)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canContinue)
        }
    }

    var primaryButtonTitle: String {
        switch step {
        case .welcome: return "Get Started"
        case .goal: return "Next"
        case .metrics: return "Next"
        case .weight: return "Next"
        case .finish: return "Finish"
        }
    }

    var canContinue: Bool {
        switch step {
        case .welcome:
            return true
        case .goal:
            return selectedGoal != nil
        case .metrics:
            return !selectedMetrics.isEmpty
        case .weight:
            return true
        case .finish:
            return true
        }
    }

    func primaryAction() {
        switch step {
        case .welcome:
            goNext()
        case .goal:
            goNext()
        case .metrics:
            goNext()
        case .weight:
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
                    "metrics": Array(selectedMetrics).map { $0.rawValue },
                    "weightUnit": weightUnit.rawValue,
                    "currentWeight": parseOptionalDouble(currentWeightText) as Any,
                    "goalWeight": parseOptionalDouble(goalWeightText) as Any,
                    "updatedAt": Timestamp(date: Date())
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

    func toggleMetric(_ metric: MetricPreference) {
        if selectedMetrics.contains(metric) {
            selectedMetrics.remove(metric)
        } else {
            selectedMetrics.insert(metric)
        }
    }
}

private extension OnboardingFlowView {

    func onboardingCard<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    func selectableRow(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    func checkboxRow(title: String, isChecked: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Image(systemName: isChecked ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(isChecked ? .primary : .secondary)
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}
