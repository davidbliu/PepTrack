//
//  AppSettingsView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import SwiftUI

struct AppSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AuthViewModel
    @EnvironmentObject var nutritionData: NutritionData

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("onboardingData") private var onboardingDataJSON: String = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    Button(role: .destructive) {
                        // Clear local state so it doesn't "bleed" into the next user session
                        nutritionData.reset(saveToFirestore: false)
                        nutritionData.clearHistory()

                        dismiss()
                        viewModel.signOut()
                    } label: {
                        Label("Log out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }

                Section("Onboarding") {
                    Button(role: .destructive) {
                        onboardingDataJSON = ""
                        hasCompletedOnboarding = false
                        dismiss()
                        
                        Task {
                            await viewModel.resetOnboardingCompleted()
                        }
                    } label: {
                        Label("Reset onboarding questions", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
