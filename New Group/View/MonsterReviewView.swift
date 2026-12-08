
import SwiftUI

struct MonsterReviewView: View {

    @EnvironmentObject private var game: GameStore
    @Environment(\.dismiss) private var dismiss

    let monsterID: UUID
    let mode: String

    @State private var questionIndex = 0
    @State private var selectedAnswer: Int? = nil
    @State private var showAnswerResult = false
    @State private var isFinished = false

    @State private var correctCount = 0
    @State private var answeredCount = 0

    // 이번 복습에서 획득한 전용 간식
    @State private var exclusiveSnacksEarned = 0

    // MARK: - 현재 몬스터

    private var monster: Monster? {

        game.ownedMonsters.first {
            $0.id == monsterID
        }
    }

    // MARK: - 문제 불러오기

    private var questions: [DemoQuestion] {

        guard let fileID = monster?.studyFileID else {
            return []
        }

        let fileKey = fileID.uuidString

        if mode == "wrong" {

            let key = "EDUMONSTER_WRONG_\(fileKey)"

            guard let data = UserDefaults.standard.data(forKey: key),
                  let saved = try? JSONDecoder().decode(
                    [DemoQuestion].self,
                    from: data
                  ) else {
                return []
            }

            return saved
        }

        let key = "EDUMONSTER_AI_PARTS_\(fileKey)"

        guard let data = UserDefaults.standard.data(forKey: key),
              let banks = try? JSONDecoder().decode(
                [[DemoQuestion]].self,
                from: data
              ) else {
            return []
        }

        return banks.flatMap { $0 }
    }

    private var currentQuestion: DemoQuestion? {

        guard questions.indices.contains(questionIndex) else {
            return nil
        }

        return questions[questionIndex]
    }

    // MARK: - 화면

