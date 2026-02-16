//
//  ManageCustomView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI

struct ManageCustomView: View {
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    @State private var selectedTab = 0
    @State private var showingAddCustomFood = false
    @State private var showingAddMeal = false
    @State private var selectedCustomFood: CustomFood?
    @State private var selectedMeal: Meal?
    @State private var foodToEdit: CustomFood?
    @State private var foodToDelete: CustomFood?
    @State private var showingDeleteFoodAlert = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tab Picker
                Picker("Type", selection: $selectedTab) {
                    Text("Custom Foods").tag(0)
                    Text("Meals").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()
                
                // Content based on selected tab
                if selectedTab == 0 {
                    customFoodsTab
                } else {
                    mealsTab
                }
            }
            .navigationTitle("My Foods & Meals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        if selectedTab == 0 {
                            showingAddCustomFood = true
                        } else {
                            showingAddMeal = true
                        }
                    }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddCustomFood) {
                AddCustomFoodView(nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingAddMeal) {
                CreateMealView(nutritionData: nutritionData)
            }
            .sheet(item: $selectedCustomFood) { food in
                CustomFoodDetailView(
                    food: food,
                    nutritionData: nutritionData,
                    onEdit: {
                        foodToEdit = food
                    },
                    onDelete: {
                        foodToDelete = food
                        showingDeleteFoodAlert = true
                    }
                )
            }
            .sheet(item: $selectedMeal) { meal in
                MealDetailView(meal: meal, nutritionData: nutritionData)
            }
            .sheet(item: $foodToEdit) { food in
                EditCustomFoodView(food: food, nutritionData: nutritionData)
            }
            .alert("Delete Custom Food?", isPresented: $showingDeleteFoodAlert) {
                Button("Cancel", role: .cancel) {
                    foodToDelete = nil
                }
                Button("Delete", role: .destructive) {
                    if let food = foodToDelete {
                        nutritionData.deleteCustomFood(food)
                        selectedCustomFood = nil
                        foodToDelete = nil
                    }
                }
            } message: {
                if let food = foodToDelete {
                    Text("Are you sure you want to delete '\(food.name)'? This action cannot be undone.")
                }
            }
        }
    }
    
    var customFoodsTab: some View {
        Group {
            if nutritionData.customFoods.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "fork.knife")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("No custom foods yet")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    Text("Tap the + button to add your first custom food")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(nutritionData.customFoods) { food in
                        Button {
                            selectedCustomFood = food
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(food.name)
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    
                                    HStack(spacing: 12) {
                                        Label("\(Int(food.calories))", systemImage: "flame.fill")
                                            .font(.caption)
                                            .foregroundColor(.orange)
                                        Label("\(Int(food.protein))g", systemImage: "p.circle.fill")
                                            .font(.caption)
                                            .foregroundColor(.green)
                                        Label("\(Int(food.carbs))g", systemImage: "c.circle.fill")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                        Label("\(Int(food.fat))g", systemImage: "f.circle.fill")
                                            .font(.caption)
                                            .foregroundColor(.yellow)
                                    }
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.gray)
                                    .font(.caption)
                            }
                        }
                    }
                }
            }
        }
    }
    
    var mealsTab: some View {
        Group {
            if nutritionData.meals.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "fork.knife.circle")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("No saved meals yet")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    Text("Tap the + button to create your first meal")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(nutritionData.meals) { meal in
                        Button {
                            selectedMeal = meal
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(meal.name)
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    
                                    HStack(spacing: 12) {
                                        Label("\(Int(meal.totalCalories))", systemImage: "flame.fill")
                                            .font(.caption)
                                            .foregroundColor(.orange)
                                        Label("\(Int(meal.totalProtein))g", systemImage: "p.circle.fill")
                                            .font(.caption)
                                            .foregroundColor(.green)
                                        Label("\(Int(meal.totalCarbs))g", systemImage: "c.circle.fill")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                        Label("\(Int(meal.totalFat))g", systemImage: "f.circle.fill")
                                            .font(.caption)
                                            .foregroundColor(.yellow)
                                    }
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.gray)
                                    .font(.caption)
                            }
                        }
                    }
                }
            }
        }
    }
}
