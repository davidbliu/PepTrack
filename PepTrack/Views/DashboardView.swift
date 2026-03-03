//
//  DashboardView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import SwiftUI
import FirebaseAuth

struct DashboardView: View {
    @EnvironmentObject var nutritionData: NutritionData
    @EnvironmentObject var viewModel: AuthViewModel

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("onboardingData") private var onboardingDataJSON: String = ""

    private enum ActiveSheet: Identifiable {
        case enterMeal
        case settings
        case changeGoals

        var id: Int { hashValue }
    }

    @State private var activeSheet: ActiveSheet? = nil
    
    // Required for Patrycks Search functionality
    @State private var selectedFood: Food?
    @State private var selectedFoods: [FoodWithServings] = []
    @State private var showingSearch = false
    @State private var showingManageCustom = false
    @State private var showingProgress = false

    private var uid: String? { Auth.auth().currentUser?.uid }

    private var onboardingDataKey: String {
        "onboardingData.\(uid ?? "unknown")"
    }

    private var perUserOnboardingDataJSON: String {
        UserDefaults.standard.string(forKey: onboardingDataKey) ?? ""
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerSection
                    statusHeader
                    todayCard
                    goalsSection
                    actionButtons  // Patryck's buttons
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .settings
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.headline)
                    }
                }
            }
        }
        .task {
            await nutritionData.loadDailyTotalsForCurrentUser()
            await nutritionData.loadHistoryForCurrentUser()
            await MainActor.run {
                nutritionData.evaluateGoalAchievementPromptFromOnboardingCache()
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .enterMeal:
                EnterMealDataView()
                    .environmentObject(nutritionData)

            case .settings:
                AppSettingsView()
                    .environmentObject(nutritionData)

            case .changeGoals:
                ChangeGoalsView()
                    .environmentObject(nutritionData)
            }
        }
        .sheet(isPresented: $showingSearch) {
            SearchView(nutritionData: nutritionData, selectedFoods: $selectedFoods, isForMeal: false)
        }
        .sheet(item: $selectedFood) { food in
            FoodDetailView(food: food, nutritionData: nutritionData)
        }
        .sheet(isPresented: $showingManageCustom) {
            ManageCustomView(nutritionData: nutritionData)
        }
        .sheet(isPresented: $showingProgress) {
            ProgressLineGraphs(nutritionData: nutritionData)
        }
        .alert("You reached your goal! 🎉", isPresented: $nutritionData.shouldPromptForNewGoal) {
            
            Button("Change goals") {
                nutritionData.acknowledgeGoalAchievementPrompt()
                activeSheet = .changeGoals
            }
            Button("Update weights") {
                nutritionData.acknowledgeGoalAchievementPrompt()
                activeSheet = .changeGoals
            }

            Button("Not now", role: .cancel) {
                nutritionData.acknowledgeGoalAchievementPrompt()
            }
        } message: {
            Text("Do you want to change your goal or update your goal weight?")
        }
    }
}

private extension DashboardView {
    var onboardingData: OnboardingData? {
        guard !perUserOnboardingDataJSON.isEmpty else { return nil }
        guard let data = perUserOnboardingDataJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(OnboardingData.self, from: data)
    }

    var selectedDashboardMetrics: Set<MetricPreference> {
        let metrics = onboardingData?.metrics ?? []
        if metrics.isEmpty {
            return [.calories, .protein, .carbs, .fat]
        }
        return metrics
    }

    func shows(_ metric: MetricPreference) -> Bool {
        selectedDashboardMetrics.contains(metric)
    }
}

