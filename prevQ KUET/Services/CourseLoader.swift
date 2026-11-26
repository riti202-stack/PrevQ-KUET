import Foundation

/// Loads departments and courses from the bundled courses.json using Codable.
enum CourseLoader {
    static let departments: [Department] = load()

    private static func load() -> [Department] {
        guard let url = Bundle.main.url(forResource: "courses", withExtension: "json") else {
            print("courses.json not found in bundle")
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([Department].self, from: data)
        } catch {
            print("Failed to decode courses.json: \(error)")
            return []
        }
    }
}
