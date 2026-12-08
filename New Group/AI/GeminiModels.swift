
import Foundation

// MARK: - 문제 생성 응답

struct GeminiQuestionResponse: Decodable {

    let success: Bool?
    let questions: [GeminiQuestion]?
    let error: String?
}

// MARK: - 개별 문제

struct GeminiQuestion: Decodable {

    let question: String
    let options: [String]
    let answer: Int
    let explanation: String?
}

// MARK: - 학습 계획 응답

struct GeminiPartPlanResponse: Decodable {

    let success: Bool?
    let plan: GeminiStudyPlan?
    let error: String?
}

// MARK: - PDF 분석 결과

struct GeminiStudyPlan: Decodable {

    let totalQuestions: Int
    let totalParts: Int
    let topics: [GeminiTopic]?
    let parts: [GeminiPartPlan]?
}

// MARK: - 핵심 개념

struct GeminiTopic: Decodable {

    let name: String
    let importance: String
    let reason: String
}

// MARK: - 파트별 학습 계획

struct GeminiPartPlan: Decodable {

    let part: Int
    let difficulty: String
    let focus: String
}
