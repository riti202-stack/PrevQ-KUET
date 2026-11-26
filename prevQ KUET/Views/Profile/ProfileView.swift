import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var questionVM: QuestionViewModel
    @State private var showLogoutConfirm = false

    private var myUploads: [Question] {
        questionVM.myUploads(uid: auth.uid ?? "")
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 52))
                            .foregroundStyle(.indigo)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(auth.displayName.isEmpty ? "Student" : auth.displayName)
                                .font(.headline)
                            Text(auth.email)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section {
                    HStack {
                        StatView(value: myUploads.count, label: "Uploads")
                        Divider()
                        StatView(value: questionVM.bookmarkedQuestions.count, label: "Bookmarks")
                        Divider()
                        StatView(value: questionVM.questions.count, label: "All Questions")
                    }
                }

                Section("My Uploads") {
                    if myUploads.isEmpty {
                        Text("You haven't uploaded any questions yet.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(myUploads) { question in
                        NavigationLink {
                            QuestionDetailView(question: question)
                        } label: {
                            QuestionRowView(question: question)
                        }
                    }
                    .onDelete { offsets in
                        let toDelete = offsets.map { myUploads[$0] }
                        Task {
                            for question in toDelete {
                                await questionVM.delete(question)
                            }
                        }
                    }
                }

                Section {
                    Button("Log Out", role: .destructive) {
                        showLogoutConfirm = true
                    }
                }
            }
            .navigationTitle("Profile")
            .confirmationDialog("Log out of PrevQ?", isPresented: $showLogoutConfirm, titleVisibility: .visible) {
                Button("Log Out", role: .destructive) { auth.signOut() }
            }
        }
    }
}
