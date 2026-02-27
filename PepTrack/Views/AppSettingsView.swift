//
//  AppSettingsView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import SwiftUI
import FirebaseAuth

struct AppSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AuthViewModel
    @EnvironmentObject var nutritionData: NutritionData

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("onboardingData") private var onboardingDataJSON: String = ""

    private var uid: String? { Auth.auth().currentUser?.uid }

    private var onboardingDataKey: String {
        "onboardingData.\(uid ?? "unknown")"
    }

    private var hasCompletedOnboardingKey: String {
        "hasCompletedOnboarding.\(uid ?? "unknown")"
    }

    private enum ActiveSheet: Identifiable {
        case changeGoals
        var id: Int { hashValue }
    }

    @State private var activeSheet: ActiveSheet? = nil

    var body: some View {
        NavigationStack {
            List {
                Section("Goals") {
                    Button {
                        activeSheet = .changeGoals
                    } label: {
                        Label("Change goals", systemImage: "target")
                    }
                }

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
                        if uid != nil {
                            UserDefaults.standard.set("", forKey: onboardingDataKey)
                            UserDefaults.standard.set(false, forKey: hasCompletedOnboardingKey)
                        }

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
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .changeGoals:
                    ChangeGoalsView()
                        .environmentObject(nutritionData)
                }
            }
        }
    }
}
