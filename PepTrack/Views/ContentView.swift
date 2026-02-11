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

    // Controls whether we're on Login or Sign Up when logged out
    @State private var showSignUp = false

    var body: some View {
        Group {
            // 1) Logged out: show Login or Sign Up
            if viewModel.userSession == nil {
                if showSignUp {
                    SignUpView(showSignUp: $showSignUp)   // Sign up screen
                } else {
                    LogInView(showSignUp: $showSignUp)    // Login screen
                }

            // 2) Logged in, but user object not loaded yet
            } else if viewModel.currentUser == nil {
                ProgressView()

            // 3) Logged in + user loaded: onboarding or dashboard
            } else {
                let completed = viewModel.currentUser?.hasCompletedOnboarding ?? false
                if completed {
                    DashboardView()
                        .task {
                            await nutritionData.loadHistoryForCurrentUser()
                        }
                } else {
                    OnboardingFlowView()
                }
            }
        }
        .padding()
    }
}
