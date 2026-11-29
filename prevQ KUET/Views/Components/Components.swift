import SwiftUI

/// Full-width button with a loading spinner.
struct PrimaryButton: View {
    let title: String
    var isLoading = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(title)
                    .bold()
                    .opacity(isLoading ? 0 : 1)
                if isLoading {
                    ProgressView().tint(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .tint(.indigo)
        .disabled(isLoading)
    }
}

/// Department and exam-type filters. Uses @Binding to update the parent's state.
struct FilterBarView: View {
    @Binding var selectedDept: String
    @Binding var selectedExam: String
    let departments: [String]

    var body: some View {
        HStack {
            Picker("Department", selection: $selectedDept) {
                Text("All Depts").tag("All")
                ForEach(departments, id: \.self) { dept in
                    Text(dept).tag(dept)
                }
            }
            Spacer()
            Picker("Exam", selection: $selectedExam) {
                Text("All Exams").tag("All")
                ForEach(ExamType.allCases) { type in
                    Text(type.rawValue).tag(type.rawValue)
                }
            }
        }
        .pickerStyle(.menu)
        .padding(.horizontal)
        .padding(.vertical, 6)
    }
}

/// Colored capsule showing CT / Term Final.
struct ExamBadge: View {
    let examType: String

    private var color: Color {
        examType == ExamType.ct.rawValue ? .orange : .indigo
    }

    var body: some View {
        Text(examType)
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.18), in: Capsule())
            .foregroundStyle(color)
    }
}

/// One labeled line on the detail screen.
struct InfoRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack {
            Label(title, systemImage: icon)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}

/// Number + label used on the profile screen.
struct StatView: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.title2.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct EmptyStateView: View {
    let title: String
    let systemImage: String
    var message: String = ""

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage).font(.system(size: 44)).foregroundColor(.secondary)
            Text(title).font(.title3.bold())
            if !message.isEmpty {
                Text(message).font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center)
            }
        }
        .padding()
    }
}
