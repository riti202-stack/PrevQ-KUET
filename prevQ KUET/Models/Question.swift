import Foundation
import FirebaseFirestore
import FirebaseFirestoreSwift

struct Question: Identifiable, Codable {
    @DocumentID var id: String?
    var courseCode: String
    var courseTitle: String
    var department: String
    var year: Int
    var examType: String
    var note: String
    var uploaderId: String
    var uploaderName: String
    var createdAt: Date

    init(id: String? = nil,
         courseCode: String,
         courseTitle: String,
         department: String,
         year: Int,
         examType: String,
         note: String,
         uploaderId: String,
         uploaderName: String,
         createdAt: Date = Date()) {
        self.courseCode = courseCode
        self.courseTitle = courseTitle
        self.department = department
        self.year = year
        self.examType = examType
        self.note = note
        self.uploaderId = uploaderId
        self.uploaderName = uploaderName
        self.createdAt = createdAt
        self.id = id
    }
}

enum ExamType: String, CaseIterable, Identifiable {
    case ct = "CT"
    case termFinal = "Term Final"

    var id: String { rawValue }
}
