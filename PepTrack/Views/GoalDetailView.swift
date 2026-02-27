//
//  GoalDetailView.swift
//  PepTrack
//
//  Created by lauren liu on 2/19/26.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct GoalDetailView: View {
    @EnvironmentObject var nutritionData: NutritionData
    @Environment(\.dismiss) private var dismiss

    @AppStorage("onboardingData") private var onboardingDataJSON: String = ""

    @State private var showChangeGoals: Bool = false

    @State private var showUpdateWeightSheet: Bool = false
    @State private var editWeightUnit: WeightUnit = .lb
    @State private var editCurrentWeightText: String = ""
    @State private var editGoalWeightText: String = ""
    @State private var updateError: String? = nil

    private var uid: String? { Auth.auth().currentUser?.uid }

    private var onboardingDataKey: String {
        "onboardingData.\(uid ?? "unknown")"
    }

    private var goalAchievementPromptKey: String {
        "goalAchievementPrompt.\(uid ?? "unknown")"
    }

    private var perUserOnboardingDataJSON: String {
        UserDefaults.standard.string(forKey: onboardingDataKey) ?? ""
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard
                    todayProgressCard
                    targetsCard

                    if showsWeightGoals {
                        weightGoalsCard
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Your goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Change") {
                        showChangeGoals = true
                    }
                }
            }
            .sheet(isPresented: $showChangeGoals) {
                ChangeGoalsView()
                    .environmentObject(nutritionData)
            }
            .sheet(isPresented: $showUpdateWeightSheet) {
                updateWeightSheet
            }
            .onAppear {
                if let data = onboardingData {
                    editWeightUnit = data.weightUnit ?? .lb
                    if let cw = data.currentWeight { editCurrentWeightText = format1(cw) } else { editCurrentWeightText = "" }
                    if let gw = data.goalWeight { editGoalWeightText = format1(gw) } else { editGoalWeightText = "" }
                }
            }
        }
    }

    private var onboardingData: OnboardingData? {
        guard !perUserOnboardingDataJSON.isEmpty else { return nil }
        guard let data = perUserOnboardingDataJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(OnboardingData.self, from: data)
    }
}

private extension GoalDetailView {
    var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(onboardingData?.goal.rawValue ?? "Goal not set")
                .font(.title2)
                .fontWeight(.bold)

