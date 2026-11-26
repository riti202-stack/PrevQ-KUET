import SwiftUI

struct BookmarksView: View {
    @EnvironmentObject private var questionVM: QuestionViewModel

    var body: some View {
        NavigationStack {
            List {
                ForEach(questionVM.bookmarkedQuestions) { question in
                    NavigationLink {
                        QuestionDetailView(question: question)
                    } label: {
                        QuestionRowView(question: question)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            Task { await questionVM.toggleBookmark(questionId: question.id ?? "") }
                        } label: {
                            Label("Remove", systemImage: "bookmark.slash")
                        }
                    }
                }
            }
            .listStyle(.plain)
            .overlay {
                if questionVM.bookmarkedQuestions.isEmpty {
                    ContentUnavailableView("No Bookmarks",
                                           systemImage: "bookmark",
                                           description: Text("Bookmark questions to build your exam prep list."))
                }
            }
            .navigationTitle("My Exam Prep")
        }
    }
}
