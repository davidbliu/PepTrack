//
//  SignUpView.swift
//  SignUp
//
//  Created by Lena Frez on 2/1/26.
//

import SwiftUI

struct SignUpView: View {
    @Binding var showSignUp: Bool

    @State private var email = ""
    @State private var fullname = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var viewModel: AuthViewModel

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {

                        // Hero
                        VStack(spacing: 12) {
                            Image("Pepcheck")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 100, height: 100)
                                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .shadow(color: .black.opacity(0.12), radius: 14, y: 8)

                            VStack(spacing: 4) {
                                Text("Welcome to")
                                    .font(.system(size: 17, weight: .medium, design: .rounded))
                                    .foregroundStyle(.secondary)

                                Text("PEPTRACK")
                                    .font(.system(size: 30, weight: .bold, design: .rounded))
                                    .tracking(1.4)
                            }

                            Text("Create an account to start tracking your nutrition goals.")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                        }
                        .padding(.top, 20)

                        // Form card
                        VStack(spacing: 0) {
                            // Email
                            HStack(spacing: 12) {
                                Image(systemName: "envelope")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 20)
                                TextField("Email address", text: $email)
                                    .keyboardType(.emailAddress)
                                    .autocapitalization(.none)
                                    .autocorrectionDisabled()
                            }
                            .padding(16)

                            Divider().padding(.leading, 48)

                            // Full name
                            HStack(spacing: 12) {
                                Image(systemName: "person")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 20)
                                TextField("Full name", text: $fullname)
                                    .autocapitalization(.words)
                            }
                            .padding(16)

                            Divider().padding(.leading, 48)

                            // Password
                            HStack(spacing: 12) {
                                Image(systemName: "lock")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 20)
                                SecureField("Create a password", text: $password)
                            }
                            .padding(16)

                            // Password requirements (inline, no extra card)
                            if !password.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    PasswordReq(met: password.count >= 8, text: "At least 8 characters")
                                    PasswordReq(met: password.contains(where: \.isUppercase), text: "Uppercase letter")
                                    PasswordReq(met: password.contains(where: \.isNumber), text: "Number")
                                    PasswordReq(met: password.contains(where: { "!@#$%^&*".contains($0) }), text: "Special character (!@#$%^&*)")
                                }
                                .font(.caption)
                                .padding(.horizontal, 48)
                                .padding(.bottom, 10)
                            }

                            Divider().padding(.leading, 48)

                            // Confirm password
                            HStack(spacing: 12) {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 20)
                                SecureField("Confirm password", text: $confirmPassword)

                                if !password.isEmpty, !confirmPassword.isEmpty {
                                    Image(systemName: password == confirmPassword ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundStyle(password == confirmPassword ? Color.green : Color.red)
                                }
                            }
                            .padding(16)
                        }
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
                        )

                        // Create account button
                        Button {
                            UIApplication.shared.sendAction(
                                #selector(UIResponder.resignFirstResponder),
                                to: nil, from: nil, for: nil
                            )
                            Task {
                                try await viewModel.createUser(
                                    withEmail: email,
                                    password: password,
                                    fullname: fullname
                                )
                            }
                        } label: {
                            Text("Create Account")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(formIsValid ? Color.blue : Color.blue.opacity(0.4))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .disabled(!formIsValid)

                        // Sign in link
                        Button {
                            showSignUp = false
                        } label: {
                            HStack(spacing: 4) {
                                Text("Already have an account?")
                                    .foregroundStyle(.secondary)
                                Text("Sign In")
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
}

struct PasswordReq: View {
    let met: Bool
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: met ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(met ? Color.green : Color(.tertiaryLabel))
            Text(text)
                .foregroundStyle(met ? .primary : .secondary)
        }
    }
}

private extension SignUpView {
    var formIsValid: Bool {
        !email.isEmpty
            && email.contains("@")
            && !password.isEmpty
            && password.count >= 8
            && password.contains(where: \.isUppercase)
            && password.contains(where: \.isNumber)
            && password.contains(where: { "!@#$%^&*".contains($0) })
            && confirmPassword == password
            && !fullname.isEmpty
    }
}

struct SignUpView_Previews: PreviewProvider {
    static var previews: some View {
        SignUpView(showSignUp: .constant(true))
            .environmentObject(AuthViewModel())
    }
}
