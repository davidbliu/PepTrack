//
//  MainAppView.swift
//  PepTrack
//
//  Created by UCSC on 2/15/26.
//

import SwiftUI

struct MainAppView: View {
    @EnvironmentObject private var nutritionData: NutritionData

    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            ProfileTabView()
                .tabItem {
                    Label("Profile", systemImage: "person.fill")
                }
        }
        .task {
            await nutritionData.loadHistoryForCurrentUser()
        }
    }
}
