//
//  SignUpApp.swift
//  SignUp
//
//  Created by Lena Frez on 2/1/26.
//

import SwiftUI
import Firebase

//@main
struct SignUpApp: App {
    @StateObject var viewModel = AuthViewModel()
    @StateObject private var nutritionData = NutritionData()

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .environmentObject(nutritionData)
        }
    }
}
