import Foundation
import UIKit
import FirebaseFirestore
import FirebaseFirestoreSwift

@MainActor
final class QuestionViewModel: ObservableObject {
    @Published var questions: [Question] = []
    @Published var bookmarkIDs: Set<String> = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var db: Firestore { Firestore.firestore() }
    private var questionsListener: ListenerRegistration?
    private var bookmarksListener: ListenerRegistration?
    private var currentUid: String?
    private var imageCache: [String: UIImage] = [:]

    var bookmarkedQuestions: [Question] {
        questions.filter { bookmarkIDs.contains($0.id ?? "") }
    }

    func myUploads(uid: String) -> [Question] {
        questions.filter { $0.uploaderId == uid }
    }

    // MARK: - Real-time listeners

    func startListening(uid: String) {
        stopListening()
        currentUid = uid
        isLoading = true

        questionsListener = db.collection("questions")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                let items = snapshot?.documents.compactMap { try? $0.data(as: Question.self) } ?? []
                let message = error?.localizedDescription
                Task { @MainActor in
                    guard let self else { return }
                    self.isLoading = false
                    if let message {
                        self.errorMessage = message
                        return
                    }
                    self.questions = items
                }
            }

        bookmarksListener = db.collection("users").document(uid).collection("bookmarks")
            .addSnapshotListener { [weak self] snapshot, _ in
                let ids = Set(snapshot?.documents.map(\.documentID) ?? [])
                Task { @MainActor in
                    self?.bookmarkIDs = ids
                }
            }
    }

    func stopListening() {
        questionsListener?.remove()
        bookmarksListener?.remove()
        questionsListener = nil
        bookmarksListener = nil
        currentUid = nil
        questions = []
        bookmarkIDs = []
        imageCache = [:]
    }

    // MARK: - Create

    func upload(course: Course,
                department: String,
                year: Int,
                examType: ExamType,
                note: String,
                imageData: Data,
                uploaderId: String,
                uploaderName: String) async throws {
        let questionRef = db.collection("questions").document()
        let imageRef = db.collection("questionImages").document(questionRef.documentID)

        let question = Question(courseCode: course.code,
                                courseTitle: course.title,
                                department: department,
                                year: year,
                                examType: examType.rawValue,
                                note: note,
                                uploaderId: uploaderId,
                                uploaderName: uploaderName)

        // Question info and its image are written together in one atomic batch.
        let batch = db.batch()
        _ = try batch.setData(from: question, forDocument: questionRef)
        batch.setData(["imageBase64": imageData.base64EncodedString()], forDocument: imageRef)
        try await batch.commit()
    }

    // MARK: - Update

    func update(_ question: Question, newImageData: Data?) async throws {
        guard let id = question.id else { return }

        let batch = db.batch()
        _ = try batch.setData(from: question, forDocument: db.collection("questions").document(id))
        if let newImageData {
            batch.setData(["imageBase64": newImageData.base64EncodedString()],
                          forDocument: db.collection("questionImages").document(id))
        }
        try await batch.commit()

        if newImageData != nil {
            imageCache[id] = nil
        }
    }

    // MARK: - Delete

    func delete(_ question: Question) async {
        guard let id = question.id else { return }

        let batch = db.batch()
        batch.deleteDocument(db.collection("questions").document(id))
        batch.deleteDocument(db.collection("questionImages").document(id))
        if let uid = currentUid {
            batch.deleteDocument(db.collection("users").document(uid).collection("bookmarks").document(id))
        }

        do {
            try await batch.commit()
            imageCache[id] = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Image

    func fetchImage(for questionId: String) async -> UIImage? {
        if let cached = imageCache[questionId] { return cached }

        do {
            let snapshot = try await db.collection("questionImages").document(questionId).getDocument()
            guard let base64 = snapshot.data()?["imageBase64"] as? String,
                  let data = Data(base64Encoded: base64),
                  let image = UIImage(data: data) else { return nil }
            imageCache[questionId] = image
            return image
        } catch {
            return nil
        }
    }

    // MARK: - Bookmarks

    func toggleBookmark(questionId: String) async {
        guard let uid = currentUid, !questionId.isEmpty else { return }
        let ref = db.collection("users").document(uid).collection("bookmarks").document(questionId)

        do {
            if bookmarkIDs.contains(questionId) {
                try await ref.delete()
            } else {
                try await ref.setData(["createdAt": FieldValue.serverTimestamp()])
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
