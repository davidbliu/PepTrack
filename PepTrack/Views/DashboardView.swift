//
//  DashboardView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var nutritionData: NutritionData
    @EnvironmentObject var viewModel: AuthViewModel

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("onboardingData") private var onboardingDataJSON: String = ""

    private enum ActiveSheet: Identifiable {
        case enterMeal
        case settings
        var id: Int { hashValue }
    }

    @State private var activeSheet: ActiveSheet? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerSection
                    actionButtons
                    widgetsFromOnboardingSection
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)

            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .settings
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
        }
        .task {
            await nutritionData.loadDailyTotalsForCurrentUser()
            await nutritionData.loadHistoryForCurrentUser()
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .enterMeal:
                EnterMealDataView()
                    .environmentObject(nutritionData)
            case .settings:
                AppSettingsView()
                    .environmentObject(nutritionData)
            }
        }
    }
}

private extension DashboardView {

    var onboardingData: OnboardingData? {
        guard !onboardingDataJSON.isEmpty else { return nil }
        guard let data = onboardingDataJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(OnboardingData.self, from: data)
    }

    enum WidgetType: String, Hashable {
        case calories = "Calories"
        case protein = "Protein"
        case hydration = "Hydration"
        case macros = "Macros"
        case micros = "Micros"
    }

    func widgetsToShow(from onboarding: OnboardingData?) -> [WidgetType] {
        guard let onboarding else { return [.macros, .hydration, .micros] }

        var widgets: [WidgetType] = onboarding.metrics.compactMap { pref in
            switch pref {
            case .calories: return .calories
            case .protein: return .protein
            case .hydration: return .hydration
            case .macros: return .macros
            case .micros: return .micros
            }
        }

        if widgets.isEmpty { widgets = [.macros] }

        switch onboarding.goal {
        case .gainWeight:
            widgets.sort {
                if $0 == .protein { return true }
                if $1 == .protein { return false }
                if $0 == .calories { return true }
                if $1 == .calories { return false }
                return $0.rawValue < $1.rawValue
            }
        case .loseWeight:
            widgets.sort {
                if $0 == .calories { return true }
                if $1 == .calories { return false }
                if $0 == .protein { return true }
                if $1 == .protein { return false }
                return $0.rawValue < $1.rawValue
            }
        case .maintainWeight:
            widgets.sort { $0.rawValue < $1.rawValue }
        }

        return widgets
    }
}

private extension DashboardView {

    var headerSection: some View {
        let name = viewModel.currentUser?.fullname ?? "User"

        return VStack(alignment: .leading, spacing: 6) {
            Text("Welcome, \(name)!")
                .font(.title2)
                .fontWeight(.semibold)

            if let onboardingData {
                Text("Goal: \(onboardingData.goal.rawValue)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Ready to log your next meal?")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                activeSheet = .enterMeal
            } label: {
                dashboardActionCard(
                    title: "Enter meal data",
                    subtitle: "Search, history, add"
                )
            }
            .buttonStyle(.plain)

            NavigationLink {
                Text("Progress View (TODO)")
            } label: {
                dashboardActionCard(
                    title: "Track your progress",
                    subtitle: "See trends over time"
                )
            }

            NavigationLink {
                Text("Recommendations View (TODO)")
            } label: {
                dashboardActionCard(
                    title: "Your recommendations",
                    subtitle: "Personalized suggestions"
                )
            }
        }
    }

    var widgetsFromOnboardingSection: some View {
        let widgets = widgetsToShow(from: onboardingData)
        let showsMacros = widgets.contains(.macros)

        let filtered: [WidgetType] = {
            if showsMacros {
                return widgets.filter { $0 != .calories && $0 != .protein }
            } else {
                return widgets
            }
        }()

        return VStack(alignment: .leading, spacing: 10) {
            Text("Your dashboard widgets")
                .font(.headline)

            VStack(spacing: 12) {
                ForEach(filtered, id: \.self) { w in
                    widgetView(for: w)
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    func widgetView(for widget: WidgetType) -> some View {
        switch widget {
        case .macros:
            DashboardMacroRingsCard(nutritionData: nutritionData)

        case .calories:
            let current = nutritionData.calories
            let goal = nutritionData.calorieGoal
            let p = min(max(current / max(goal, 1), 0), 1)

            DashboardRingRow(
                ringTitle: "Cal",
                title: "Calories",
                subtitle: "Daily intake",
                valueText: "\(String(format: "%.0f", current)) / \(String(format: "%.0f", goal)) kcal",
                progress: p
            )

        case .protein:
            let current = nutritionData.protein
            let goal = nutritionData.proteinGoal
            let p = min(max(current / max(goal, 1), 0), 1)

            DashboardRingRow(
                ringTitle: "Pro",
                title: "Protein",
                subtitle: "Daily intake",
                valueText: "\(String(format: "%.0f", current)) / \(String(format: "%.0f", goal)) g",
                progress: p
            )

        case .hydration:
            DashboardRingRow(
                ringTitle: "Hyd",
                title: "Hydration",
                subtitle: "Coming soon",
                valueText: "Coming soon",
                progress: nil
            )

        case .micros:
            DashboardRingRow(
                ringTitle: "Mic",
                title: "Micros",
                subtitle: "Coming soon",
                valueText: "Coming soon",
                progress: nil
            )
        }
    }

    func dashboardActionCard(title: String, subtitle: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
