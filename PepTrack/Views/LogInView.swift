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
            VStack{
                // image
                Image("Pepcheck")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 200, height: 200)
                    .padding(.vertical, 50)
                // form fields
                VStack(spacing: 24) {
                    InputView(text: $email,
                              title:"Email Address",
                              placeholder: "name@example.com")
                    .autocapitalization(.none)
                    
                    InputView(text: $password,
                              title: "Password",
                              placeholder: "Enter your password",
                              isSecureField: true)
                }
                .padding(.horizontal)
                .padding(.top, 12)
                
                // sign in button
                Button {
                    Task {
                        do {
                            try await viewModel.signIn(withEmail: email, password: password)
                            await nutritionData.loadDailyTotalsForCurrentUser()
                            await nutritionData.loadHistoryForCurrentUser()
                        } catch {
                            print("DEBUG: Login failed with error \(error.localizedDescription)")
                        }
                    }
                } label: {
                    HStack{
                        Text("SIGN IN")
                            .fontWeight(.semibold)
                        Image(systemName: "arrow.right")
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
                
                // sign up button
                Button {
                    showSignUp = true
                } label: {
                    HStack {
                        Text("Don't have an account?")
                        Text("Sign Up")
                            .fontWeight(.bold)
                    }
                    .font(.system(size: 14))
                }
            }
            
        }
    }
}

extension LogInView: AuthentificationFormProtocol {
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
