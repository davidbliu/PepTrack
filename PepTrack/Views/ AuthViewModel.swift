//
//  AuthView.swift
//  SignUp
//
//  Created by Lena Frez on 2/2/26.
//

import Foundation
import Firebase
import FirebaseFirestore
import FirebaseAuth
import SwiftUI
import Combine

protocol AuthentificationFormProtocol {
    var formIsValid: Bool { get }
}

@MainActor
class AuthViewModel: ObservableObject {
    @Published var userSession: FirebaseAuth.User?
    @Published var currentUser: User?
    @Published var authError: String? = nil
     
    init() {
        self.userSession = Auth.auth().currentUser
        
        Task {
            await fetchUser()
        }
    }

    private func resetOnboardingForNewSession() {
        UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding")
        UserDefaults.standard.set("", forKey: "onboardingData")
    }
    
    private func onboardingDataKey(for uid: String) -> String {
        "onboardingData.\(uid)"
    }
    
    private func hasCompletedOnboardingKey(for uid: String) -> String {
        "hasCompletedOnboarding.\(uid)"
    }
    
    private func rehydrateOnboardingCacheFromFirestore(uid: String) async {
        do {
            let doc = try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("settings")
                .document("onboarding")
                .getDocument()

            guard let data = doc.data() else { return }

            let goalRaw = data["goal"] as? String
            let metricsRaw = data["metrics"] as? [String]
            let weightUnitRaw = data["weightUnit"] as? String
            let currentWeight = data["currentWeight"] as? Double
            let goalWeight = data["goalWeight"] as? Double

            guard
                let goalRaw,
                let goal = PrimaryGoal(rawValue: goalRaw)
            else {
                return
            }

            let metrics: Set<MetricPreference> = Set((metricsRaw ?? []).compactMap { MetricPreference(rawValue: $0) })
            let weightUnit: WeightUnit? = {
                guard let weightUnitRaw else { return nil }
                return WeightUnit(rawValue: weightUnitRaw)
            }()

            let onboarding = OnboardingData(
                goal: goal,
                metrics: metrics,
                weightUnit: weightUnit,
                currentWeight: currentWeight,
                goalWeight: goalWeight
            )

            if let encoded = try? JSONEncoder().encode(onboarding),
               let json = String(data: encoded, encoding: .utf8) {
                UserDefaults.standard.set(json, forKey: onboardingDataKey(for: uid))
            }
        } catch {
            print("DEBUG: Failed to rehydrate onboarding cache with error \(error.localizedDescription)")
        }
    }
    
    func signIn(withEmail email: String, password: String) async throws {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            self.userSession = result.user
            self.authError = nil
            await fetchUser()
        } catch {
            self.authError = "Account not found. Please try again or sign up."
//            print("DEBUG: Failed to log in with error \(error.localizedDescription)")
        }
    }
    
    func createUser(withEmail email: String, password: String, fullname: String) async throws {
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            self.userSession = result.user

            let users = User(id: result.user.uid,
                             fullname: fullname,
                             email: email,
                             hasCompletedOnboarding: false)

            let encodeUser = try Firestore.Encoder().encode(users)
            try await Firestore.firestore()
                .collection("users")
                .document(users.id)
                .setData(encodeUser)

            resetOnboardingForNewSession()
            await fetchUser()
        } catch {
            print("DEGUB: failed to create user with error \(error.localizedDescription)")
        }
    }
    
    func signOut() {
        do {
            try Auth.auth().signOut() // signs out user on backend
            self.userSession = nil // wipes out user session and moves to log in screen
            self.currentUser = nil // wipes out curr user data model
            resetOnboardingForNewSession()
        } catch {
            print("DEBUG: Failed to sign out with error \(error.localizedDescription)")
        }
    }
    
    func deleteAcc() {
        
    }
    
    func fetchUser() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        guard let snapshot = try? await Firestore.firestore()
            .collection("users")
            .document(uid)
            .getDocument() else { return }
        self.currentUser = try? snapshot.data(as: User.self)  // Fixed: "User:self" → "User.self"
        
        let completed = snapshot.data()?["hasCompletedOnboarding"] as? Bool ?? false
        UserDefaults.standard.set(completed, forKey: hasCompletedOnboardingKey(for: uid))
        
        let local = UserDefaults.standard.string(forKey: onboardingDataKey(for: uid)) ?? ""
        if local.isEmpty {
            await rehydrateOnboardingCacheFromFirestore(uid: uid)
        }
    }
    
    func setOnboardingCompleted() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .updateData([
                    "hasCompletedOnboarding": true
                ])
            UserDefaults.standard.set(true, forKey: hasCompletedOnboardingKey(for: uid))
            await fetchUser()
        } catch {
            print("DEBUG: Failed to update onboarding status with error \(error.localizedDescription)")
        }
    }
    
    func updateFullname(_ fullname: String) async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .updateData(["fullname": fullname])
            await fetchUser()
        } catch {
            print("DEBUG: Failed to update fullname with error \(error.localizedDescription)")
        }
    }

    func resetOnboardingCompleted() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        if var user = self.currentUser {
            user.hasCompletedOnboarding = false
            self.currentUser = user
        }
        UserDefaults.standard.set(false, forKey: hasCompletedOnboardingKey(for: uid))
        UserDefaults.standard.removeObject(forKey: "selectedTaskIDs")
        UserDefaults.standard.removeObject(forKey: "completedItems")
        UserDefaults.standard.removeObject(forKey: "lastSavedDate")
        do {
            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .updateData(["hasCompletedOnboarding": false])
        } catch {
            print("DEBUG: Failed to reset onboarding with error \(error.localizedDescription)")
        }
    }
}
