import Foundation

// 포획 화면 테스트용. 홈 휴지통으로 지우면 다시 생기지 않는다.
// 테스트가 끝나면 이 파일과 홈/GameStore의 CaptureTest 연결만 지우면 된다.
enum CaptureTest {

    static let fileID = UUID(uuidString: "C0FFEE00-0000-4000-8000-000000000001")!

    static let displayName = "포획 테스트"

    private static let removedKey = "EDUMONSTER_CAPTURE_TEST_REMOVED"

    private static let metadataKey = "EduMonsterStudyFiles"

    static var file: StudyFile {
        StudyFile(
            id: fileID,
            name: displayName,
            fileName: "capture-test",
            date: .distantPast,
            isPDF: false
        )
    }

    static func ensureRegistered() {

        guard !UserDefaults.standard.bool(forKey: removedKey) else {
            return
        }

        guard
            let data = UserDefaults.standard.data(forKey: metadataKey),
            var saved = try? JSONDecoder().decode([StudyFile].self, from: data)
        else {
            if let encoded = try? JSONEncoder().encode([file]) {
                UserDefaults.standard.set(encoded, forKey: metadataKey)
            }
            return
        }

        guard !saved.contains(where: { $0.id == fileID }) else {
            return
        }

        saved.insert(file, at: 0)

        if let encoded = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(encoded, forKey: metadataKey)
        }
    }

    static func markRemovedIfNeeded(_ file: StudyFile) {

        guard file.id == fileID else {
            return
        }

        UserDefaults.standard.set(true, forKey: removedKey)
    }
}
