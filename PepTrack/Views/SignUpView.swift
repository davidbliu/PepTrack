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
        VStack {
            Image("Pepcheck")
                .resizable()
                .scaledToFill()
                .frame(width: 100, height: 120)
                .padding(.vertical, 32)
            VStack(spacing: 24) {
                InputView(text: $email,
                          title: "Email Adress",
                          placeholder: "name@example.com")
                .autocapitalization(.none)
                
                InputView(text: $fullname,
                          title: "Full Name",
                          placeholder: "Enter your name")
                .autocapitalization(.none)
                
                InputView(text: $password, title: "Password",
                          placeholder: "Enter your password",
                          isSecureField: true)
                
                if !password.isEmpty {
                    VStack(alignment: .leading) {
                        PasswordReq(met: password.count >= 8, text: "At least 8 characters")
                        PasswordReq(met: password.contains(where: { $0.isUppercase }), text: "Uppercase letter")
                        PasswordReq(met: password.contains(where: { $0.isNumber }), text: "Number")
                        PasswordReq(met: password.contains(where: { "!@#$%^&*".contains($0) }), text: "Special character (!@#$%^&*)")
                    }
                    .font(.caption)
                    .padding(.leading)
                }
                
                ZStack(alignment: .trailing) {
                    InputView(text: $confirmPassword,
                              title: "Confirm Password",
                              placeholder: "Confirm your password",
                              isSecureField: true)
                    if !password.isEmpty && !confirmPassword.isEmpty {
                        if password == confirmPassword {
                            Image(systemName: "checkmark.circle.fill")
                                .imageScale(.large)
                                .fontWeight(.bold)
                                .foregroundColor(Color(.systemGreen))
                        } else {
                            Image(systemName: "xmark.circle.fill")
                                .imageScale(.large)
                                .fontWeight(.bold)
                                .foregroundColor(Color(.systemRed))
                        }
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 12)
            
            Button {
                Task {
                    try await viewModel.createUser(withEmail: email,
                                                   password: password,
                                                   fullname: fullname)
                }
            } label: {
                HStack{
                    Text("CONFIRM")
                        .fontWeight(.semibold)
//                    Image(systemName: "arrow.right")
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .padding(.horizontal, 16)
            }
            .background(Color(.systemBlue))
            .disabled(!formIsValid)
            .opacity(formIsValid ? 1.0 : 0.5)
            .cornerRadius(10)
            .padding(.top, 24)
            
            Spacer()
            
            Button {
                showSignUp = false
            } label: {
                HStack {
                    Text("Already have an account?")
                    Text("Sign In")
                        .fontWeight(.bold)
                }
                .font(.system(size: 14))
            }
        }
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
