//
//  GoalsSummary.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// Compact summary view for displaying goals
struct NutritionGoalsSummary: View {
    @ObservedObject var nutritionData: NutritionData

    var body: some View {
        VStack(spacing: 8) {
            GoalPill(
                title: "Cal",
                current: nutritionData.calories,
                goal: nutritionData.calorieGoal,
                color: Color.orange
            )
            HStack(spacing: 12) {
                GoalPill(
                    title: "Carbs",
                    current: nutritionData.carbohydrates,
                    goal: nutritionData.carbGoal,
                    color: Color.blue
                )

                GoalPill(
                    title: "Fat",
                    current: nutritionData.fat,
                    goal: nutritionData.fatGoal,
                    color: Color.yellow
                )

                GoalPill(
                    title: "Protein",
                    current: nutritionData.protein,
                    goal: nutritionData.proteinGoal,
                    color: Color.green
                )
            }
        }
        .padding(.vertical, 8)
    }
}

struct GoalsSummaryCard: View {
    @ObservedObject var nutritionData: NutritionData
    let onboardingData: OnboardingData?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Goals summary")
                .font(.headline)

            HStack(alignment: .top) {
                Text("Goal")
                    .foregroundStyle(.secondary)
                Spacer()
                Text(onboardingData?.goal.rawValue ?? "—")
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.trailing)
            }

            if let weightSummary = weightSummaryText {
                Divider()
                HStack(alignment: .top) {
                    Text("Weight")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(weightSummary)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.trailing)
                }
            }

            Divider()

            HStack(alignment: .top) {
                Text("Targets")
                    .foregroundStyle(.secondary)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(format0(nutritionData.calorieGoal)) kcal")
                    Text(
                        "P \(format0(nutritionData.proteinGoal))  " +
                            "C \(format0(nutritionData.carbGoal))  " +
                            "F \(format0(nutritionData.fatGoal))"
                    )
                }
                .fontWeight(.semibold)
                .multilineTextAlignment(.trailing)
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var weightSummaryText: String? {
        guard let onboardingData else { return nil }

        let current = onboardingData.currentWeight
        let goal = onboardingData.goalWeight
        if current == nil && goal == nil { return nil }

        let unit = (onboardingData.weightUnit ?? .lb).displayName

        if let current, let goal {
            return "\(format1(current)) → \(format1(goal)) \(unit)"
        }
        if let current {
            return "\(format1(current)) \(unit)"
        }
        if let goal {
            return "Goal: \(format1(goal)) \(unit)"
        }
        return nil
    }

    private func format0(_ v: Double) -> String {
        String(format: "%.0f", v)
    }

    private func format1(_ v: Double) -> String {
        if v == floor(v) {
            return String(format: "%.0f", v)
        }
        return String(format: "%.1f", v)
    }
}
