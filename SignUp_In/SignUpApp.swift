//
//  SignUpApp.swift
//  SignUp
//
//  Created by Lena Frez on 2/1/26.
//

import SwiftUI
import Firebase

@main
struct SignUpApp: App {
    @StateObject var viewModel = AuthViewModel()
    
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
        }
    }
}
