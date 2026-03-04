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
    var startOnUpdateWeight: Bool = false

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
            Group {
                if startOnUpdateWeight {
                    updateWeightRoot
                } else {
                    goalDetailRoot
                }
            }
            .onAppear {
                if let data = onboardingData {
                    editWeightUnit = data.weightUnit ?? .lb
                    editCurrentWeightText = data.currentWeight.map(format1) ?? ""
                    editGoalWeightText = data.goalWeight.map(format1) ?? ""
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

    var goalDetailRoot: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                goalHeroCard

                weightCard

                targetsCard
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Your goal")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Change") { showChangeGoals = true }
            }
        }
        .sheet(isPresented: $showChangeGoals) {
            ChangeGoalsView()
                .environmentObject(nutritionData)
        }
        .sheet(isPresented: $showUpdateWeightSheet) {
            NavigationStack {
                updateWeightForm
            }
        }
    }

    var updateWeightRoot: some View {
        updateWeightForm
            .navigationTitle("Update weight")
            .navigationBarTitleDisplayMode(.inline)
    }

    var goalHeroCard: some View {
        let goalTitle = onboardingData?.goal.rawValue ?? "Goal not set"
        let subtitle = goalSubtitleText

        return VStack(alignment: .center, spacing: 10) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
                .foregroundColor(.accentColor)

            Text(goalTitle)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .padding(.horizontal, 18)
        .cardStyle()
    }

    var weightCard: some View {
        let current = onboardingData?.currentWeight
        let goal = onboardingData?.goalWeight
        let unit = (onboardingData?.weightUnit ?? .lb).displayName

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Weight")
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

            keyValueRow(title: "Current", value: current.map { "\(format1($0)) \(unit)" } ?? "—")
            keyValueRow(title: "Goal", value: goal.map { "\(format1($0)) \(unit)" } ?? "—")

            if let current, let goal {
                Divider().opacity(0.35)

                let remaining = abs(goal - current)
                let directionWord = weightDirectionWord(for: onboardingData?.goal)
                let atGoal = remaining <= 0.01
                let weightTint: Color = atGoal ? .green : .accentColor

                HStack {
                    Text(atGoal ? "Goal reached 🎉" : "\(format1(remaining)) \(unit) \(directionWord)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(weightTint)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(weightTint.opacity(0.16))
                        .clipShape(Capsule())

                    Spacer()

                    if atGoal {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                }

                GeometryReader { geo in
                    let fraction = atGoal ? 1.0 : weightProgressFraction(remaining: remaining)
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.systemBackground).opacity(0.35))
                            .frame(height: 8)

                        Capsule()
                            .fill(weightTint.opacity(0.9))
                            .frame(width: geo.size.width * CGFloat(fraction), height: 8)
                            .animation(.easeInOut(duration: 0.25), value: fraction)
                    }
                }
                .frame(height: 8)
            } else {
                Text("Add your current and goal weight to track progress.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .cardStyle()
    }

    var targetsCard: some View {
        let statusText = metTodayText
        let statusTint = metTodayTint

        return VStack(alignment: .leading, spacing: 16) {
            Text("Targets")
                .font(.headline)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                targetPill(
                    title: "\(format0(nutritionData.calorieGoal)) kcal",
                    systemImage: "flame.fill",
                    tint: .orange,
                    met: caloriesMet
                )

                targetPill(
                    title: "\(format0(nutritionData.proteinGoal)) g",
                    systemImage: "p.circle.fill",
                    tint: .green,
                    met: proteinMet
                )

                targetPill(
                    title: "\(format0(nutritionData.carbGoal)) g",
                    systemImage: "c.circle.fill",
                    tint: .blue,
                    met: carbsMet
                )

                targetPill(
                    title: "\(format0(nutritionData.fatGoal)) g",
                    systemImage: "f.circle.fill",
                    tint: Color.yellow.opacity(0.9),
                    met: fatMet
                )
            }

            Divider().opacity(0.35)

            HStack {
                Text(statusText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(statusTint)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(statusTint.opacity(0.12))
                    .clipShape(Capsule())

                Spacer()

                if metToday.met == metToday.total, metToday.total > 0 {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.systemBackground).opacity(0.35))
                        .frame(height: 8)

                    Capsule()
                        .fill(statusTint.opacity(0.9))
                        .frame(width: geo.size.width * CGFloat(metTodayProgress), height: 8)
                        .animation(.easeInOut(duration: 0.25), value: metTodayProgress)
                }
            }
            .frame(height: 8)
        }
        .padding()
        .cardStyle()
    }

    func keyValueRow(title: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
        }
        .font(.subheadline)
    }

    func targetPill(title: String, systemImage: String, tint: Color, met: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(tint)

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            Spacer(minLength: 0)

            if met {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(tint.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(tint.opacity(0.18), lineWidth: 1)
        )
    }
}

