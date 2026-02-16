//
//  CreateMealView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// Create Meal Tab
struct CreateMealView: View {
    @ObservedObject var nutritionData: NutritionData
    @State private var mealName: String = ""
    @State private var selectedFoods: [FoodWithServings] = []
    @State private var showingFoodSearch = false
    @State private var showingSaveAlert = false
    
    // Calories servings adjusted for potential changes in the API / unit conversion
    var totalCalories: Double {
        selectedFoods.reduce(0) { total, item in
            let uniqueNutrients = Dictionary(grouping: item.food.foodNutrients ?? [], by: { $0.name ?? "Unknown" })
                .compactMap { $0.value.first }
            let calNutrient = uniqueNutrients.first(where: {
                $0.name?.lowercased().contains("energy") ?? false ||
                $0.name?.lowercased().contains("calories") ?? false
            })
            if let amount = calNutrient?.amount {
                let unit = calNutrient?.unitName?.uppercased() ?? ""
                let baseCalories = unit.contains("KJ") ? amount / 4.184 : amount
                return total + (baseCalories * item.servings)
            }
            return total
        }
    }
    
    // Protein servings adjusted for potential changes in the API / unit conversion
    var totalProtein: Double {
        selectedFoods.reduce(0) { total, item in
            let uniqueNutrients = Dictionary(grouping: item.food.foodNutrients ?? [], by: { $0.name ?? "Unknown" })
                .compactMap { $0.value.first }
            let nutrient = uniqueNutrients.first(where: { $0.name?.lowercased().contains("protein") ?? false })
            if let amount = nutrient?.amount {
                let unit = nutrient?.unitName?.uppercased() ?? ""
                let baseAmount = unit.contains("MG") ? amount / 1000.0 : amount
                return total + (baseAmount * item.servings)
            }
            return total
        }
    }
    
    // Carbs servings adjusted for potential changes in the API / unit conversion
    var totalCarbs: Double {
        selectedFoods.reduce(0) { total, item in
            let uniqueNutrients = Dictionary(grouping: item.food.foodNutrients ?? [], by: { $0.name ?? "Unknown" })
                .compactMap { $0.value.first }
            let nutrient = uniqueNutrients.first(where: { $0.name?.lowercased().contains("carbohydrate") ?? false })
            if let amount = nutrient?.amount {
                let unit = nutrient?.unitName?.uppercased() ?? ""
                let baseAmount = unit.contains("MG") ? amount / 1000.0 : amount
                return total + (baseAmount * item.servings)
            }
            return total
        }
    }
    
    // Fat servings adjusted for potential changes in the API / unit conversion
    var totalFat: Double {
        selectedFoods.reduce(0) { total, item in
            let uniqueNutrients = Dictionary(grouping: item.food.foodNutrients ?? [], by: { $0.name ?? "Unknown" })
                .compactMap { $0.value.first }
            let nutrient = uniqueNutrients.first(where: { $0.name?.lowercased().contains("total lipid") ?? false })
            if let amount = nutrient?.amount {
                let unit = nutrient?.unitName?.uppercased() ?? ""
                let baseAmount = unit.contains("MG") ? amount / 1000.0 : amount
                return total + (baseAmount * item.servings)
            }
            return total
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Meal Name Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Meal Name")
                        .font(.headline)
                    TextField("e.g., Breakfast, Lunch", text: $mealName)
                        .textFieldStyle(.roundedBorder)
                }
                .padding(.horizontal)
                
                // Nutrition Summary
                if !selectedFoods.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Meal Nutrition")
                            .font(.headline)
                        
                        HStack(spacing: 16) {
                            NutritionBadge(label: "Cal", value: totalCalories, color: .orange)
                            NutritionBadge(label: "Protein", value: totalProtein, unit: "g", color: .green)
                            NutritionBadge(label: "Carbs", value: totalCarbs, unit: "g", color: .blue)
                            NutritionBadge(label: "Fat", value: totalFat, unit: "g", color: .yellow)
                        }
                    }
                    .padding()
                    .background(Color(".systemGray6"))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                
                // Add Food Button
                Button(action: {
                    showingFoodSearch = true
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Food to Meal")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(10)
                }
                .padding(.horizontal)
                
                // Foods in Meal
                if !selectedFoods.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Foods in Meal (\(selectedFoods.count))")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        ForEach(selectedFoods.indices, id: \.self) { index in
                            VStack(spacing: 8) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(selectedFoods[index].food.description ?? "Unknown")
                                            .font(.body)
                                        Text("\(String(format: "%.1f", selectedFoods[index].servings)) serving\(selectedFoods[index].servings == 1 ? "" : "s")")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Button(action: {
                                        selectedFoods.remove(at: index)
                                    }) {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundColor(.red)
                                    }
                                }
                                
                                // Serving size stepper
                                HStack {
                                    Text("Servings:")
                                        .font(.caption)
                                    Stepper(
                                        value: Binding(
                                            get: { selectedFoods[index].servings },
                                            set: { selectedFoods[index].servings = $0 }
                                        ),
                                        in: 0.5...20,
                                        step: 0.5
                                    ) {
                                        Text("\(String(format: "%.1f", selectedFoods[index].servings))")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                    }
                                }
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            .padding(.horizontal)
                        }
                    }
                }
                
                // Save Meal Button
                if !selectedFoods.isEmpty && !mealName.isEmpty {
                    Button(action: {
                        saveMeal()
                    }) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Save Meal")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .cornerRadius(10)
                    }
                    .padding(.horizontal)
                }
                
                Spacer()
            }
            .padding(.vertical)
        }
        .sheet(isPresented: $showingFoodSearch) {
            SearchView(nutritionData: nutritionData, selectedFoods: $selectedFoods, isForMeal: true)
        }
        .alert("Meal Saved!", isPresented: $showingSaveAlert) {
            Button("OK", role: .cancel) {
                // Clear form
                mealName = ""
                selectedFoods = []
            }
        } message: { // Successfully added to meals
            Text("Your meal has been saved successfully.")
        }
    }
    
    // Saves the meal for later use
    private func saveMeal() {
        let meal = Meal(name: mealName, foodsWithServings: selectedFoods)
        nutritionData.addMeal(meal)
        showingSaveAlert = true
    }
}
