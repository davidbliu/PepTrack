//
//  SearchView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// Search View popup window for food search
struct SearchView: View {
    @ObservedObject var nutritionData: NutritionData
    @Binding var selectedFoods: [FoodWithServings]
    var isForMeal: Bool = false
    @Environment(\.dismiss) var dismiss
    
    @State private var fdcId: String = ""
    @State private var foodsList: [Food] = []
    @State private var errorMessage: String?
    @State private var isLoading = false
    @State private var selectedFood: Food?
    @State private var debounceTimer: AnyCancellable?
    @State private var selectedTab = 0 // 0 for USDA, 1 for Custom
    @State private var selectedCustomFood: CustomFood?
    
    // @Anthony. When Firebase Database is setup, lets store this in there instead so it's more secure
    let apiKey = "tdfxlUFDJIHrDDIe4ay0jCL6jurwB5bFoo4yLGiT"
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tab Picker - only show for meals
                if isForMeal {
                    Picker("Source", selection: $selectedTab) {
                        Text("Standard Foods").tag(0)
                        Text("My Custom Foods").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding()
                }
                
                if selectedTab == 0 {
                    apiFoodsTab
                } else {
                    customFoodsTab
                }
            }
            .navigationTitle(isForMeal ? "Add to Meal" : "Search Foods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $selectedFood) { food in
                // Need different cases for meals and regular search
                if isForMeal {
                    // For meals
                    FoodDetailViewForMeal(
                        food: food,
                        selectedFoods: $selectedFoods
                    )
                } else {
                    // For tracker
                    FoodDetailView(
                        food: food,
                        nutritionData: nutritionData
                    )
                }
            }
            .sheet(item: $selectedCustomFood) { customFood in
                CustomFoodAddToMealView(
                    customFood: customFood,
                    selectedFoods: $selectedFoods
                )
            }
        }
    }
    
    // Non custom foods search
    var apiFoodsTab: some View {
        VStack(spacing: 16) {
            TextField("Enter food name", text: $fdcId)
                .textFieldStyle(.roundedBorder)
                .padding()
    #if os(iOS)
                .keyboardType(.default)
    #endif
                .onChange(of: fdcId) { oldValue, newValue in
                    debounceTimer?.cancel()
                    
                    if newValue.trimmingCharacters(in: .whitespaces).isEmpty {
                        foodsList = []
                        errorMessage = nil
                        return
                    }
                    
                    debounceTimer = Just(newValue)
                        .delay(for: .milliseconds(300), scheduler: RunLoop.main)
                        .sink { _ in
                            Task {
                                await fetchFoods()
                            }
                        }
                }
            
            if isLoading {
                ProgressView()
            }
            
            if let errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
            }
            
            // Show history when search is empty, results otherwise
            if fdcId.trimmingCharacters(in: .whitespaces).isEmpty {
                // History section
                if nutritionData.foodHistory.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "clock")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("No History Yet")
                            .font(.title2)
                            .fontWeight(.semibold)
                        Text("Foods you log will appear here")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Recent")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)

                        let dedupedHistory: [LoggedFood] = {
                            var seen = Set<Int>()
                            return nutritionData.foodHistory.filter { entry in
                                let id = entry.food.fdcId ?? 0
                                return seen.insert(id).inserted
                            }
                        }()

                        List(dedupedHistory) { loggedFood in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(loggedFood.food.description ?? "Unknown Food")
                                        .font(.body)
                                        .fontWeight(.medium)
                                    
                                    Text(formatDate(loggedFood.timestamp))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                Button(action: {
                                    relogFood(loggedFood.food)
                                }) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.blue)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            } else {
                List(foodsList, id: \.fdcId) { food in
                    Button {
                        selectedFood = food
                    } label: {
                        HStack {
                            Text(food.description ?? "")
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "info.circle")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
        }
    }
    
    // Tab for all custom made foods
    var customFoodsTab: some View {
        Group {
            if nutritionData.customFoods.isEmpty { // Empty case
                VStack(spacing: 20) {
                    Image(systemName: "fork.knife")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("No custom foods yet")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    Text("Go to 'My Foods & Meals' to create custom foods")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .frame(maxHeight: .infinity)
            } else { // Not empty case
                List(nutritionData.customFoods) { food in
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
    
    // Show the foods that appear in the API call
    private func fetchFoods() async {
        isLoading = true
        errorMessage = nil
        foodsList = []
        
        do {
            let foods = try await searchFoods(query: fdcId, apiKey: apiKey)
            
            // Filter for unique food names (case-insensitive). There was an issue where the same food would appear multiple times
            var seenDescriptions = Set<String>()
            let uniqueFoods = foods.filter { food in
                guard let description = food.description?.lowercased() else { return false }
                if seenDescriptions.contains(description) {
                    return false
                } else {
                    seenDescriptions.insert(description)
                    return true
                }
            }
            
            // Only display 10 foods at a time (we can change this) As of 02/11 I removed the limit -Patryck
            let firstFiveFoods = Array(uniqueFoods/*.prefix(10)*/)
            
            if !firstFiveFoods.isEmpty {
                foodsList = firstFiveFoods
            } else {
                errorMessage = "No food found for \(fdcId)"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private func relogFood(_ food: Food) {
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
                    nutritionData.calories += amount / 4.184
                } else {
                    nutritionData.calories += amount
                }
                caloriesAdded = true
            } else if !carbsAdded && name.contains("carbohydrate") {
                if unit.contains("MG") {
                    nutritionData.carbohydrates += amount / 1000.0
                } else {
                    nutritionData.carbohydrates += amount
                }
                carbsAdded = true
            } else if !fatAdded && (name.contains("total lipid") || name.contains("fat")) {
                if unit.contains("MG") {
                    nutritionData.fat += amount / 1000.0
                } else {
                    nutritionData.fat += amount
                }
                fatAdded = true
            } else if !proteinAdded && name.contains("protein") {
                if unit.contains("MG") {
                    nutritionData.protein += amount / 1000.0
                } else {
                    nutritionData.protein += amount
                }
                proteinAdded = true
            }
        }

        nutritionData.addToHistory(food: food)
    }
}
