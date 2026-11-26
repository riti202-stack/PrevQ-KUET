import Foundation

struct Department: Codable, Identifiable {
    let code: String
    let name: String
    let courses: [Course]

    var id: String { code }
}

struct Course: Codable, Identifiable, Hashable {
    let code: String
    let title: String
    let credit: Double

    var id: String { code }
}
