//
//  CustomFoodAddToMealView.swift
//  PepTrack
//
//  Created by UCSC on 2/11/26.
//

import SwiftUI
import Combine

// View for adding custom foods to meals
struct CustomFoodAddToMealView: View {
    let customFood: CustomFood
    @Binding var selectedFoods: [FoodWithServings]
    @Environment(\.dismiss) var dismiss
    
    @State private var servingAmount: Double = 1.0
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Food Name
                    Text(customFood.name)
                        .font(.title)
                        .bold()
                    
                    Text("Custom Food")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    // Nutrition Summary
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Nutrition (per serving)")
                            .font(.headline)
                        
                        HStack(spacing: 16) {
                            NutritionBadge(label: "Cal", value: customFood.calories, color: .orange)
                            NutritionBadge(label: "Protein", value: customFood.protein, unit: "g", color: .green)
                            NutritionBadge(label: "Carbs", value: customFood.carbs, unit: "g", color: .blue)
                            NutritionBadge(label: "Fat", value: customFood.fat, unit: "g", color: .yellow)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Serving selection
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How many servings?")
                            .font(.headline)
                        
                        Text("\(servingAmount, specifier: "%.1f") servings")
                            .font(.title2)
                            .bold()
                        
                        Slider(
                            value: $servingAmount,
                            in: 0.5...10,
                            step: 0.5
                        )
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    
                    // Add to Meal button
                    Button(action: {
                        addToMeal()
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add to Meal")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(10)
                    }
                }
                .padding()
            }
            .navigationTitle("Add Custom Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // Add a food to the meal
    private func addToMeal() {
        // Convert CustomFood to Food and add to meal
        let food = customFood.toFood()
        let foodWithServings = FoodWithServings(food: food, servings: servingAmount)
        selectedFoods.append(foodWithServings)
        dismiss()
    }
}
