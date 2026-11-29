import Foundation
import FirebaseCore
import FirebaseFirestore

/// Login using the Firebase Authentication REST API (no FirebaseAuth SDK needed).
@MainActor
final class AuthViewModel: ObservableObject {
    @Published var uid: String?
    @Published var email = ""
    @Published var displayName = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let defaults = UserDefaults.standard
    private var apiKey: String { FirebaseApp.app()?.options.apiKey ?? "" }

    init() {
        // Restore saved session so the user stays logged in
        uid = defaults.string(forKey: "auth.uid")
        email = defaults.string(forKey: "auth.email") ?? ""
        displayName = defaults.string(forKey: "auth.name") ?? ""
    }

    // MARK: - Public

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
            let result = try await call("signInWithPassword", body: [
                "email": email, "password": password, "returnSecureToken": true
            ])
            var name = result.displayName ?? ""
            if name.isEmpty {
                let doc = try? await Firestore.firestore().collection("users").document(result.localId).getDocument()
                name = doc?.data()?["name"] as? String ?? ""
            }
            saveSession(uid: result.localId, email: result.email ?? email, name: name)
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
            let result = try await call("signUp", body: [
                "email": email, "password": password, "returnSecureToken": true
            ])
            if let token = result.idToken {
                _ = try? await call("update", body: [
                    "idToken": token, "displayName": name, "returnSecureToken": false
                ])
            }
            try await Firestore.firestore().collection("users").document(result.localId).setData([
                "name": name,
                "email": email,
                "createdAt": FieldValue.serverTimestamp()
            ])
            saveSession(uid: result.localId, email: email, name: name)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signOut() {
        defaults.removeObject(forKey: "auth.uid")
        defaults.removeObject(forKey: "auth.email")
        defaults.removeObject(forKey: "auth.name")
        uid = nil
        email = ""
        displayName = ""
    }

    // MARK: - Private

    private func saveSession(uid: String, email: String, name: String) {
        defaults.set(uid, forKey: "auth.uid")
        defaults.set(email, forKey: "auth.email")
        defaults.set(name, forKey: "auth.name")
        self.email = email
        self.displayName = name
        self.uid = uid
    }

    private struct AuthResponse: Decodable {
        let localId: String
        let email: String?
        let displayName: String?
        let idToken: String?
    }

    private struct APIError: Decodable {
        struct Inner: Decodable { let message: String }
        let error: Inner
    }

    private func call(_ endpoint: String, body: [String: Any]) async throws -> AuthResponse {
        guard let url = URL(string: "https://identitytoolkit.googleapis.com/v1/accounts:\(endpoint)?key=\(apiKey)") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            let code = (try? JSONDecoder().decode(APIError.self, from: data))?.error.message ?? "UNKNOWN"
            throw NSError(domain: "Auth", code: http.statusCode,
                          userInfo: [NSLocalizedDescriptionKey: friendlyMessage(code)])
        }
        return try JSONDecoder().decode(AuthResponse.self, from: data)
    }

    private func friendlyMessage(_ code: String) -> String {
        if code.hasPrefix("EMAIL_EXISTS") { return "This email is already registered." }
        if code.hasPrefix("INVALID_EMAIL") { return "Invalid email address." }
        if code.hasPrefix("WEAK_PASSWORD") { return "Password must be at least 6 characters." }
        if code.hasPrefix("EMAIL_NOT_FOUND") || code.hasPrefix("INVALID_PASSWORD")
            || code.hasPrefix("INVALID_LOGIN_CREDENTIALS") { return "Wrong email or password." }
        if code.hasPrefix("TOO_MANY_ATTEMPTS") { return "Too many attempts. Try again later." }
        if code.hasPrefix("OPERATION_NOT_ALLOWED") { return "Enable Email/Password sign-in in Firebase console." }
        return code
    }
}
