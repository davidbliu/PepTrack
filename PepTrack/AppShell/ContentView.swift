//
//  ContentView.swift
//  SignUp
//
//  Created by Lena Frez on 2/1/26.
//
import SwiftUI

struct ContentView: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @EnvironmentObject var nutritionData: NutritionData

    @State private var showSignUp = false

    var body: some View {
        Group {
            if viewModel.userSession == nil {
                if showSignUp {
                    SignUpView(showSignUp: $showSignUp)
                } else {
                    LogInView(showSignUp: $showSignUp)
                }
            } else if viewModel.currentUser == nil {
                ProgressView()
            } else {
                let completed = viewModel.currentUser?.hasCompletedOnboarding ?? false
                if completed {
                    MainAppView()
                        .task {
                            await nutritionData.loadHistoryForCurrentUser()
                        }
                } else {
                    OnboardingFlowView()
                }
            }
        }
    }
}
