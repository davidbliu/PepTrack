//
//  ChangeGoalsView.swift
//  PepTrack
//
//  Created by lauren liu on 2/18/26.
//

import FirebaseAuth
import FirebaseFirestore
import SwiftUI

struct ChangeGoalsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var nutritionData: NutritionData

    private var uid: String? { Auth.auth().currentUser?.uid }

    private var onboardingDataKey: String { "onboardingData.\(uid ?? "unknown")" }
    private var macroTargetsKey: String { "macroTargets.\(uid ?? "unknown")" }
    private var goalAchievementPromptKey: String { "goalAchievementPrompt.\(uid ?? "unknown")" }

    private var onboardingDataJSON: String {
        get { UserDefaults.standard.string(forKey: onboardingDataKey) ?? "" }
        nonmutating set { UserDefaults.standard.set(newValue, forKey: onboardingDataKey) }
    }

    private var macroTargetsJSON: String {
        get { UserDefaults.standard.string(forKey: macroTargetsKey) ?? "" }
        nonmutating set { UserDefaults.standard.set(newValue, forKey: macroTargetsKey) }
    }

    @State private var selectedGoal: PrimaryGoal = .maintainWeight
    @State private var selectedMetrics: Set<MetricPreference> = []
    @State private var weightUnit: WeightUnit = .lb
    @State private var currentWeightText: String = ""
    @State private var goalWeightText: String = ""
    @State private var calorieGoalText: String = ""
    @State private var proteinGoalText: String = ""
    @State private var carbGoalText: String = ""
    @State private var fatGoalText: String = ""
    @State private var selectedWaterGoal: Double = 64

    @State private var didManuallyEditMacros: Bool = false
    @State private var isLoading: Bool = true
    @State private var useRecommendedTargets: Bool = true
    @State private var errorMessage: String? = nil
    @State private var showSavedBanner: Bool = false

    @State private var originalGoal: PrimaryGoal = .maintainWeight
    @State private var originalWeightUnit: WeightUnit = .lb
    @State private var originalCurrentWeight: Double? = nil
    @State private var originalGoalWeight: Double? = nil

    private let waterGoalOptions: [(label: String, value: Double)] = [
        ("48 oz (6 cups)", 48),
        ("64 oz (8 cups)", 64),
        ("80 oz (10 cups)", 80),
        ("100 oz (12.5 cups)", 100),
    ]

    private struct MacroTargets: Codable {
        let useRecommendedTargets: Bool
        let calorieGoal: Double
        let proteinGoal: Double
        let carbGoal: Double
        let fatGoal: Double
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Primary goal") {
                    Picker("Goal", selection: $selectedGoal) {
                        ForEach(PrimaryGoal.allCases, id: \.self) { goal in
                            Text(goal.rawValue).tag(goal)
                        }
                    }
                    .onChange(of: selectedGoal) { _, newGoal in
                        guard !isLoading else { return }
                        guard useRecommendedTargets else { return }
                        applyDefaultsToMacroFields(for: newGoal)
                        saveMacroTargetsLocally()
                        saveMacroTargetsIntoNutritionData()
                    }
                }

                Section {
                    if let errorMessage {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                    if showSavedBanner {
                        Text("Saved ✓").foregroundStyle(.green)
                    }

                    Toggle("Use recommended targets", isOn: $useRecommendedTargets)
                        .onChange(of: useRecommendedTargets) { _, newValue in
                            guard !isLoading else { return }
                            errorMessage = nil
                            if newValue {
                                applyDefaultsToMacroFields(for: selectedGoal)
                                saveMacroTargetsIntoNutritionData()
                                saveMacroTargetsLocally()
                                Task { await nutritionData.saveGoalTargetsForCurrentUser() }
                            } else {
                                saveMacroTargetsLocally()
                            }
                        }

                    macroTextFieldRow(title: "Calories", unit: "kcal/day", text: $calorieGoalText, keyboard: .numberPad)
                        .onChange(of: calorieGoalText) { _, _ in if !useRecommendedTargets { didManuallyEditMacros = true } }
                    macroTextFieldRow(title: "Protein", unit: "g/day", text: $proteinGoalText, keyboard: .decimalPad)
                        .onChange(of: proteinGoalText) { _, _ in if !useRecommendedTargets { didManuallyEditMacros = true } }
                    macroTextFieldRow(title: "Carbs", unit: "g/day", text: $carbGoalText, keyboard: .decimalPad)
                        .onChange(of: carbGoalText) { _, _ in if !useRecommendedTargets { didManuallyEditMacros = true } }
                    macroTextFieldRow(title: "Fat", unit: "g/day", text: $fatGoalText, keyboard: .decimalPad)
                        .onChange(of: fatGoalText) { _, _ in if !useRecommendedTargets { didManuallyEditMacros = true } }

                } header: {
                    HStack {
                        Text("Macro targets")
                        Spacer()
                        Text(useRecommendedTargets ? "Turn off to edit" : "Edit then tap Save")
                            .foregroundStyle(.secondary).font(.caption)
                    }
                }

                Section("Dashboard metrics") {
                    ForEach(MetricPreference.allCases, id: \.self) { metric in
                        Button {
                            toggleMetric(metric)
                        } label: {
                            HStack {
                                Text(metric.rawValue)
                                Spacer()
                                Image(systemName: selectedMetrics.contains(metric) ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                // MARK: - Water Goal
                Section("Daily water goal") {
                    ForEach(waterGoalOptions, id: \.value) { option in
                        Button {
                            selectedWaterGoal = option.value
                        } label: {
                            HStack {
                                Text(option.label)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if selectedWaterGoal == option.value {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Color(red: 0.35, green: 0.72, blue: 1.0))
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section("Weight goals (optional)") {
                    Picker("Units", selection: $weightUnit) {
                        Text("lbs").tag(WeightUnit.lb)
                        Text("kg").tag(WeightUnit.kg)
                    }
                    .pickerStyle(.segmented)

                    LabeledContent("Current weight") {
                        TextField(weightUnit.displayName, text: $currentWeightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    LabeledContent("Goal weight") {
                        TextField(weightUnit.displayName, text: $goalWeightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .navigationTitle("Change goals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        guard validateAll() else { return }
                        let newCurrentWeight = parseOptionalDouble(currentWeightText)
                        let newGoalWeight = parseOptionalDouble(goalWeightText)
                        let weightsOrGoalChanged =
                            (selectedGoal != originalGoal) ||
                            (weightUnit != originalWeightUnit) ||
                            (newCurrentWeight != originalCurrentWeight) ||
                            (newGoalWeight != originalGoalWeight)

                        saveAll()
                        saveMacroTargetsLocally()

                        // Apply water goal immediately
                        nutritionData.waterGoal = selectedWaterGoal

                        Task {
                            if weightsOrGoalChanged {
                                UserDefaults.standard.removeObject(forKey: goalAchievementPromptKey)
                                await MainActor.run {
                                    nutritionData.evaluateGoalAchievementPromptFromOnboardingCache()
                                }
                            }
                            if let uid = Auth.auth().currentUser?.uid {
                                let payload: [String: Any] = [
                                    "goal": selectedGoal.rawValue,
                                    "metrics": Array(selectedMetrics).map(\.rawValue),
                                    "weightUnit": weightUnit.rawValue,
                                    "currentWeight": parseOptionalDouble(currentWeightText) as Any,
                                    "goalWeight": parseOptionalDouble(goalWeightText) as Any,
                                    "updatedAt": Timestamp(date: Date()),
                                ]
                                do {
                                    try await Firestore.firestore()
                                        .collection("users").document(uid)
                                        .collection("settings").document("onboarding")
                                        .setData(payload, merge: true)
                                } catch {
                                    print("DEBUG: Failed to save onboarding settings with error \(error.localizedDescription)")
                                }
                            }
                            await nutritionData.saveGoalTargetsForCurrentUser()
                            await MainActor.run { dismiss() }
                        }
                    }
                }
            }
            .onAppear {
                isLoading = true
                loadExisting()
            }
        }
    }

    private func macroTextFieldRow(title: String, unit: String, text: Binding<String>, keyboard: UIKeyboardType) -> some View {
        HStack(spacing: 12) {
            Text(title)
            Spacer()
            TextField("", text: text)
                .keyboardType(keyboard)
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 72)
                .disabled(useRecommendedTargets)
                .foregroundStyle(!useRecommendedTargets ? .primary : .secondary)
            Text(unit).foregroundStyle(.secondary)
        }
    }

    private func toggleMetric(_ metric: MetricPreference) {
        if selectedMetrics.contains(metric) { selectedMetrics.remove(metric) }
        else { selectedMetrics.insert(metric) }
    }

    private func parseOptionalDouble(_ s: String) -> Double? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed)
    }

    private func parseRequiredDouble(_ s: String) -> Double? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed)
    }

    private func parseRequiredInt(_ s: String) -> Int? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Int(trimmed)
    }

    private func validateMacros() -> Bool {
        errorMessage = nil
        guard let calories = parseRequiredInt(calorieGoalText), calories > 0 else {
            errorMessage = "Calories must be a whole number greater than 0."; return false
        }
        guard let protein = parseRequiredDouble(proteinGoalText), protein >= 0 else {
            errorMessage = "Protein must be a number 0 or greater."; return false
        }
        guard let carbs = parseRequiredDouble(carbGoalText), carbs >= 0 else {
            errorMessage = "Carbs must be a number 0 or greater."; return false
        }
        guard let fat = parseRequiredDouble(fatGoalText), fat >= 0 else {
            errorMessage = "Fat must be a number 0 or greater."; return false
        }
        return true
    }

    private func validateAll() -> Bool {
        if !useRecommendedTargets { return validateMacros() }
        return true
    }

    private func defaults(for goal: PrimaryGoal) -> (cal: Double, pro: Double, carb: Double, fat: Double) {
        switch goal {
        case .maintainWeight: (2000, 120, 250, 70)
        case .loseWeight:     (1700, 130, 200, 60)
        case .gainWeight:     (2300, 130, 300, 80)
        }
    }

    private func applyDefaultsToMacroFields(for goal: PrimaryGoal) {
        let d = defaults(for: goal)
        calorieGoalText = String(format: "%.0f", d.cal)
        proteinGoalText = formatNumber(d.pro)
        carbGoalText    = formatNumber(d.carb)
        fatGoalText     = formatNumber(d.fat)
    }

    private func formatNumber(_ value: Double) -> String {
        value == floor(value) ? String(format: "%.0f", value) : String(format: "%.1f", value)
    }

    private func formatWeight(_ value: Double) -> String {
        value == floor(value) ? String(format: "%.0f", value) : String(format: "%.1f", value)
    }

    private func loadExisting() {
        errorMessage = nil
        showSavedBanner = false

        if !onboardingDataJSON.isEmpty,
           let data = onboardingDataJSON.data(using: .utf8),
           let onboarding = try? JSONDecoder().decode(OnboardingData.self, from: data)
        {
            selectedGoal    = onboarding.goal
            selectedMetrics = onboarding.metrics
            weightUnit      = onboarding.weightUnit ?? .lb
            if let cw = onboarding.currentWeight { currentWeightText = formatWeight(cw) }
            if let gw = onboarding.goalWeight    { goalWeightText    = formatWeight(gw) }
            originalGoal          = onboarding.goal
            originalWeightUnit    = onboarding.weightUnit ?? .lb
            originalCurrentWeight = onboarding.currentWeight
            originalGoalWeight    = onboarding.goalWeight
        } else {
            selectedGoal   = .maintainWeight
            selectedMetrics = []
            weightUnit      = .lb
            originalGoal    = selectedGoal
            originalWeightUnit = weightUnit
            originalCurrentWeight = nil
            originalGoalWeight    = nil
        }

        // Load water goal from NutritionData (already loaded from Firestore)
        selectedWaterGoal = nutritionData.waterGoal

        if let targets = decodeMacroTargetsFromLocal() {
            useRecommendedTargets = targets.useRecommendedTargets
            calorieGoalText = String(format: "%.0f", targets.calorieGoal)
            proteinGoalText = formatNumber(targets.proteinGoal)
            carbGoalText    = formatNumber(targets.carbGoal)
            fatGoalText     = formatNumber(targets.fatGoal)
            nutritionData.calorieGoal = targets.calorieGoal
            nutritionData.proteinGoal = targets.proteinGoal
            nutritionData.carbGoal    = targets.carbGoal
            nutritionData.fatGoal     = targets.fatGoal
            didManuallyEditMacros = !targets.useRecommendedTargets
        } else {
            useRecommendedTargets = true
            applyDefaultsToMacroFields(for: selectedGoal)
            saveMacroTargetsIntoNutritionData()
            saveMacroTargetsLocally()
            didManuallyEditMacros = false
        }

        isLoading = false
    }

    private func saveMacroTargetsIntoNutritionData() {
        let d = defaults(for: selectedGoal)
        nutritionData.calorieGoal = Double(parseRequiredInt(calorieGoalText) ?? Int(d.cal))
        nutritionData.proteinGoal = parseRequiredDouble(proteinGoalText) ?? d.pro
        nutritionData.carbGoal    = parseRequiredDouble(carbGoalText)    ?? d.carb
        nutritionData.fatGoal     = parseRequiredDouble(fatGoalText)     ?? d.fat
    }

    private func saveMacroTargetsLocally() {
        let d = defaults(for: selectedGoal)
        let payload = MacroTargets(
            useRecommendedTargets: useRecommendedTargets,
            calorieGoal: Double(parseRequiredInt(calorieGoalText) ?? Int(d.cal)),
            proteinGoal: parseRequiredDouble(proteinGoalText) ?? d.pro,
            carbGoal:    parseRequiredDouble(carbGoalText)    ?? d.carb,
            fatGoal:     parseRequiredDouble(fatGoalText)     ?? d.fat
        )
        if let data = try? JSONEncoder().encode(payload) {
            macroTargetsJSON = String(data: data, encoding: .utf8) ?? ""
        }
    }

    private func decodeMacroTargetsFromLocal() -> MacroTargets? {
        guard !macroTargetsJSON.isEmpty else { return nil }
        guard let data = macroTargetsJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(MacroTargets.self, from: data)
    }

    private func saveAll() {
        let onboarding = OnboardingData(
            goal: selectedGoal,
            metrics: selectedMetrics,
            weightUnit: weightUnit,
            currentWeight: parseOptionalDouble(currentWeightText),
            goalWeight: parseOptionalDouble(goalWeightText)
        )
        do {
            let encoded = try JSONEncoder().encode(onboarding)
            onboardingDataJSON = String(data: encoded, encoding: .utf8) ?? ""
        } catch {}
        saveMacroTargetsIntoNutritionData()
    }
}
