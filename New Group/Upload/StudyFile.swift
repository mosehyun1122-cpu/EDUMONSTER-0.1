import Foundation

struct StudyFile: Identifiable, Codable {
    var id: UUID
    var name: String
    var fileName: String
    var date: Date
    var isPDF: Bool
    var url: URL {
        FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent(fileName)
    }
}

