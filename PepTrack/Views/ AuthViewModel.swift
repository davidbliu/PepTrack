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
    
    func signIn(withEmail email: String, password: String) async throws {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            self.userSession = result.user
            await fetchUser()
        } catch {
            print("DEBUG: Failed to log in with error \(error.localizedDescription)")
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
            try Auth.auth().signOut()
            self.userSession = nil
            self.currentUser = nil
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
        self.currentUser = try? snapshot.data(as: User.self)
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
            await fetchUser()
        } catch {
            print("DEBUG: Failed to update onboarding status with error \(error.localizedDescription)")
        }
    }
    
    func resetOnboardingCompleted() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .updateData([
                    "hasCompletedOnboarding": false
                ])
            await fetchUser()
        } catch {
            print("DEBUG: Failed to reset onboarding status with error \(error.localizedDescription)")
        }
    }
}
