//
//  MainAppView.swift
//  PepTrack
//
//  Created by UCSC on 2/15/26.
//

import SwiftUI

struct MainAppView: View {
    @EnvironmentObject private var nutritionData: NutritionData
    @EnvironmentObject private var viewModel: AuthViewModel
    @EnvironmentObject private var xpManager: XPManager

    @State private var selectedTab = 0
    @State private var showingLogSheet = false

    // Passed through to DashboardView sheets
    @State private var showingSearch = false
    @State private var showingWaterTracker = false
    @State private var showingManageCustom = false
    @State private var showingTodaysLog = false
    @State private var showingProgress = false
    @State private var showingHistory = false

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                DashboardView(
                    externalShowSearch: $showingSearch,
                    externalShowWater: $showingWaterTracker,
                    externalShowManageCustom: $showingManageCustom,
                    externalShowTodaysLog: $showingTodaysLog,
                    externalShowProgress: $showingProgress,
                    externalShowHistory: $showingHistory
                )
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)

                // Actions tab
                Color.clear
                    .tabItem {
                        Label("Actions", systemImage: "square.grid.2x2")
                    }
                    .tag(1)

                ProfileTabView()
                    .tabItem {
                        Label("Profile", systemImage: "person.fill")
                    }
                    .tag(2)
            }
            .onChange(of: selectedTab) { _, newTab in
                if newTab == 1 {
                    selectedTab = 0
                    showingLogSheet = true
                }
            }


        }
        .sheet(isPresented: $showingLogSheet) {
            LogActionSheet(
                onSearchFoods: { showingSearch = true },
                onLogWater: { showingWaterTracker = true },
                onMyFoods: { showingManageCustom = true },
                onTodaysLog: { showingTodaysLog = true },
                onProgress: { showingProgress = true },
                onHistory: { showingHistory = true }
            )
        }
        .task {
            await nutritionData.loadHistoryForCurrentUser()
        }
    }
}
