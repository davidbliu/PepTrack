//
//  MealsView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// Meals View popup window with tabs for creating and viewing meals
struct MealsView: View {
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    @State private var selectedTab = 0
    
    var body: some View {
        NavigationStack {
            TabView(selection: $selectedTab) {
                CreateMealView(nutritionData: nutritionData)
                    .tabItem {
                        Label("Create", systemImage: "plus.circle")
                    }
                    .tag(0)
                
                ViewMealsView(nutritionData: nutritionData)
                    .tabItem {
                        Label("View", systemImage: "list.bullet")
                    }
                    .tag(1)
            }
            .navigationTitle("Meals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
