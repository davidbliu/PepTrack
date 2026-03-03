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

    @State private var showResetTodayTotalsAlert = false

    @State private var showResetMacroCelebrationsAlert = false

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

                Section("Debug") {
                    Button(role: .destructive) {
                        showResetTodayTotalsAlert = true
                    } label: {
                        Label("Reset today’s food totals", systemImage: "arrow.counterclockwise")
                    }

                    Button(role: .destructive) {
                        showResetMacroCelebrationsAlert = true
                    } label: {
                        Label("Reset today’s celebration popups", systemImage: "party.popper.fill")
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

            .alert("Reset today’s totals?", isPresented: $showResetTodayTotalsAlert) {
                Button("Reset", role: .destructive) {
                    // Saves zeros to Firestore too, so the reset “sticks” for testing
                    nutritionData.resetTodayTotals(saveToFirestore: true)
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will set today’s calories, carbs, fat, and protein back to 0.")
            }

            .alert("Reset today’s celebrations?", isPresented: $showResetMacroCelebrationsAlert) {
                Button("Reset", role: .destructive) {
                    resetMacroCelebrationsForToday()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will let the macro and “all targets completed” popups show again today for testing.")
            }
        }
    }
}

private extension AppSettingsView {

    func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    var celebrationResetKey: String {
        "macroCelebrations.lastReset.\(uid ?? "unknown")"
    }

    func celebratedSetKey(for date: String) -> String {
        "macroCelebrations.celebrated.\(uid ?? "unknown").\(date)"
    }

    func allTargetsCelebratedKey(for date: String) -> String {
        "macroCelebrations.allTargets.\(uid ?? "unknown").\(date)"
    }

    func resetMacroCelebrationsForToday() {
        let defaults = UserDefaults.standard
        let today = todayKey()

        defaults.set(today, forKey: celebrationResetKey)

        defaults.set([], forKey: celebratedSetKey(for: today))

        defaults.set(false, forKey: allTargetsCelebratedKey(for: today))
    }
}
