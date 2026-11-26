import SwiftUI

struct QuestionRowView: View {
    let question: Question

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(question.courseCode)
                    .font(.headline)
                Spacer()
                ExamBadge(examType: question.examType)
            }

            Text(question.courseTitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            HStack(spacing: 12) {
                Label(String(question.year), systemImage: "calendar")
                Label(question.department, systemImage: "building.columns")
                Spacer()
                Text("by \(question.uploaderName)")
                    .lineLimit(1)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
