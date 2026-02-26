//
//  PepTrackApp.swift
//  PepTrack
//
//  Created by UCSC on 1/27/26.
//

import SwiftUI
import Firebase

@main
struct PepTrackApp: App {
    @StateObject private var nutritionData = NutritionData()
    @StateObject var viewModel = AuthViewModel()
    
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            // ProgressPage(nutritionData: nutritionData)
            // ProgressLineGraphs(nutritionData: nutritionData)
            ContentView()
                .environmentObject(nutritionData)
                .environmentObject(viewModel)
        }
    }
}
