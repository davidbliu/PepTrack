//
//  ViewMealsView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// View Meals Tab
struct ViewMealsView: View {
    @ObservedObject var nutritionData: NutritionData
    @State private var selectedMeal: Meal?
    
    var body: some View {
        VStack {
            if nutritionData.meals.isEmpty {
                // Empty state
                VStack(spacing: 16) {
                    Image(systemName: "fork.knife")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("No Meals Yet")
                        .font(.title2)
                        .fontWeight(.semibold)
                    Text("Create a meal to see it here")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(nutritionData.meals) { meal in
                        Button(action: {
                            selectedMeal = meal
                        }) {
                            MealRow(meal: meal)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { indexSet in
                        if let index = indexSet.first {
                            nutritionData.deleteMeal(nutritionData.meals[index])
                        }
                    }
                }
            }
        }
        .sheet(item: $selectedMeal) { meal in
            MealDetailView(meal: meal, nutritionData: nutritionData)
        }
    }
}
