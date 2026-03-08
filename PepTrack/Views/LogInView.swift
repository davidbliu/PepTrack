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
        NavigationStack{
            ZStack {
                LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color(.systemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack {
                    Spacer(minLength: 40)

                    // image
                    VStack(spacing: 16) {
                        Image("Pepcheck")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 150, height: 150)
                            .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                            .shadow(radius: 14, y: 8)

                        VStack(spacing: 4) {
                            Text("Welcome to")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)

                            Text("PEPTRACK")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .tracking(1.4)
                        }
                        .padding(.top, 4)

                        Text("Track nutrition. Hit your goals. Stay consistent.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 26)
                    }

                    Spacer()

                    VStack(spacing: 18) {
                        // form fields
                        VStack(spacing: 24) {
                            InputView(text: $email,
                                      title:"Email Address",
                                      placeholder: "name@example.com")
                            .autocapitalization(.none)
                            .onChange(of: email) {viewModel.authError = nil}
                            
                            InputView(text: $password,
                                      title: "Password",
                                      placeholder: "Enter your password",
                                      isSecureField: true)
                        }
                        .padding(.top, 12)
                        .onChange(of: email) {viewModel.authError = nil}

                        // sign in button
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
                            HStack{
                                Text("SIGN IN")
                                    .fontWeight(.semibold)
                                Image(systemName: "arrow.right")
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .padding(.horizontal, 16)
                        }
                        .background(Color(.systemBlue))
                        .disabled(!formIsValid)
                        .opacity(formIsValid ? 1.0 : 0.5)
                        .cornerRadius(14)
                        .padding(.top, 24)

                        if let error = viewModel.authError {
                            Text(error)
                                .foregroundColor(.red)
                                .font(.footnote)
                                .padding(.top, 8)
                        }

                        Spacer()

                        // sign up button
                        Button {
                            showSignUp = true
                        } label: {
                            authLinkText("Don't have an account?", "Sign Up")
                        }
                    }
                    .padding(18)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
                    )
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 18)
            }
        }
    }
}

// function to tell users to sign up or sign in
func authLinkText(_ prompt: String, _ action: String, promptSecondary: Bool = false) -> some View {
    HStack(spacing: 6) {
        Text(prompt)
            .foregroundStyle(promptSecondary ? .secondary : .primary)
        Text(action)
            .fontWeight(.bold)
    }
    .font(.system(size: 14))
}

private extension LogInView {
    var formIsValid: Bool {
        return !email.isEmpty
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
