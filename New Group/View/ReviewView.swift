
import SwiftUI

struct ReviewView: View {
    @EnvironmentObject private var game: GameStore
    @Binding var selectedTab: Int
    @State private var questionIndex = 0
    @State private var selectedAnswer: Int? = nil
    @State private var showAnswerResult = false
    @State private var selectedPartForPreview: Int? = nil
    @State private var mainCorrect = 0
    @State private var mainAnswered = 0
    @State private var finalCorrect = 0
    @State private var sessionFinished = false
    @State private var isResolvingThrow = false
    @State private var ballIsShaking = false
    @State private var celebratedMonster: Monster? = nil

    private var fileID: UUID? {
        game.activeStudyFileID
    }

    private var banks: [[DemoQuestion]] {
        guard let id = fileID,
              let data = UserDefaults.standard.data(
                forKey: "EDUMONSTER_AI_PARTS_\(id.uuidString)"
              ),
              let saved = try? JSONDecoder().decode(
                [[DemoQuestion]].self,
                from: data
              ),
              !saved.isEmpty else {
            return stride(
                from: 0,
                to: DemoQuestion.samples.count,
                by: 10
            ).map {
                Array(
                    DemoQuestion.samples[
                        $0..<min($0 + 10, DemoQuestion.samples.count)
                    ]
                )
            }
        }
        return saved
    }

    private var ordinaryPartCount: Int {
        banks.count
    }

    private var wrongQuestions: [DemoQuestion] {
        guard let id = fileID,
              let data = UserDefaults.standard.data(
                forKey: "EDUMONSTER_WRONG_\(id.uuidString)"
              ),
              let saved = try? JSONDecoder().decode(
                [DemoQuestion].self,
                from: data
              ) else {
            return []
        }
        return saved
    }

    private var finalPartNumber: Int {
        ordinaryPartCount + 1
    }

    private var isFinalReview: Bool {
        game.selectedPart == finalPartNumber
    }

    private var activeQuestions: [DemoQuestion] {
        if isFinalReview {
            return wrongQuestions
        }
        let index = game.selectedPart - 1
        return banks.indices.contains(index)
            ? banks[index]
            : DemoQuestion.samples
    }

    private var totalMainQuestions: Int {
        banks.reduce(0) { $0 + $1.count }
    }

