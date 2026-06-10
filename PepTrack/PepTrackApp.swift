//
//  PepTrackApp.swift
//  PepTrack
//
//  Created by UCSC on 1/27/26.
//

import Firebase
import SwiftUI

@main
struct PepTrackApp: App {
    @StateObject private var nutritionData = NutritionData()
    @StateObject var viewModel = AuthViewModel()
    @StateObject private var xpManager = XPManager()

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(nutritionData)
                .environmentObject(viewModel)
                .environmentObject(xpManager)
        }
    }
}
