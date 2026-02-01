//
//  PepTrackApp.swift
//  PepTrack
//
//  Created by UCSC on 1/27/26.
//

import SwiftUI

@main
struct PepTrackApp: App {
    @StateObject private var nutritionData = NutritionData()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(nutritionData)
        }
    }
}
