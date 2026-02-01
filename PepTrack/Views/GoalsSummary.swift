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
                color: .orange
            )
            HStack(spacing: 12) {
                GoalPill(
                    title: "Carbs",
                    current: nutritionData.carbohydrates,
                    goal: nutritionData.carbGoal,
                    color: .blue
                )
                
                GoalPill(
                    title: "Fat",
                    current: nutritionData.fat,
                    goal: nutritionData.fatGoal,
                    color: .yellow
                )
                
                GoalPill(
                    title: "Protein",
                    current: nutritionData.protein,
                    goal: nutritionData.proteinGoal,
                    color: .green
                )
            }
        }
        .padding(.vertical, 8)
    }
}
