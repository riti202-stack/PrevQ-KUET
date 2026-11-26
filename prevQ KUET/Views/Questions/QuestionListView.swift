import SwiftUI

struct QuestionListView: View {
    @EnvironmentObject private var questionVM: QuestionViewModel
    @State private var searchText = ""
    @State private var selectedDept = "All"
    @State private var selectedExam = "All"

    private let departments = CourseLoader.departments.map(\.code)

    private var filteredQuestions: [Question] {
        let query = normalize(searchText)
        return questionVM.questions.filter { q in
            (selectedDept == "All" || q.department == selectedDept) &&
            (selectedExam == "All" || q.examType == selectedExam) &&
            (query.isEmpty
             || normalize(q.courseCode).contains(query)
             || normalize(q.courseTitle).contains(query))
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                FilterBarView(selectedDept: $selectedDept,
                              selectedExam: $selectedExam,
                              departments: departments)

                List(filteredQuestions) { question in
                    NavigationLink {
                        QuestionDetailView(question: question)
                    } label: {
                        QuestionRowView(question: question)
                    }
                }
                .listStyle(.plain)
                .overlay { emptyState }
            }
            .navigationTitle("PrevQ")
            .searchable(text: $searchText, prompt: "Search by course code or title")
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if questionVM.isLoading {
            ProgressView("Loading questions...")
        } else if filteredQuestions.isEmpty {
            if searchText.isEmpty && selectedDept == "All" && selectedExam == "All" {
                ContentUnavailableView("No Questions Yet",
                                       systemImage: "doc.text",
                                       description: Text("Be the first to upload a question paper!"))
            } else {
                ContentUnavailableView.search
            }
        }
    }

    private func normalize(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: " ", with: "")
    }
}
