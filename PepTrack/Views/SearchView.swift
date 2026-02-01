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
    @Environment(\.dismiss) var dismiss
    
    @State private var fdcId: String = ""
    @State private var foodsList: [Food] = []
    @State private var errorMessage: String?
    @State private var isLoading = false
    @State private var selectedFood: Food?
    @State private var debounceTimer: AnyCancellable?
    
    // @Anthony. When Firebase Database is setup, lets store this in there instead so it's more secure
    let apiKey = "tdfxlUFDJIHrDDIe4ay0jCL6jurwB5bFoo4yLGiT"
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Text area to seacrh
                TextField("Enter food name", text: $fdcId)
                    .textFieldStyle(.roundedBorder)
                    .padding()
#if os(iOS)
                    .keyboardType(.default)
#endif
                    .onChange(of: fdcId) { oldValue, newValue in
                        debounceTimer?.cancel()
                        
                        // Clear results if search is empty
                        if newValue.trimmingCharacters(in: .whitespaces).isEmpty {
                            foodsList = []
                            errorMessage = nil
                            return
                        }
                        
                        // Don't want to be making API calls all the time. This allows us to only make one every 300 ms
                        debounceTimer = Just(newValue)
                            .delay(for: .milliseconds(300), scheduler: RunLoop.main)
                            .sink { _ in
                                Task {
                                    await fetchFoods()
                                }
                            }
                    }
                
                // Little circle for loading
                if isLoading {
                    ProgressView()
                }
                
                // Error
                if let errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                }
                
                // List foods
                List(foodsList, id: \.fdcId) { food in
                    Button {
                        selectedFood = food
                    } label: {
                        Text(food.description ?? "")
                            .foregroundColor(.blue)
                    }
                }
            }
            .navigationTitle("Search Foods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $selectedFood) { food in
                FoodDetailView(food: food, nutritionData: nutritionData)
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
            
            // Only display 5 foods at a time (we can chage this)
            let firstFiveFoods = Array(uniqueFoods.prefix(5))
            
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
}