            Text(goalSubtitleText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Divider()

            HStack(alignment: .firstTextBaseline) {
                Label("Calories today", systemImage: "flame")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                Text("\(format0(nutritionData.calories)) / \(format0(nutritionData.calorieGoal)) kcal")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    var todayProgressCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today")
                .font(.headline)

            progressRow(
                title: "Calories",
                systemImage: "flame.fill",
                value: nutritionData.calories,
                goal: nutritionData.calorieGoal,
                unit: "kcal"
            )

            Divider()

            progressRow(
                title: "Protein",
                systemImage: "p.circle.fill",
                value: nutritionData.protein,
                goal: nutritionData.proteinGoal,
                unit: "g"
            )

            progressRow(
                title: "Carbs",
                systemImage: "c.circle.fill",
                value: nutritionData.carbohydrates,
                goal: nutritionData.carbGoal,
                unit: "g"
            )

            progressRow(
                title: "Fat",
                systemImage: "f.circle.fill",
                value: nutritionData.fat,
                goal: nutritionData.fatGoal,
                unit: "g"
            )
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    var targetsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Targets")
                .font(.headline)

            targetRow(title: "Calories", value: format0(nutritionData.calorieGoal), unit: "kcal/day")
            targetRow(title: "Protein", value: format0(nutritionData.proteinGoal), unit: "g/day")
            targetRow(title: "Carbs", value: format0(nutritionData.carbGoal), unit: "g/day")
            targetRow(title: "Fat", value: format0(nutritionData.fatGoal), unit: "g/day")
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    var weightGoalsCard: some View {
        let current = onboardingData?.currentWeight
        let goal = onboardingData?.goalWeight
        let unit = (onboardingData?.weightUnit ?? .lb).displayName

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weight goals")
                    .font(.headline)

                Spacer()

                Button("Update") {
                    if let data = onboardingData {
                        editWeightUnit = data.weightUnit ?? .lb
                        editCurrentWeightText = data.currentWeight.map(format1) ?? ""
                        editGoalWeightText = data.goalWeight.map(format1) ?? ""
                    }
                    updateError = nil
                    showUpdateWeightSheet = true
                }
            }

            if let current {
                targetRow(title: "Current", value: format1(current), unit: unit)
            }
            if let goal {
                targetRow(title: "Goal", value: format1(goal), unit: unit)
            }

            if let current, let goal {
                Divider()
                HStack {
                    Text("Change")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(format1(current)) → \(format1(goal)) \(unit)")
                        .fontWeight(.semibold)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

private extension GoalDetailView {
    var updateWeightSheet: some View {
        NavigationStack {
            Form {
                Section("Units") {
                    Picker("Units", selection: $editWeightUnit) {
                        Text("lbs").tag(WeightUnit.lb)
                        Text("kg").tag(WeightUnit.kg)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Weights") {

                    LabeledContent("Current weight") {
                        TextField(editWeightUnit.displayName, text: $editCurrentWeightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    LabeledContent("Goal weight") {
                        TextField(editWeightUnit.displayName, text: $editGoalWeightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    if let updateError {
                        Text(updateError)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Update weight")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { showUpdateWeightSheet = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        saveWeightEdits()
                    }
                }
            }
        }
    }

    func saveWeightEdits() {
        updateError = nil

        let current = parseOptionalDouble(editCurrentWeightText)
        let goal = parseOptionalDouble(editGoalWeightText)

        if !editCurrentWeightText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, current == nil {
            updateError = "Current weight must be a valid number."
            return
        }
        if !editGoalWeightText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, goal == nil {
            updateError = "Goal weight must be a valid number."
            return
        }

        guard let uid = Auth.auth().currentUser?.uid else {
            updateError = "Not signed in."
            return
        }

        let existing = onboardingData

        let updated = OnboardingData(
            goal: existing?.goal ?? .maintainWeight,
            metrics: existing?.metrics ?? [],
            weightUnit: editWeightUnit,
            currentWeight: current,
            goalWeight: goal
        )

        if let encoded = try? JSONEncoder().encode(updated),
           let json = String(data: encoded, encoding: .utf8) {
            UserDefaults.standard.set(json, forKey: onboardingDataKey)
        }

        UserDefaults.standard.removeObject(forKey: goalAchievementPromptKey)

        Task {
            let payload: [String: Any] = [
                "weightUnit": editWeightUnit.rawValue,
                "currentWeight": current as Any,
                "goalWeight": goal as Any,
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
                print("DEBUG: Failed to save weight edits: \(error.localizedDescription)")
            }

            await MainActor.run {
                nutritionData.evaluateGoalAchievementPromptFromOnboardingCache()
                showUpdateWeightSheet = false
            }
        }
    }

    func parseOptionalDouble(_ s: String) -> Double? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed)
    }
}

private extension GoalDetailView {
    func targetRow(title: String, value: String, unit: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
            Text(unit)
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }

    func progressRow(
        title: String,
        systemImage: String,
        value: Double,
        goal: Double,
        unit: String
    ) -> some View {
        let safeGoal = max(goal, 1)
        let progress = min(max(value / safeGoal, 0), 1)

        return VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Label(title, systemImage: systemImage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                Text("\(format0(value)) / \(format0(goal)) \(unit)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }

            ProgressView(value: progress)
        }
    }
}

private extension GoalDetailView {
    var showsWeightGoals: Bool {
        let current = onboardingData?.currentWeight
        let goal = onboardingData?.goalWeight
        return current != nil || goal != nil
    }

    var goalSubtitleText: String {
        guard let goal = onboardingData?.goal else {
            return "Set your goal in Settings."
        }

        switch goal {
        case .loseWeight:
            return "You're doing amazing!"
        case .gainWeight:
            return "You're doing great!"
        case .maintainWeight:
            return "Keep up the good work!"
        }
    }

    func format0(_ v: Double) -> String {
        String(format: "%.0f", v)
    }

    func format1(_ v: Double) -> String {
        if v == floor(v) {
            return String(format: "%.0f", v)
        }
        return String(format: "%.1f", v)
    }
}
