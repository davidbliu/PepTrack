//
//  ProfileTabView.swift
//  PepTrack
//
//  Created by lauren liu on 3/2/26.
//

import SwiftUI
import FirebaseAuth

struct ProfileTabView: View {

    @EnvironmentObject private var viewModel: AuthViewModel
    @EnvironmentObject private var nutritionData: NutritionData

    @State private var showingGoalDetail = false
    @State private var showingChangeGoals = false
    @State private var showingEditName = false
    @State private var showResetTotalsAlert = false
    @State private var showResetCelebrationsAlert = false
    @State private var showResetOnboardingAlert = false
    @State private var showRandomizeDailyTasksAlert = false

    private var uid: String? { Auth.auth().currentUser?.uid }

    private var onboardingDataKey: String {
        "onboardingData.\(uid ?? "unknown")"
    }

    private var onboardingData: OnboardingData? {
        guard let raw = UserDefaults.standard.string(forKey: onboardingDataKey),
              !raw.isEmpty,
              let data = raw.data(using: .utf8)
        else { return nil }
        return try? JSONDecoder().decode(OnboardingData.self, from: data)
    }

    var body: some View {
        NavigationStack {
            List {
                userHeaderSection
                macroTargetsSection
                goalsSection
                debugSection
                accountSection
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showingEditName) {
                EditNameSheet()
                    .environmentObject(viewModel)
            }
            .navigationDestination(isPresented: $showingChangeGoals) {
                ChangeGoalsView()
                    .environmentObject(nutritionData)
            }
            .navigationDestination(isPresented: $showingGoalDetail) {
                GoalDetailView()
                    .environmentObject(nutritionData)
            }
        }
        .alert("Reset today's totals?", isPresented: $showResetTotalsAlert) {
            Button("Reset", role: .destructive) {
                nutritionData.resetTodayTotals(saveToFirestore: true)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will set today's calories, carbs, fat, and protein back to 0.")
        }
        .alert("Reset today's celebrations?", isPresented: $showResetCelebrationsAlert) {
            Button("Reset", role: .destructive) {
                resetMacroCelebrationsForToday()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will reset celebration popups today.")
        }
        .alert("Reset onboarding?", isPresented: $showResetOnboardingAlert) {
            Button("Reset", role: .destructive) {
                if let uid {
                    UserDefaults.standard.set("", forKey: "onboardingData.\(uid)")
                    UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding.\(uid)")
                }
                if var user = viewModel.currentUser {
                    user.hasCompletedOnboarding = false
                    viewModel.currentUser = user
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will reset onboarding questions.")
        }
        .alert("Randomize daily tasks?", isPresented: $showRandomizeDailyTasksAlert) {
            Button("Randomize", role: .destructive) {
                NotificationCenter.default.post(name: Notification.Name("resetDailyTasks"), object: nil)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will pick a new set of random tasks for today.")
        }
        .alert("Sign out?", isPresented: $showSignOutAlert) {
            Button("Sign Out", role: .destructive) {
                nutritionData.reset(saveToFirestore: false)
                nutritionData.clearHistory()
                viewModel.signOut()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to sign out?")
        }
    }

    private var userHeaderSection: some View {
        Group {
            if let user = viewModel.currentUser {
                Section {
                    Button {
                        showingEditName = true
                    } label: {
                        HStack(spacing: 14) {
                            Text(user.initials)
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white)
                                .frame(width: 60, height: 60)
                                .background(Color(.systemGray3))
                                .clipShape(Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(user.fullname)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(user.email)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "pencil")
                                .font(.subheadline)
                                .foregroundStyle(.blue)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var macroTargetsSection: some View {
        Section("Macro Targets") {
            HStack(spacing: 0) {
                macroTargetCell(label: "Calories", value: nutritionData.calorieGoal, unit: "", color: .orange)
                Divider().frame(height: 40)
                macroTargetCell(label: "Protein", value: nutritionData.proteinGoal, unit: "g", color: .green)
                Divider().frame(height: 40)
                macroTargetCell(label: "Carbs", value: nutritionData.carbGoal, unit: "g", color: .blue)
                Divider().frame(height: 40)
                macroTargetCell(label: "Fat", value: nutritionData.fatGoal, unit: "g", color: .yellow)
            }
            .padding(.vertical, 4)

            Button {
                showingChangeGoals = true
            } label: {
                HStack {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(.blue)
                        .frame(width: 24)
                    Text("Change Macro Targets")
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var goalsSection: some View {
        Section("Goals") {
            Button {
                showingGoalDetail = true
            } label: {
                HStack {
                    Image(systemName: "trophy.fill")
                        .foregroundStyle(Color(red: 0.8, green: 0.6, blue: 0.1))
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("My Goal")
                            .foregroundStyle(.primary)
                        if let goal = onboardingData?.goal.rawValue {
                            Text(goal)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var debugSection: some View {
        Section("Debug") {
            Button(role: .destructive) {
                showResetTotalsAlert = true
            } label: {
                Label("Reset today's totals", systemImage: "arrow.counterclockwise")
            }
            Button(role: .destructive) {
                showResetCelebrationsAlert = true
            } label: {
                Label("Reset today's celebrations", systemImage: "party.popper.fill")
            }
            Button(role: .destructive) {
                showResetOnboardingAlert = true
            } label: {
                Label("Reset onboarding questions", systemImage: "arrow.counterclockwise")
            }
            Button(role: .destructive) {
                showRandomizeDailyTasksAlert = true
            } label: {
                Label("Randomize daily tasks", systemImage: "shuffle")
            }
        }
    }

    @State private var showSignOutAlert = false

    private var accountSection: some View {
        Section("Account") {
            Button(role: .destructive) {
                showSignOutAlert = true
            } label: {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
            }
        }
    }

    private func macroTargetCell(label: String, value: Double, unit: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text("\(Int(value))\(unit)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    private func resetMacroCelebrationsForToday() {
        let defaults = UserDefaults.standard
        let today = todayKey()
        let uidKey = uid ?? "unknown"
        defaults.set(today, forKey: "macroCelebrations.lastReset.\(uidKey)")
        defaults.set([], forKey: "macroCelebrations.celebrated.\(uidKey).\(today)")
        defaults.set(false, forKey: "macroCelebrations.allTargets.\(uidKey).\(today)")
    }
}

struct EditNameSheet: View {

    @EnvironmentObject var viewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var nameText: String = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Full name", text: $nameText)
                        .autocorrectionDisabled()
                } footer: {
                    Text("This will update your name on the app.")
                }
            }
            .navigationTitle("Edit Name")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        let trimmed = nameText.trimmingCharacters(in: .whitespaces)
                        if !trimmed.isEmpty {
                            Task {
                                await viewModel.updateFullname(trimmed)
                                await MainActor.run { dismiss() }
                            }
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(nameText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                nameText = viewModel.currentUser?.fullname ?? ""
            }
        }
    }
}
