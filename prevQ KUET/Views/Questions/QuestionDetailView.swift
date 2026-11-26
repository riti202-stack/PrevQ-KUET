import SwiftUI

struct QuestionDetailView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var questionVM: QuestionViewModel
    @Environment(\.dismiss) private var dismiss

    let question: Question

    @State private var image: UIImage?
    @State private var isLoadingImage = true
    @State private var showEdit = false
    @State private var showDeleteConfirm = false
    @State private var showFullScreen = false

    /// Always show the latest version from Firestore (e.g. after an edit).
    private var current: Question {
        questionVM.questions.first { $0.id == question.id } ?? question
    }
    private var isOwner: Bool { current.uploaderId == auth.uid }
    private var isBookmarked: Bool { questionVM.bookmarkIDs.contains(current.id ?? "") }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                imageSection

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(current.courseCode)
                            .font(.title2.bold())
                        Spacer()
                        ExamBadge(examType: current.examType)
                    }
                    Text(current.courseTitle)
                        .font(.headline)
                        .foregroundStyle(.secondary)

                    Divider()

                    InfoRow(icon: "building.columns", title: "Department", value: current.department)
                    InfoRow(icon: "calendar", title: "Year", value: String(current.year))
                    InfoRow(icon: "person", title: "Uploaded by", value: current.uploaderName)
                    InfoRow(icon: "clock", title: "Uploaded on",
                            value: current.createdAt.formatted(date: .abbreviated, time: .shortened))

                    if !current.note.isEmpty {
                        Divider()
                        Text("Note")
                            .font(.subheadline.bold())
                        Text(current.note)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .navigationTitle(current.courseCode)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await questionVM.toggleBookmark(questionId: current.id ?? "") }
                } label: {
                    Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                }
            }
            if isOwner {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Edit", systemImage: "pencil") { showEdit = true }
                        Button("Delete", systemImage: "trash", role: .destructive) { showDeleteConfirm = true }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showEdit, onDismiss: { Task { await loadImage() } }) {
            NavigationStack {
                UploadQuestionView(editing: current)
            }
        }
        .confirmationDialog("Delete this question?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                Task {
                    await questionVM.delete(current)
                    dismiss()
                }
            }
        }
        .fullScreenCover(isPresented: $showFullScreen) {
            if let image {
                ZoomableImageView(image: image)
            }
        }
        .task { await loadImage() }
    }

    @ViewBuilder
    private var imageSection: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
                .onTapGesture { showFullScreen = true }
            Text("Tap the image to zoom")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        } else if isLoadingImage {
            ProgressView("Loading question paper...")
                .frame(maxWidth: .infinity, minHeight: 250)
        } else {
            ContentUnavailableView("Image Unavailable", systemImage: "photo")
                .frame(minHeight: 250)
        }
    }

    private func loadImage() async {
        guard let id = current.id else { return }
        isLoadingImage = true
        image = await questionVM.fetchImage(for: id)
        isLoadingImage = false
    }
}
