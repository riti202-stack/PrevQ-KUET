import Foundation
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var uid: String?
    @Published var email = ""
    @Published var displayName = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    init() {
        let current = Auth.auth().currentUser
        uid = current?.uid
        email = current?.email ?? ""
        displayName = current?.displayName ?? ""

        _ = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            let uid = user?.uid
            let email = user?.email ?? ""
            let name = user?.displayName ?? ""
            Task { @MainActor in
                guard let self else { return }
                self.uid = uid
                self.email = email
                if !name.isEmpty {
                    self.displayName = name
                } else if uid == nil {
                    self.displayName = ""
                }
            }
        }
    }

    func signIn(email: String, password: String) async {
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter your email and password."
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            _ = try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signUp(name: String, email: String, password: String, confirmPassword: String) async {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !name.isEmpty else { errorMessage = "Please enter your name."; return }
        guard !email.isEmpty else { errorMessage = "Please enter your email."; return }
        guard password.count >= 6 else { errorMessage = "Password must be at least 6 characters."; return }
        guard password == confirmPassword else { errorMessage = "Passwords do not match."; return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)

            let change = result.user.createProfileChangeRequest()
            change.displayName = name
            try await change.commitChanges()
            displayName = name

            try await Firestore.firestore()
                .collection("users")
                .document(result.user.uid)
                .setData([
                    "name": name,
                    "email": email,
                    "createdAt": FieldValue.serverTimestamp()
                ])
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
