import SwiftUI
import FirebaseCore

@main
struct prevQ_KUETApp: App {
    @StateObject private var auth = AuthViewModel()
    @StateObject private var questionVM = QuestionViewModel()

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
                .environmentObject(questionVM)
        }
    }
}

