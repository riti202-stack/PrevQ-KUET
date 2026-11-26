import SwiftUI

struct RootView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var questionVM: QuestionViewModel

    var body: some View {
        Group {
            if auth.uid != nil {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .task(id: auth.uid) {
            if let uid = auth.uid {
                questionVM.startListening(uid: uid)
            } else {
                questionVM.stopListening()
            }
        }
    }
}
