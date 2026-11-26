import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()

                Image(systemName: "doc.text.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.indigo)
                Text("PrevQ")
                    .font(.largeTitle.bold())
                Text("KUET Previous Year Question Bank")
                    .foregroundStyle(.secondary)

                VStack(spacing: 12) {
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password", text: $password)
                        .textContentType(.password)
                }
                .textFieldStyle(.roundedBorder)

                if let error = auth.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                PrimaryButton(title: "Log In", isLoading: auth.isLoading) {
                    Task { await auth.signIn(email: email, password: password) }
                }

                NavigationLink("Don't have an account? Sign up") {
                    SignupView()
                }
                .font(.footnote)

                Spacer()
                Spacer()
            }
            .padding(24)
            .onAppear { auth.errorMessage = nil }
        }
    }
}