private extension DashboardView {
    var headerSection: some View {
        let name = viewModel.currentUser?.fullname ?? "User"

        return VStack(alignment: .leading, spacing: 6) {
            Text("Welcome, \(name)!")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Goal: \(onboardingData?.goal.rawValue ?? "—")")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    var statusHeader: some View {
        VStack(alignment: .leading, spacing: 12) {

            Text("Today’s goals")
                .font(.headline)

            VStack(spacing: 10) {
                if shows(.calories) {
                    statusRow(
                        systemImage: "flame.fill",
                        tint: .orange,
                        label: "Calories",
                        current: nutritionData.calories,
                        goal: nutritionData.calorieGoal
                    )
                }

                if shows(.protein) {
                    statusRow(
                        systemImage: "p.circle.fill",
                        tint: .green,
                        label: "Protein",
                        current: nutritionData.protein,
                        goal: nutritionData.proteinGoal
                    )
                }

                if shows(.carbs) {
                    statusRow(
                        systemImage: "c.circle.fill",
                        tint: .blue,
                        label: "Carbs",
                        current: nutritionData.carbohydrates,
                        goal: nutritionData.carbGoal
                    )
                }

                if shows(.fat) {
                    statusRow(
                        systemImage: "f.circle.fill",
                        tint: .yellow,
                        label: "Fat",
                        current: nutritionData.fat,
                        goal: nutritionData.fatGoal
                    )
                }
            }
        }
        .padding()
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
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    var todayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today")
                    .font(.headline)

                Spacer()

                if shows(.calories) {
                    Text("\(format0(nutritionData.calories)) / \(format0(nutritionData.calorieGoal)) kcal")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if shows(.calories) {
                ProgressView(value: caloriesProgress)
                    .tint(Color.orange)
            }

            if shows(.calories) && (shows(.protein) || shows(.carbs) || shows(.fat)) {
                Divider()
            }

            if shows(.protein) {
                macroProgressRow(
                    title: "Protein",
                    value: nutritionData.protein,
                    goal: nutritionData.proteinGoal,
                    tint: Color.green,
                    unit: "g"
                )
            }

            if shows(.carbs) {
                macroProgressRow(
                    title: "Carbs",
                    value: nutritionData.carbohydrates,
                    goal: nutritionData.carbGoal,
                    tint: Color.blue,
                    unit: "g"
                )
            }

            if shows(.fat) {
                macroProgressRow(
                    title: "Fat",
                    value: nutritionData.fat,
                    goal: nutritionData.fatGoal,
                    tint: Color.yellow,
                    unit: "g"
                )
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    var goalsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Goals")
                .font(.headline)
                .foregroundStyle(.secondary)

            NavigationLink {
                GoalDetailView()
                    .environmentObject(nutritionData)
            } label: {
                GoalOverviewCard(
                    nutritionData: nutritionData,
                    onboardingData: onboardingData
                )
            }
            .buttonStyle(.plain)
        }
    }
}

private extension DashboardView {
    
    func statusRow(
        systemImage: String,
        tint: Color,
        label: String,
        current: Double,
        goal: Double
    ) -> some View {
        
        let safeGoal = max(goal, 1)
        let percent = Int((current / safeGoal * 100).rounded())
        
        let message: String
        if percent >= 100 {
            message = "\(label) goal met!"
        } else {
            message = "\(percent)% of today’s \(label.lowercased()) goal"
        }
        
        return HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
            
            Text(message)
                .font(.subheadline)
                .fontWeight(.semibold)
            
            Spacer()
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(Color(.tertiarySystemFill))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    var caloriesProgress: Double {
        let safeGoal = max(nutritionData.calorieGoal, 1)
        return min(max(nutritionData.calories / safeGoal, 0), 1)
    }
    
    func macroProgressRow(
        title: String,
        value: Double,
        goal: Double,
        tint: Color,
        unit: String
    ) -> some View {
        let safeGoal = max(goal, 1)
        let p = min(max(value / safeGoal, 0), 1)
        
        return VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Text("\(format0(value)) / \(format0(goal)) \(unit)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            
            ProgressView(value: p)
                .tint(tint)
        }
    }
    
    func format0(_ v: Double) -> String {
        String(format: "%.0f", v)
    }
}

private extension DashboardView {
    var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                showingSearch = true
            } label: {
                HStack {
                    Image(systemName: "magnifyingglass").font(.title2)
                    Text("Search Foods").font(.title3).fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
            }

            Button {
                showingManageCustom = true
            } label: {
                HStack {
                    Image(systemName: "fork.knife").font(.title2)
                    Text("My Foods & Meals").font(.title3).fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.purple)
                .foregroundColor(.white)
                .cornerRadius(12)
            }

            Button {
                showingProgress = true
            } label: {
                HStack {
                    Image(systemName: "chart.bar.fill").font(.title2)
                    Text("Progress").font(.title3).fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.orange)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
        }
    }
}
