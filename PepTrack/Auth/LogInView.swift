//
//  LogInView.swift
//  SignUp
//
//  Created by Lena Frez on 2/1/26.
//

import SwiftUI

struct LogInView: View {
    @Binding var showSignUp: Bool

    @State private var email = ""
    @State private var password = ""
    @EnvironmentObject var viewModel: AuthViewModel
    @EnvironmentObject var nutritionData: NutritionData

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer()

                    // Hero
                    VStack(spacing: 12) {
                        Image("Pepcheck")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 130, height: 130)
                            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                            .shadow(color: .black.opacity(0.12), radius: 14, y: 8)

                        VStack(spacing: 4) {
                            Text("Welcome to")
                                .font(.system(size: 17, weight: .medium, design: .rounded))
                                .foregroundStyle(.secondary)

                            Text("PEPTRACK")
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .tracking(1.4)
                        }

                        Text("Track nutrition. Hit your goals. Stay consistent.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    .padding(.bottom, 32)

                    // Form card
                    VStack(spacing: 0) {
                        // Email field
                        HStack(spacing: 12) {
                            Image(systemName: "envelope")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.secondary)
                                .frame(width: 20)
                            TextField("Email address", text: $email)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                                .onChange(of: email) { viewModel.authError = nil }
                        }
                        .padding(16)

                        Divider().padding(.leading, 48)

                        // Password field
                        HStack(spacing: 12) {
                            Image(systemName: "lock")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.secondary)
                                .frame(width: 20)
                            SecureField("Password", text: $password)
                        }
                        .padding(16)
                    }
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
                    )
                    .padding(.bottom, 12)

                    // Error
                    if let error = viewModel.authError {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.footnote)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, 4)
                    }

                    // Sign in button
                    Button {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                        Task {
                            try await viewModel.signIn(withEmail: email, password: password)
                            await nutritionData.loadDailyTotalsForCurrentUser()
                            await nutritionData.loadHistoryForCurrentUser()
                        }
                    } label: {
                        Text("Sign In")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(formIsValid ? Color.blue : Color.blue.opacity(0.4))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(!formIsValid)
                    .padding(.bottom, 16)

                    Spacer()

                    // Sign up link
                    Button {
                        showSignUp = true
                    } label: {
                        HStack(spacing: 4) {
                            Text("Don't have an account?")
                                .foregroundStyle(.secondary)
                            Text("Sign Up")
                                .fontWeight(.semibold)
                                .foregroundStyle(.blue)
                        }
                        .font(.system(size: 14))
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
        }
    }
}

private extension LogInView {
    var formIsValid: Bool {
        !email.isEmpty
            && email.contains("@")
            && !password.isEmpty
            && password.count > 5
    }
}

struct LogIn_Previews: PreviewProvider {
    static var previews: some View {
        LogInView(showSignUp: .constant(false))
            .environmentObject(AuthViewModel())
            .environmentObject(NutritionData())
    }
}
