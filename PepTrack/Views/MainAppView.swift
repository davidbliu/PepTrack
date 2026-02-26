//
//  MainAppView.swift
//  PepTrack
//
//  Created by UCSC on 2/15/26.
//
// Patryck and Lauren were conflicting ContentView

import SwiftUI

struct MainAppView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Dashboard")
                }
                .tag(0)

            MainHomeView()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Home")
                }
                .tag(1)
        }
    }
}

private struct MainHomeView: View {
    @EnvironmentObject var nutritionData: NutritionData

    @State private var selectedFood: Food?
    @State private var selectedFoods: [FoodWithServings] = []
    @State private var showingSearch = false
    @State private var showingHistory = false
    @State private var showingManageCustom = false
    @State private var showingProgress = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                NutritionGoalsSummary(nutritionData: nutritionData)
                    .padding(.horizontal)

                VStack(spacing: 20) {
                    Spacer()

                    Button {
                        showingSearch = true
                    } label: {
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .font(.title2)
                            Text("Search Foods")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }

                    Button {
                        showingHistory = true
                    } label: {
                        HStack {
                            Image(systemName: "clock")
                                .font(.title2)
                            Text("History")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }

                    Button {
                        showingManageCustom = true
                    } label: {
                        HStack {
                            Image(systemName: "fork.knife")
                                .font(.title2)
                            Text("My Foods & Meals")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    // Adding button here because IDK where the other one is for graphs on the video
                    Button {
                        showingProgress = true
                    } label: {
                        HStack {
                            Image(systemName: "chart.bar.fill")
                                .font(.title2)
                            Text("Progress")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }

                    Spacer()
                }
                .padding(.horizontal)
            }
            .padding()
            .navigationTitle("PepTrack")
            .sheet(isPresented: $showingSearch) {
                SearchView(nutritionData: nutritionData, selectedFoods: $selectedFoods, isForMeal: false)
            }
            .sheet(isPresented: $showingHistory) {
                HistoryView(nutritionData: nutritionData)
            }
            .sheet(item: $selectedFood) { food in
                FoodDetailView(food: food, nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingManageCustom) {
                ManageCustomView(nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingProgress) {
                ProgressLineGraphs(nutritionData: nutritionData)
            }
        }
    }
}
