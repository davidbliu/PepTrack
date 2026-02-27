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
                LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color(.systemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        header

                        VStack(spacing: 18) {
                            VStack(spacing: 16) {
                                InputView(text: $email,
                                          title: "Email Address",
                                          placeholder: "name@example.com")
                                .autocapitalization(.none)

                                InputView(text: $fullname,
                                          title: "Full Name",
                                          placeholder: "Enter your name")
                                .autocapitalization(.words)

                                InputView(text: $password,
                                          title: "Password",
                                          placeholder: "Create a password",
                                          isSecureField: true)

                                if !password.isEmpty {
                                    VStack(alignment: .leading) {
                                        PasswordReq(met: password.count >= 8, text: "At least 8 characters")
                                        PasswordReq(met: password.contains(where: { $0.isUppercase }), text: "Uppercase letter")
                                        PasswordReq(met: password.contains(where: { $0.isNumber }), text: "Number")
                                        PasswordReq(met: password.contains(where: { "!@#$%^&*".contains($0) }), text: "Special character (!@#$%^&*)")
                                    }
                                    .font(.caption)
                                    .padding(.leading, 2)
                                }

                                ZStack(alignment: .trailing) {
                                    InputView(text: $confirmPassword,
                                              title: "Confirm Password",
                                              placeholder: "Re-enter password",
                                              isSecureField: true)

                                    if !password.isEmpty && !confirmPassword.isEmpty {
                                        if password == confirmPassword {
                                            Image(systemName: "checkmark.circle.fill")
                                                .imageScale(.large)
                                                .fontWeight(.bold)
                                                .foregroundColor(Color(.systemGreen))
                                                .padding(.trailing, 6)
                                        } else {
                                            Image(systemName: "xmark.circle.fill")
                                                .imageScale(.large)
                                                .fontWeight(.bold)
                                                .foregroundColor(Color(.systemRed))
                                                .padding(.trailing, 6)
                                        }
                                    }
                                }
                            }

                            Button {
                                UIApplication.shared.sendAction(
                                    #selector(UIResponder.resignFirstResponder),
                                    to: nil, from: nil, for: nil
                                )

                                Task {
                                    try await viewModel.createUser(withEmail: email,
                                                                   password: password,
                                                                   fullname: fullname)
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Text("CREATE ACCOUNT")
                                        .fontWeight(.semibold)
                                    Image(systemName: "arrow.right")
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                            }
                            .background(Color(.systemBlue))
                            .disabled(!formIsValid)
                            .opacity(formIsValid ? 1.0 : 0.5)
                            .cornerRadius(14)
                            .padding(.top, 6)

                            Button {
                                showSignUp = false
                            } label: {
                                HStack(spacing: 6) {
                                    Text("Already have an account?")
                                        .foregroundStyle(.secondary)
                                    Text("Sign In")
                                        .fontWeight(.bold)
                                }
                                .font(.system(size: 14))
                            }
                            .padding(.top, 6)
                        }
                        .padding(18)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
                        )
                        .padding(.horizontal, 18)

                        Spacer(minLength: 24)
                    }
                    .padding(.top, 10)
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image("Peptra Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 92, height: 92)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(radius: 10, y: 6)
                .padding(.top, 20)

            Text("Welcome to")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("PEPTRACK")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .tracking(1.2)

            Text("Create an account to start tracking your nutrition goals.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18)
                .padding(.top, 2)
        }
        .padding(.bottom, 6)
    }
}

struct PasswordReq: View {
    let met: Bool
    let text: String

    var body: some View {
        HStack() {
            Image(systemName: met ? "checkmark.circle.fill" : "circle")
                .foregroundColor(met ? .green : .gray)
            Text(text)
                .foregroundColor(met ? .primary : .secondary)
        }
    }
}

extension SignUpView: AuthentificationFormProtocol {
    var formIsValid: Bool {
        return !email.isEmpty
        && email.contains("@")
        && !password.isEmpty
        && password.count >= 8
        && password.contains(where: {$0.isUppercase}) // Has uppercase
        && password.contains(where: {$0.isNumber}) // Has #
        && password.contains(where: {"!@#$%^&*".contains($0)}) // Has special character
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