    private var mapNodeCount: Int {
        max(
            1,
            wrongQuestions.isEmpty
                ? ordinaryPartCount
                : finalPartNumber
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if isResolvingThrow {
                        captureSuspenseView
                    } else if let monster = celebratedMonster {
                        captureCelebrationView(monster)
                    } else if game.encounter != nil {
                        encounterView
                    } else if game.caughtMonsterNeedsReview {
                        caughtReviewView
                    } else if sessionFinished {
                        resultView
                    } else if game.showingPartMap || game.activeStudyFileID == nil {
                        partMapView
                    } else {
                        quizView
                    }
                }
                .padding()
            }
            .background(AppTheme.background)
            .navigationTitle("탐험")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: game.selectedPart) { _, _ in
                questionIndex = 0
                selectedAnswer = nil
                showAnswerResult = false
            }
        }
    }

    // MARK: - 탐험 지도
    private var partMapView: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let id = fileID {
                let monster = game.monsterPreview(for: id)
                HStack(spacing: 13) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.primaryLight)
                            .frame(width: 58, height: 58)
                        Text(monster.emoji)
                            .font(.system(size: 36))
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("MONSTER ADVENTURE")
                            .font(.caption2.bold())
                            .foregroundStyle(AppTheme.primary)
                        Text(game.activeStudyFileName)
                            .font(.headline.bold())
                            .lineLimit(1)
                        Text("몬스터를 만나기 위한 지식 탐험")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("지식의 숲")
                    .font(.title2.bold())
                Text("탐험 경로를 따라가며 지식을 모아 보자!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                mapLegend(
                    color: Color(red: 0.45, green: 0.75, blue: 0.61),
                    title: "완료"
                )
                mapLegend(
                    color: AppTheme.primary,
                    title: "도전 가능"
                )
                mapLegend(
                    color: Color.gray.opacity(0.35),
                    title: "잠김"
                )
            }
            .padding(.vertical, 4)

            // MARK: 탐험 경로와 파트 아이콘
            GeometryReader { geometry in
                let width = geometry.size.width
                let height = CGFloat(mapNodeCount - 1) * 116 + 105

                ZStack(alignment: .topLeading) {
                    // 바깥쪽 탐험 경로
                    Path { path in
                        let points = (0..<mapNodeCount).map { index in
                            CGPoint(
                                x: width * nodeXPosition(index),
                                y: CGFloat(index) * 116 + 48
                            )
                        }
                        guard let first = points.first else {
                            return
                        }
                        path.move(to: first)
                        for index in 1..<points.count {
                            let previous = points[index - 1]
                            let current = points[index]
                            let difference = current.x - previous.x
                            path.addCurve(
                                to: current,
                                control1: CGPoint(
                                    x: previous.x + difference * 0.55,
                                    y: previous.y + 40
                                ),
                                control2: CGPoint(
                                    x: current.x - difference * 0.55,
                                    y: current.y - 40
                                )
                            )
                        }
                    }
                    .stroke(
                        Color(red: 0.78, green: 0.83, blue: 0.89),
                        style: StrokeStyle(
                            lineWidth: 9,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )

                    // 안쪽 점선
                    Path { path in
                        let points = (0..<mapNodeCount).map { index in
                            CGPoint(
                                x: width * nodeXPosition(index),
                                y: CGFloat(index) * 116 + 48
                            )
                        }
                        guard let first = points.first else {
                            return
                        }
                        path.move(to: first)
                        for index in 1..<points.count {
                            let previous = points[index - 1]
                            let current = points[index]
                            let difference = current.x - previous.x
                            path.addCurve(
                                to: current,
                                control1: CGPoint(
                                    x: previous.x + difference * 0.55,
                                    y: previous.y + 40
                                ),
                                control2: CGPoint(
                                    x: current.x - difference * 0.55,
                                    y: current.y - 40
                                )
                            )
                        }
                    }
                    .stroke(
                        .white.opacity(0.8),
                        style: StrokeStyle(
                            lineWidth: 2,
                            lineCap: .round,
                            dash: [4, 8]
                        )
                    )

                    // 파트 아이콘
                    ForEach(1...mapNodeCount, id: \.self) { part in
                        let x = width * nodeXPosition(part - 1)
                        let y = CGFloat(part - 1) * 116 + 48
                        partNode(part: part)
                            .position(x: x, y: y)
                    }

                    // 선택된 파트의 팝업
                    if let selectedPart = selectedPartForPreview {
                        let index = selectedPart - 1
                        let nodeX = width * nodeXPosition(index)
                        let nodeY = CGFloat(index) * 116 + 48
                        let popupWidth: CGFloat = 150
                        let sideGap: CGFloat = 12
                        let popupOffset: CGFloat =
                            nodeX < width / 2
                            ? (56 + sideGap + popupWidth / 2)
                            : -(56 + sideGap + popupWidth / 2)
                        let popupX = nodeX + popupOffset

                        partPopup(part: selectedPart)
                            .frame(width: popupWidth)
                            .position(
                                x: popupX,
                                y: nodeY
                            )
                            .transition(
                                .scale(scale: 0.85)
                                .combined(with: .opacity)
                            )
                            .zIndex(10)
                    }
                }
                .frame(width: width, height: height)
            }
            .frame(
                height: CGFloat(mapNodeCount - 1) * 116 + 105
            )

            if selectedPartForPreview == nil {
                HStack(spacing: 8) {
                    Image(systemName: "hand.tap.fill")
                        .foregroundStyle(AppTheme.primary)
                    Text("탐험 지점을 선택해서 도전을 시작해 봐!")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(14)
                .background(AppTheme.primary.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            if wrongQuestions.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb.fill")
                        .foregroundStyle(.orange)
                    Text("모든 일반 파트에서 틀린 문제가 없다면 최종 오답 도전은 생략돼.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 4)
            }
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    // MARK: - 지그재그 위치
    private func nodeXPosition(_ index: Int) -> CGFloat {
        let positions: [CGFloat] = [
            0.28,
            0.72,
            0.32,
            0.68,
            0.38,
            0.72,
            0.28,
            0.65,
            0.35,
            0.72
        ]
        return positions[index % positions.count]
    }

    // MARK: - 파트 원형 아이콘
    private func partNode(part: Int) -> some View {
        let isFinal = part == finalPartNumber
            && !wrongQuestions.isEmpty
        let unlocked = part <= game.unlockedPart
        let completed = part < game.unlockedPart
        let isSelected = selectedPartForPreview == part

        let nodeColor: Color = {
            if !unlocked {
                return Color.gray.opacity(0.25)
            }
            if isFinal {
                return Color(red: 0.96, green: 0.72, blue: 0.35)
            }
            if completed {
                return Color(red: 0.45, green: 0.75, blue: 0.61)
            }
            return AppTheme.primary
        }()

        let iconName: String = {
            if isFinal {
                return "flag.checkered"
            }
            if !unlocked {
                return "lock.fill"
            }
            if completed {
                return "checkmark"
            }
            return "sparkles"
        }()

        return Button {
            guard unlocked else {
                return
            }
            if selectedPartForPreview == part {
                startPart(part)
            } else {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                    selectedPartForPreview = part
                }
            }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(nodeColor.opacity(0.16))
                        .frame(width: 82, height: 82)
                    Circle()
                        .fill(nodeColor)
                        .frame(width: 66, height: 66)
                    Circle()
                        .stroke(
                            .white.opacity(0.8),
                            lineWidth: 3
                        )
                        .frame(width: 66, height: 66)
                    Image(systemName: iconName)
                        .font(.system(size: 25, weight: .heavy))
                        .foregroundStyle(.white)

                    if isSelected {
                        Circle()
                            .stroke(
                                AppTheme.primary.opacity(0.6),
                                lineWidth: 3
                            )
                            .frame(width: 88, height: 88)
                    }

                    if completed {
                        Image(systemName: "star.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(.yellow)
                            .offset(x: 29, y: -29)
                    }
                }

                Text(
                    isFinal
                        ? "FINAL"
                        : "PART \(part)"
                )
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(
                    unlocked ? AppTheme.primary : .secondary
                )

                Text(
                    isFinal
                        ? "포획 도전"
                        : partTitle(part)
                )
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            .frame(width: 112)
            .scaleEffect(isSelected ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
    }

    // MARK: - 파트 팝업
    private func partPopup(part: Int) -> some View {
        let isFinal = part == finalPartNumber
            && !wrongQuestions.isEmpty
        let count = isFinal
            ? wrongQuestions.count
            : (
                banks.indices.contains(part - 1)
                    ? banks[part - 1].count
                    : 0
            )

        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 5) {
                Image(systemName: isFinal ? "flag.checkered" : "sparkles")
                    .font(.caption2.bold())
                Text(isFinal ? "FINAL CHALLENGE" : "PART \(part)")
                    .font(.system(size: 10, weight: .heavy))
            }
            .foregroundStyle(AppTheme.primary)

            Text(isFinal ? "오답 포획 도전" : partTitle(part))
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
                .lineLimit(1)

            HStack(spacing: 5) {
                Image(systemName: "doc.text")
                    .font(.caption2)
                Text("\(count)개의 문제")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)

            Divider()
                .overlay(AppTheme.primary.opacity(0.12))

            HStack(spacing: 5) {
                Text("한 번 더 눌러 시작")
                    .font(.system(size: 10, weight: .bold))
                Image(systemName: "arrow.right")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(AppTheme.primary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 15)
                .fill(Color.white)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 15)
                .stroke(
                    AppTheme.primary.opacity(0.2),
                    lineWidth: 1
                )
        }
        .shadow(
            color: AppTheme.primary.opacity(0.12),
            radius: 9,
            x: 0,
            y: 4
        )
    }

    // MARK: - 파트 시작
    private func startPart(_ part: Int) {
        game.selectPart(part)
        selectedPartForPreview = nil
        questionIndex = 0
        selectedAnswer = nil
        showAnswerResult = false
        game.showingPartMap = false
    }

    // MARK: - 파트 이름
    private func partTitle(_ part: Int) -> String {
        let titles = [
            "기초 지식",
            "개념 확장",
            "응용 지식",
            "심화 지식",
            "종합 분석"
        ]
        return titles[(part - 1) % titles.count]
    }

    // MARK: - 진행 상태 범례
    private func mapLegend(
        color: Color,
        title: String
    ) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 9, height: 9)
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 문제 풀이 화면
    private var quizView: some View {
        Group {
            if activeQuestions.isEmpty {
                VStack(spacing: 12) {
                    Text("복습할 오답이 없어!")
                        .font(.title2.bold())
                    Text("모든 문제를 맞혔어. 바로 몬스터 포획 단계로 이동하자.")
                        .foregroundStyle(.secondary)
                    Button("포획 단계로 이동") {
                        finishAllParts()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.primary)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            } else {
                let question = activeQuestions[
                    min(questionIndex, activeQuestions.count - 1)
                ]

                VStack(alignment: .leading, spacing: 9) {
                    Button {
                        game.showingPartMap = true
                        selectedPartForPreview = nil
                    } label: {
                        Label(
                            "탐험 지도",
                            systemImage: "chevron.left"
                        )
                        .font(.subheadline.bold())
                    }
                    .buttonStyle(.plain)

                    Text(
                        isFinalReview
                            ? "FINAL · 오답 포획 도전"
                            : "PART \(game.selectedPart) · 지식 탐험"
                    )
                    .font(.title2.bold())

                    Text(
                        isFinalReview
                            ? "틀렸던 문제를 다시 맞히면 최종 포획률이 올라가!"
                            : "이번 파트의 문제를 풀어 보자!"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                    HStack {
                        Text("문제 \(questionIndex + 1) / \(activeQuestions.count)")
                            .font(.headline)
                        Spacer()
                        Text(
                            isFinalReview
                                ? "오답 복습"
                                : "누적 정답 \(mainCorrect)개"
                        )
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.primary)
                    }

                    ProgressView(
                        value: Double(questionIndex),
                        total: Double(max(activeQuestions.count, 1))
                    )
                    .tint(AppTheme.primary)

                    Text(question.prompt)
                        .font(.title3.bold())
                        .padding(.vertical, 2)

                    // 선택지: 오른쪽 아이콘 공간을 항상 확보
                    ForEach(question.choices.indices, id: \.self) { index in
                        Button {
                            guard selectedAnswer == nil else {
                                return
                            }
                            selectedAnswer = index
                            showAnswerResult = true
                            let correct = index == question.answerIndex

                            if isFinalReview {
                                if correct {
                                    finalCorrect += 1
                                }
                            } else {
                                mainAnswered += 1
                                if correct {
                                    mainCorrect += 1
                                } else {
                                    saveWrongQuestion(question)
                                }
                            }

                            game.rewardForAnswer(isCorrect: correct)
                        } label: {
                            HStack(spacing: 8) {
                                Text(question.choices[index])
                                    .font(.body)
                                    .foregroundStyle(.primary)
                                    .frame(
                                        maxWidth: .infinity,
                                        alignment: .leading
                                    )

                                ZStack {
                                    if selectedAnswer == index {
                                        Image(
                                            systemName: index == question.answerIndex
                                                ? "checkmark.circle.fill"
                                                : "xmark.circle.fill"
                                        )
                                        .foregroundStyle(
                                            index == question.answerIndex
                                                ? .green
                                                : .red
                                        )
                                    }
                                }
                                .frame(width: 22, height: 22)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 13))
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedAnswer != nil)
                    }

                    if showAnswerResult {
                        Text(
                            selectedAnswer == question.answerIndex
                                ? "정답이야! ✨"
                                : "아쉽지만 괜찮아. 해설을 확인하고 다음 문제로 가자!"
                        )
                        .font(.subheadline.bold())
                        .foregroundStyle(
                            selectedAnswer == question.answerIndex
                                ? .green
                                : AppTheme.primary
                        )

                        // 해설을 다음 문제 버튼 위에 배치
                        if !question.explanation.isEmpty {
                            Text(question.explanation)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(
                                    maxWidth: .infinity,
                                    alignment: .leading
                                )
                                .padding(10)
                                .background(
                                    AppTheme.primary.opacity(0.06)
                                )
                                .clipShape(
                                    RoundedRectangle(cornerRadius: 12)
                                )
                        }

                        // 다음 문제 버튼
                        Button(
                            questionIndex == activeQuestions.count - 1
                                ? (isFinalReview ? "포획 도전 완료" : "파트 완료")
                                : "다음 문제"
                        ) {
                            if questionIndex == activeQuestions.count - 1 {
                                if isFinalReview ||
                                    (game.selectedPart == ordinaryPartCount &&
                                     wrongQuestions.isEmpty) {
                                    finishAllParts()
                                } else {
                                    game.unlockNextPart()
                                    game.showingPartMap = true
                                    questionIndex = 0
                                    selectedAnswer = nil
                                    showAnswerResult = false
                                }
                            } else {
                                questionIndex += 1
                                selectedAnswer = nil
                                showAnswerResult = false
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 1)
                    }

                    HStack {
                        Label(
                            "정답 +10G",
                            systemImage: "checkmark.circle.fill"
                        )
                        .foregroundStyle(.green)
                        Spacer()
                        Label(
                            "오답 +2G",
                            systemImage: "arrow.uturn.backward.circle.fill"
                        )
                        .foregroundStyle(AppTheme.primary)
                    }
                    .font(.caption.bold())
                    .padding(8)
                    .background(AppTheme.primary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(12)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
        }
    }

    // MARK: - 최종 탐험 결과
    private var resultView: some View {
        let accuracy = min(
            1.0,
            Double(mainCorrect + finalCorrect) /
                Double(max(mainAnswered + wrongQuestions.count, 1))
        )

        return VStack(spacing: 14) {
            Text("🌟")
                .font(.system(size: 65))
            Text("최종 탐험 완료!")
                .font(.title.bold())
            Text(
                "기본 정답률 \(Int(Double(mainCorrect) / Double(max(mainAnswered, 1)) * 100))%"
            )
            .font(.title2.bold())
            .foregroundStyle(AppTheme.primary)
            Text("오답 복습 정답 \(finalCorrect) / \(wrongQuestions.count)개")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("오답 복습 결과가 최종 포획 확률에 반영됐어!")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Button("몬스터 만나러 가기") {
                game.createEncounter(accuracy: accuracy)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.primary)

            Text(game.battleMessage)
                .font(.caption)
                .foregroundStyle(AppTheme.primary)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - 야생 몬스터 포획
    private var encounterView: some View {
        let monster = game.encounter!

        return VStack(spacing: 16) {
            Text("✨ 야생 몬스터 출현!")
                .font(.title2.bold())
            Text(monster.emoji)
                .font(.system(size: 110))
            Text("야생 \(monster.name)이(가) 나타났다!")
                .font(.title3.bold())
            Text(
                "정답률 \(Int(game.lastAccuracy * 100))% · 남은 기회 \(3 - game.failedThrows)회"
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                Text("몬스터볼 선택")
                    .font(.headline)

                ForEach(BallKind.allCases) { ball in
                    Button {
                        game.selectedBall = ball
                    } label: {
                        HStack {
                            Text(ball.emoji + "  " + ball.title)
                            Spacer()
                            Text(
                                "보유 \(game.ballCount(ball))개 · +\(ball.bonus)%"
                            )
                            if game.selectedBall == ball {
                                Image(systemName: "checkmark.circle.fill")
                            }
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .padding()
                        .background(
                            game.selectedBall == ball
                                ? AppTheme.primary.opacity(0.18)
                                : Color.gray.opacity(0.08)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("예상 포획확률")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(game.captureChance)%")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(.green)

            ProgressView(
                value: Double(game.captureChance),
                total: 100
            )
            .tint(.green)

            Button {
                throwBallWithSuspense()
            } label: {
                Label(
                    "몬스터볼 던지기",
                    systemImage: "circle.inset.filled"
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.primary)
            .disabled(
                game.ballCount(game.selectedBall) == 0 || isResolvingThrow
            )

            Text(game.battleMessage)
                .font(.subheadline.bold())
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - 포획 연출
    private var captureSuspenseView: some View {
        VStack(spacing: 22) {
            Text("잡힐까...?")
                .font(.title.bold())
            Text(game.selectedBall.emoji)
                .font(.system(size: 88))
                .offset(x: ballIsShaking ? 10 : -10)
                .animation(
                    .easeInOut(duration: 0.18).repeatForever(autoreverses: true),
                    value: ballIsShaking
                )
            ProgressView()
                .controlSize(.large)
                .tint(AppTheme.primary)
            Text("몬스터볼이 흔들리고 있어")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if let monster = game.encounter {
                Text("\(monster.emoji) \(monster.name)")
                    .font(.headline)
                    .foregroundStyle(AppTheme.primary)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, minHeight: 420)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .onAppear {
            ballIsShaking = true
        }
    }

    private func captureCelebrationView(_ monster: Monster) -> some View {
        VStack(spacing: 18) {
            Spacer(minLength: 12)
            Text(monster.emoji)
                .font(.system(size: 150))
            Text(monster.name)
                .font(.title2.bold())
            Text(monster.rarity.title)
                .font(.subheadline.bold())
                .foregroundStyle(AppTheme.primary)
            Spacer(minLength: 24)

            Text("잡혔습니다!!")
                .font(.largeTitle.bold())

            Button("내가 잡은 몬스터 보러가기") {
                celebratedMonster = nil
                selectedTab = 2
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.primary)
        }
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 520)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func throwBallWithSuspense() {
        guard game.encounter != nil,
              game.ballCount(game.selectedBall) > 0 else {
            return
        }

        isResolvingThrow = true
        ballIsShaking = true

        Task {
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            if case .caught(let monster) = game.throwBall() {
                celebratedMonster = monster
            }
            isResolvingThrow = false
            ballIsShaking = false
        }
    }

    // MARK: - 포획 후 복습
    private var caughtReviewView: some View {
        VStack(spacing: 12) {
            Text("📖 동료 몬스터 복습 훈련")
                .font(.title2.bold())
            Text("복습 기능은 기존처럼 유지돼. 이번 자료의 오답을 확인하고 레벨을 올려 보자.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Button("훈련 완료 · 레벨 올리기") {
                game.completeMonsterReview()
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.primary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - 오답 저장
    private func saveWrongQuestion(_ question: DemoQuestion) {
        guard let id = fileID else {
            return
        }

        var saved = wrongQuestions
        if !saved.contains(where: { $0.prompt == question.prompt }) {
            saved.append(question)
            if let data = try? JSONEncoder().encode(saved) {
                UserDefaults.standard.set(
                    data,
                    forKey: "EDUMONSTER_WRONG_\(id.uuidString)"
                )
            }
        }
    }

    // MARK: - 전체 파트 완료
    private func finishAllParts() {
        sessionFinished = true
        game.finishStudySession(
            correct: mainCorrect + finalCorrect,
            total: max(mainAnswered + wrongQuestions.count, 1)
        )
    }
}
