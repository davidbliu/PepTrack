//
//  MealsDetailView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// Meal Detail View
struct MealDetailView: View {
    let meal: Meal
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    @State private var showingLoggedAlert = false
    @State private var showingDeleteAlert = false
    @State private var showingEditView = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Nutrition Summary
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Meal Nutrition")
                            .font(.headline)
                        
                        HStack(spacing: 16) {
                            NutritionBadge(label: "Cal", value: meal.totalCalories, color: .orange)
                            NutritionBadge(label: "Protein", value: meal.totalProtein, unit: "g", color: .green)
                            NutritionBadge(label: "Carbs", value: meal.totalCarbs, unit: "g", color: .blue)
                            NutritionBadge(label: "Fat", value: meal.totalFat, unit: "g", color: .yellow)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Action Buttons
                    VStack(spacing: 12) {
                        // Log Meal Button
                        Button(action: {
                            logMeal()
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Log This Meal")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(10)
                        }
                        
                        // Edit and Delete Buttons
                        HStack(spacing: 12) {
                            Button(action: {
                                showingEditView = true
                            }) {
                                HStack {
                                    Image(systemName: "pencil")
                                    Text("Edit")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.orange)
                                .cornerRadius(10)
                            }
                            
                            Button(action: {
                                showingDeleteAlert = true
                            }) {
                                HStack {
                                    Image(systemName: "trash")
                                    Text("Delete")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .cornerRadius(10)
                            }
                        }
                    }
                    
                    // Foods in Meal
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Foods in Meal")
                            .font(.headline)
                        
                        ForEach(meal.foodsWithServings) { item in
                            HStack {
                                Text("• \(item.food.description ?? "Unknown")")
                                    .font(.body)
                                Spacer()
                                Text("\(String(format: "%.1f", item.servings))x")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color(.systemGray5))
                                    .cornerRadius(6)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle(meal.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Meal Logged!", isPresented: $showingLoggedAlert) {
                Button("OK", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("Nutrition has been added to your tracker.")
            }
            .alert("Delete Meal?", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deleteMeal()
                }
            } message: {
                Text("Are you sure you want to delete '\(meal.name)'? This action cannot be undone.")
            }
            .sheet(isPresented: $showingEditView) {
                EditMealView(meal: meal, nutritionData: nutritionData)
            }
        }
    }
    
    private func logMeal() {
        // Log each food in the meal with its servings
        for item in meal.foodsWithServings {
            logFood(item.food, servings: item.servings)
        }
        showingLoggedAlert = true
    }
    
    private func deleteMeal() {
        nutritionData.deleteMeal(meal)
        dismiss()
    }
    
    private func logFood(_ food: Food, servings: Double) {
        guard let nutrients = food.foodNutrients else { return }
        
        let uniqueNutrients = Dictionary(grouping: nutrients, by: { $0.name ?? "Unknown" })
            .compactMap { $0.value.first }
        
        var caloriesAdded = false
        var carbsAdded = false
        var fatAdded = false
        var proteinAdded = false
        
        for nutrient in uniqueNutrients {
            guard let amount = nutrient.amount,
                  let name = nutrient.name?.lowercased() else { continue }
            
            let unit = nutrient.unitName?.uppercased() ?? ""
            
            if !caloriesAdded && (name.contains("energy") || name.contains("calories")) {
                if unit.contains("KJ") {
                    nutritionData.calories += (amount / 4.184) * servings
                } else {
                    nutritionData.calories += amount * servings
                }
                caloriesAdded = true
            } else if !carbsAdded && name.contains("carbohydrate") {
                if unit.contains("MG") {
                    nutritionData.carbohydrates += (amount / 1000.0) * servings
                } else {
                    nutritionData.carbohydrates += amount * servings
                }
                carbsAdded = true
            } else if !fatAdded && (name.contains("total lipid") || name.contains("fat")) {
                if unit.contains("MG") {
                    nutritionData.fat += (amount / 1000.0) * servings
                } else {
                    nutritionData.fat += amount * servings
                }
                fatAdded = true
            } else if !proteinAdded && name.contains("protein") {
                if unit.contains("MG") {
                    nutritionData.protein += (amount / 1000.0) * servings
                } else {
                    nutritionData.protein += amount * servings
                }
                proteinAdded = true
            }
        }
        
        nutritionData.addToHistory(food: food)
    }
}

// Edit Meal View
struct EditMealView: View {
    let meal: Meal
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    
    @State private var mealName: String
    @State private var selectedFoods: [FoodWithServings]
    @State private var showingFoodSearch = false
    
    init(meal: Meal, nutritionData: NutritionData) {
        self.meal = meal
        self.nutritionData = nutritionData
        _mealName = State(initialValue: meal.name)
        _selectedFoods = State(initialValue: meal.foodsWithServings)
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Meal Name
                TextField("Meal Name", text: $mealName)
                    .textFieldStyle(.roundedBorder)
                    .padding()
                
                // Foods List
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Foods in Meal")
                            .font(.headline)
                        Spacer()
                        Button(action: {
                            showingFoodSearch = true
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Add Food")
                            }
                            .font(.subheadline)
                            .foregroundColor(.blue)
                        }
                    }
                    .padding(.horizontal)
                    
                    if selectedFoods.isEmpty {
                        Text("No foods added yet")
                            .foregroundColor(.secondary)
                            .italic()
                            .padding()
                    } else {
                        List {
                            ForEach(selectedFoods) { item in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(item.food.description ?? "Unknown")
                                            .font(.body)
                                        Text("\(String(format: "%.1f", item.servings)) servings")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    
                                    // Red minus button
                                    Button(action: {
                                        if let index = selectedFoods.firstIndex(where: { $0.id == item.id }) {
                                            selectedFoods.remove(at: index)
                                        }
                                    }) {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundColor(.red)
                                            .font(.title2)
                                    }
                                    .buttonStyle(.borderless)
                                }
                            }
                        }
                    }
                }
                
                Spacer()
            }
            .navigationTitle("Edit Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveMeal()
                    }
                    .disabled(mealName.trimmingCharacters(in: .whitespaces).isEmpty || selectedFoods.isEmpty)
                }
            }
            .sheet(isPresented: $showingFoodSearch) {
                SearchView(
                    nutritionData: nutritionData,
                    selectedFoods: $selectedFoods,
                    isForMeal: true
                )
            }
        }
    }
    
    private func saveMeal() {
        // Update the existing meal
        nutritionData.updateMeal(
            meal,
            newName: mealName.trimmingCharacters(in: .whitespaces),
            newFoods: selectedFoods
        )
        dismiss()
    }
}