private extension GoalDetailView {

    var caloriesMet: Bool { nutritionData.calories >= max(nutritionData.calorieGoal, 1) }
    var proteinMet: Bool { nutritionData.protein >= max(nutritionData.proteinGoal, 1) }
    var carbsMet: Bool { nutritionData.carbohydrates >= max(nutritionData.carbGoal, 1) }
    var fatMet: Bool { nutritionData.fat >= max(nutritionData.fatGoal, 1) }

    var metToday: (met: Int, total: Int) {
        let total = 4
        var met = 0
        if caloriesMet { met += 1 }
        if proteinMet { met += 1 }
        if carbsMet { met += 1 }
        if fatMet { met += 1 }
        return (met, total)
    }

    var metTodayText: String {
        let m = metToday.met
        let t = metToday.total
        if t > 0, m == t { return "All targets met today 🎉" }
        return "\(m)/\(t) targets met today"
    }

    var metTodayProgress: Double {
        let t = max(metToday.total, 1)
        return Double(metToday.met) / Double(t)
    }

    var metTodayTint: Color {
        let m = metToday.met
        let t = metToday.total
        if t > 0, m == t { return .green }
        if m == 0 { return Color(.secondaryLabel) }
        return .accentColor
    }

    func weightProgressFraction(remaining: Double) -> Double {
        if remaining <= 0.01 { return 1.0 }
        let baseline = 10.0
        let fraction = baseline / (remaining + baseline)
        return min(max(fraction, 0.08), 1.0)
    }

    func weightDirectionWord(for goal: PrimaryGoal?) -> String {
        guard let goal else { return "to go" }
        switch goal {
        case .loseWeight: return "to go"
        case .gainWeight: return "to go"
        case .maintainWeight: return "from target"
        }
    }

    var goalSubtitleText: String {
        guard let goal = onboardingData?.goal else { return "Set your goal in Settings." }
        switch goal {
        case .loseWeight: return "Trust the process."
        case .gainWeight: return "Fuel your body."
        case .maintainWeight: return "Consistency is key."
        }
    }

    func format0(_ v: Double) -> String { String(format: "%.0f", v) }

    func format1(_ v: Double) -> String {
        if v == floor(v) { return String(format: "%.0f", v) }
        return String(format: "%.1f", v)
    }
}

private extension GoalDetailView {

    var updateWeightForm: some View {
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
                Button("Cancel") {
                    if startOnUpdateWeight {
                        dismiss()
                    } else {
                        showUpdateWeightSheet = false
                    }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") { saveWeightEdits() }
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

                if startOnUpdateWeight {
                    dismiss()
                } else {
                    showUpdateWeightSheet = false
                }
            }
        }
    }

    func parseOptionalDouble(_ s: String) -> Double? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed)
    }
}

private extension View {
    func cardStyle() -> some View {
        self
            .background(
                LinearGradient(
                    colors: [
                        Color(.secondarySystemGroupedBackground),
                        Color(.tertiarySystemGroupedBackground)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(.separator).opacity(0.18), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.03), radius: 8, y: 4)
    }
}