    var body: some View {

        ScrollView {

            VStack(spacing: 20) {

                if questions.isEmpty {

                    emptyView

                } else if isFinished {

                    resultView

                } else {

                    quizView
                }
            }
            .padding()
            .padding(.bottom, 12)
        }
        .background(AppTheme.background)
        .navigationTitle("몬스터 복습")
        .navigationBarTitleDisplayMode(.inline)

        // 하단 버튼 고정

        .safeAreaInset(edge: .bottom) {

            if !questions.isEmpty &&
                !isFinished &&
                showAnswerResult {

                Button {

                    moveToNextQuestion()

                } label: {

                    HStack {

                        Text(
                            questionIndex == questions.count - 1
                            ? "복습 결과 확인하기"
                            : "다음 문제"
                        )

                        Spacer()

                        Image(systemName: "arrow.right")
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(AppTheme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
            }
        }
    }

    // MARK: - 문제 없음

    private var emptyView: some View {

        VStack(spacing: 18) {

            Text("📭")
                .font(.system(size: 65))

            Text(
                mode == "wrong"
                ? "틀린 문제가 없어!"
                : "저장된 문제가 없어!"
            )
            .font(.title2.bold())

            Text(
                mode == "wrong"
                ? "아직 복습할 오답이 없거나 모든 문제를 맞혔어."
                : "이 몬스터와 연결된 AI 문제를 찾을 수 없어."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Button("돌아가기") {
                dismiss()
            }
            .foregroundStyle(.white)
            .padding()
            .frame(maxWidth: .infinity)
            .background(AppTheme.primary)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(.top, 80)
    }

    // MARK: - 문제 풀이

    private var quizView: some View {

        VStack(alignment: .leading, spacing: 20) {

            HStack(spacing: 12) {

                Text(monster?.emoji ?? "👾")
                    .font(.system(size: 42))

                VStack(alignment: .leading, spacing: 4) {

                    Text(monster?.name ?? "몬스터")
                        .font(.headline)

                    Text("정답을 맞히면 EXP +10 · 전용 간식 +1")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding()
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            // 진행 상황

            VStack(alignment: .leading, spacing: 8) {

                HStack {

                    Text("문제 \(questionIndex + 1) / \(questions.count)")
                        .font(.headline)

                    Spacer()

                    Text("\(correctCount)개 정답")
                        .font(.subheadline.bold())
                        .foregroundStyle(AppTheme.primary)
                }

                ProgressView(
                    value: Double(questionIndex + 1),
                    total: Double(questions.count)
                )
                .tint(AppTheme.primary)
            }

            // 문제와 선택지

            if let question = currentQuestion {

                VStack(alignment: .leading, spacing: 16) {

                    Text(question.prompt)
                        .font(.title3.bold())
                        .fixedSize(horizontal: false, vertical: true)

                    ForEach(question.choices.indices, id: \.self) { index in

                        answerButton(
                            question: question,
                            index: index
                        )
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))

                // 정답 및 해설

                if showAnswerResult {
                    explanationView(question: question)
                }
            }
        }
    }

    // MARK: - 선택지 버튼

    private func answerButton(
        question: DemoQuestion,
        index: Int
    ) -> some View {

        let isCorrect = index == question.answerIndex
        let isSelected = selectedAnswer == index

        return Button {

            selectAnswer(index, question: question)

        } label: {

            HStack(spacing: 12) {

                Text("\(index + 1)")
                    .font(.headline)
                    .frame(width: 30, height: 30)
                    .background(AppTheme.background)
                    .clipShape(Circle())

                Text(question.choices[index])
                    .font(.body)
                    .multilineTextAlignment(.leading)

                Spacer()

                if showAnswerResult && isCorrect {

                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)

                } else if showAnswerResult && isSelected && !isCorrect {

                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.red)
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(
                answerBackground(
                    isCorrect: isCorrect,
                    isSelected: isSelected
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {

                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        answerBorder(
                            isCorrect: isCorrect,
                            isSelected: isSelected
                        ),
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
        .disabled(showAnswerResult)
    }

    // MARK: - 선택지 색상

    private func answerBackground(
        isCorrect: Bool,
        isSelected: Bool
    ) -> Color {

        guard showAnswerResult else {
            return AppTheme.background
        }

        if isCorrect {
            return Color.green.opacity(0.12)
        }

        if isSelected {
            return Color.red.opacity(0.12)
        }

        return AppTheme.background
    }

    private func answerBorder(
        isCorrect: Bool,
        isSelected: Bool
    ) -> Color {

        guard showAnswerResult else {
            return .clear
        }

        if isCorrect {
            return .green
        }

        if isSelected {
            return .red
        }

        return .clear
    }

    // MARK: - 정답 처리

    private func selectAnswer(
        _ index: Int,
        question: DemoQuestion
    ) {

        guard !showAnswerResult else {
            return
        }

        selectedAnswer = index
        showAnswerResult = true
        answeredCount += 1

        let isCorrect = index == question.answerIndex

        if isCorrect {

            correctCount += 1
            exclusiveSnacksEarned += 1

            game.rewardForAnswer(
                isCorrect: true,
                forMonsterID: monsterID
            )

        } else {

            game.rewardForAnswer(isCorrect: false)
        }
    }

    // MARK: - 해설

    private func explanationView(
        question: DemoQuestion
    ) -> some View {

        let isCorrect = selectedAnswer == question.answerIndex

        return VStack(alignment: .leading, spacing: 10) {

            Text(isCorrect ? "정답이야! 🎉" : "아쉽지만 오답이야!")
                .font(.headline)
                .foregroundStyle(isCorrect ? .green : .red)

            Text("정답: \(question.choices[question.answerIndex])")
                .font(.subheadline.bold())

            if !question.explanation.isEmpty {

                ScrollView {

                    Text(question.explanation)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                        .padding(.vertical, 2)
                }
                .frame(maxHeight: 150)
            }

            if isCorrect {

                Text("✨ EXP +10  🍖 전용 간식 +1")
                    .font(.subheadline.bold())
                    .foregroundStyle(AppTheme.primary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 다음 문제

    private func moveToNextQuestion() {

        if questionIndex + 1 < questions.count {

            questionIndex += 1
            selectedAnswer = nil
            showAnswerResult = false

        } else {

            isFinished = true
        }
    }

    // MARK: - 복습 결과

    private var resultView: some View {

        VStack(spacing: 22) {

            Text("🏆")
                .font(.system(size: 75))

            Text("복습 완료!")
                .font(.largeTitle.bold())

            Text(monster?.name ?? "몬스터")
                .font(.title3.bold())

            VStack(spacing: 15) {

                resultRow(
                    title: "전체 문제",
                    value: "\(answeredCount)개"
                )

                resultRow(
                    title: "정답",
                    value: "\(correctCount)개"
                )

                resultRow(
                    title: "오답",
                    value: "\(answeredCount - correctCount)개"
                )

                resultRow(
                    title: "정답률",
                    value: "\(Int(Double(correctCount) / Double(max(answeredCount, 1)) * 100))%"
                )

                resultRow(
                    title: "획득 경험치",
                    value: "+\(correctCount * 10) EXP"
                )

                resultRow(
                    title: "획득 전용 간식",
                    value: "🍖 +\(exclusiveSnacksEarned)개"
                )
            }
            .padding()
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))

            Button("몬스터 상세 화면으로 돌아가기") {
                dismiss()
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppTheme.primary)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(.top, 30)
    }

    private func resultRow(
        title: String,
        value: String
    ) -> some View {

        HStack {

            Text(title)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.bold)
        }
    }
}
