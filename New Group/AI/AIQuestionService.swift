
import Foundation
import SwiftUI

// MARK: - 학습 난이도

enum StudyDifficulty: String, CaseIterable, Identifiable {

    case low
    case medium
    case high

    var id: String {
        rawValue
    }

    var title: String {

        switch self {
        case .low:
            return "하급"

        case .medium:
            return "중급"

        case .high:
            return "상급"
        }
    }

    var monsterTitle: String {

        switch self {
        case .low:
            return "일반 몬스터"

        case .medium:
            return "희귀 몬스터"

        case .high:
            return "에픽 몬스터"
        }
    }

    var monsterRarityRawValue: String {

        switch self {
        case .low:
            return "common"

        case .medium:
            return "rare"

        case .high:
            return "epic"
        }
    }

    var aiLabel: String {

        switch self {
        case .low:
            return "하급 난이도"

        case .medium:
            return "중급 난이도"

        case .high:
            return "상급 난이도"
        }
    }

    var description: String {

        switch self {
        case .low:
            return "핵심 개념과 기초 내용을 중심으로 출제"

        case .medium:
            return "개념 이해와 응용 문제 중심으로 출제"

        case .high:
            return "심화 분석과 고난도 응용 문제 중심으로 출제"
        }
    }

    var icon: String {

        switch self {
        case .low:
            return "leaf.fill"

        case .medium:
            return "flame.fill"

        case .high:
            return "crown.fill"
        }
    }

    var color: Color {

        switch self {
        case .low:
            return .green

        case .medium:
            return .orange

        case .high:
            return .purple
        }
    }
}

// MARK: - AI 문제 생성 서비스

struct AIQuestionService {

    private static let endpoint = URL(
        string: "https://script.google.com/macros/s/AKfycbyNDa2-7VWnRi4p6RzKqpffbP4fpf-p6DDUC7ULGYK17IOdb4WJLLhWTaryF8g1YtMpoA/exec"
    )!

    // 기존 호출 방식 호환
    static func generateAllParts(from text: String) async throws -> [[DemoQuestion]] {

        return try await generateAllParts(
            from: text,
            difficulty: .medium
        )
    }

    // 선택한 난이도를 적용한 문제 생성
    static func generateAllParts(
        from text: String,
        difficulty selectedDifficulty: StudyDifficulty
    ) async throws -> [[DemoQuestion]] {

        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {

            throw NSError(
                domain: "EDUMONSTER",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "분석할 PDF 내용이 없어."
                ]
            )
        }

        // 1. PDF 전체 분석
        let planData = try await post([
            "action": "analyze",
            "text": text
        ])

        let planResponse = try JSONDecoder().decode(
            GeminiPartPlanResponse.self,
            from: planData
        )

        guard planResponse.success == true,
              let plan = planResponse.plan else {

            throw NSError(
                domain: "EDUMONSTER",
                code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        planResponse.error ?? "PDF 분석 결과를 받지 못했어."
                ]
            )
        }

        let totalQuestions = max(
            10,
            min(plan.totalQuestions, 100)
        )

        let partCount = max(
            1,
            min((totalQuestions + 9) / 10, 10)
        )

        var result: [[DemoQuestion]] = []

        // 2. 파트별 문제 생성
        for partNumber in 1...partCount {

            let metadata = plan.parts?.first(
                where: { $0.part == partNumber }
            )

            let remaining = max(
                1,
                totalQuestions - (partNumber - 1) * 10
            )

            let count = min(10, remaining)

            let partDifficulty = metadata?.difficulty ?? "중간 난이도"

            // 사용자가 선택한 전체 난이도 + 파트별 세부 난이도
            let combinedDifficulty = """

            사용자 선택 난이도: \(selectedDifficulty.aiLabel)

            파트별 세부 난이도: \(partDifficulty)

            선택한 난이도 범위 안에서 문제를 출제하고,
            파트별 세부 난이도에 맞춰 문제의 단계도 조절해 줘.
            """

            let payload: [String: Any] = [

                "action": "generate",

                "text": text,

                "count": count,

                "part": partNumber,

                "totalParts": partCount,

                "difficulty": combinedDifficulty,

                "focus": metadata?.focus ?? "PDF의 핵심 개념"
            ]

            let data = try await post(payload)

            let decoded = try JSONDecoder().decode(
                GeminiQuestionResponse.self,
                from: data
            )

            guard decoded.success == true,
                  let items = decoded.questions else {

                throw NSError(
                    domain: "EDUMONSTER",
                    code: 3,
                    userInfo: [
                        NSLocalizedDescriptionKey:
                            decoded.error ?? "PART \(partNumber) 문제 생성에 실패했어."
                    ]
                )
            }

            let questions = items.compactMap { item -> DemoQuestion? in

                guard item.options.count == 4,
                      (0..<4).contains(item.answer) else {
                    return nil
                }

                return DemoQuestion(
                    prompt: item.question,
                    choices: item.options,
                    answerIndex: item.answer,
                    explanation: item.explanation ?? ""
                )
            }

            guard !questions.isEmpty else {

                throw NSError(
                    domain: "EDUMONSTER",
                    code: 4,
                    userInfo: [
                        NSLocalizedDescriptionKey:
                            "PART \(partNumber)의 문제 형식이 올바르지 않아."
                    ]
                )
            }

            result.append(questions)
        }

        return result
    }

    // MARK: - 서버 통신

    private static func post(
        _ payload: [String: Any]
    ) async throws -> Data {

        var request = URLRequest(url: endpoint)

        request.httpMethod = "POST"

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.timeoutInterval = 180

        request.httpBody = try JSONSerialization.data(
            withJSONObject: payload
        )

        let (data, response) = try await URLSession.shared.data(
            for: request
        )

        if let http = response as? HTTPURLResponse,
           !(200...299).contains(http.statusCode) {

            throw NSError(
                domain: "EDUMONSTER",
                code: http.statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "서버 통신 오류: HTTP \(http.statusCode)"
                ]
            )
        }

        return data
    }
}
