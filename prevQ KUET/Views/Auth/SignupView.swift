import SwiftUI

struct SignupView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "person.badge.plus")
                    .font(.system(size: 56))
                    .foregroundStyle(.indigo)
                    .padding(.top, 30)
                Text("Create Account")
                    .font(.title.bold())

                VStack(spacing: 12) {
                    TextField("Full Name", text: $name)
                        .textContentType(.name)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password (min 6 characters)", text: $password)
                    SecureField("Confirm Password", text: $confirmPassword)
                }
                .textFieldStyle(.roundedBorder)

                if let error = auth.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                PrimaryButton(title: "Sign Up", isLoading: auth.isLoading) {
                    Task {
                        await auth.signUp(name: name, email: email,
                                          password: password, confirmPassword: confirmPassword)
                    }
                }
            }
            .padding(24)
        }
        .navigationTitle("Sign Up")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { auth.errorMessage = nil }
    }
}
