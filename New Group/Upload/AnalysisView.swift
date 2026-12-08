
import SwiftUI
import PDFKit
import Vision
import UIKit

struct AnalysisView: View {

    @EnvironmentObject private var game: GameStore

    let file: StudyFile

    @State private var isAnalyzing = false
    @State private var extractedText = ""
    @State private var isGeneratingQuestions = false
    @State private var aiStatusMessage = ""
    @State private var showAIAlert = false
    @State private var hasExtractedText = false

    // 난이도 설정
    @State private var selectedDifficulty: StudyDifficulty = .medium
    @State private var showDifficultyOptions = false

    private let orange = AppTheme.primary

    var body: some View {

        NavigationStack {

            ZStack {

                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {

                    VStack(alignment: .leading, spacing: 18) {

                        // 파일 정보
                        VStack(alignment: .leading, spacing: 6) {

                            Text(file.name)
                                .font(.title2.bold())

                            Text(file.isPDF ? "PDF 탐험 기록" : "사진 탐험 기록")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        // 메인 버튼
                        Button {

                            if hasExtractedText {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    showDifficultyOptions.toggle()
                                }
                            } else {
                                analyzeFile()
                            }

                        } label: {

                            HStack(spacing: 10) {

                                if isAnalyzing || isGeneratingQuestions {

                                    ProgressView()
                                        .tint(.white)

                                } else {

                                    Image(
                                        systemName: hasExtractedText
                                        ? "brain.head.profile"
                                        : "sparkles"
                                    )
                                }

                                Text(buttonTitle)
                            }
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 19)
                            .background(
                                hasExtractedText
                                ? Color(red: 0.48, green: 0.43, blue: 0.76)
                                : orange
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(
                                color: .black.opacity(0.08),
                                radius: 5,
                                y: 3
                            )
                        }
                        .disabled(isAnalyzing || isGeneratingQuestions)

                        // AI 문제 생성 버튼을 눌렀을 때만 난이도 설정 표시
                        if hasExtractedText && showDifficultyOptions {

                            difficultySelectionView
                                .transition(
                                    .move(edge: .top)
                                    .combined(with: .opacity)
                                )
                        }

                        // 발견한 지식의 기록
                        VStack(alignment: .leading, spacing: 12) {

                            HStack {

                                Text("발견한 지식의 기록")
                                    .font(.headline)

                                Spacer()

                                if hasExtractedText {

                                    Button {

                                        UIPasteboard.general.string = extractedText

                                    } label: {

                                        Image(systemName: "doc.on.doc")
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundStyle(orange)
                                            .padding(7)
                                            .background(AppTheme.primaryLight)
                                            .clipShape(Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("발견한 지식 복사하기")
                                }
                            }

                            if extractedText.isEmpty {

                                Text("아직 발견한 지식이 없어. 위 버튼을 눌러 기록을 살펴보자!")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 25)

                            } else {

                                Text(extractedText)
                                    .font(.body)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(16)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 17))
                    }
                    .padding(18)
                }
            }
            .onAppear {
                game.setActiveStudyFile(file.id)
            }
            .alert(
                "AI 문제 생성",
                isPresented: $showAIAlert
            ) {

                Button("확인", role: .cancel) {}

            } message: {

                Text(aiStatusMessage)
            }
            .navigationTitle("몬스터 흔적 추적")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - 버튼 문구

    private var buttonTitle: String {

        if isAnalyzing {
            return "몬스터의 흔적을 추적하는 중..."
        }

        if isGeneratingQuestions {
            return "AI가 문제를 만드는 중..."
        }

        if hasExtractedText {
            return "AI 문제 생성하기"
        }

        return "탐험 기록 살펴보기"
    }

    // MARK: - 난이도 선택 화면

    private var difficultySelectionView: some View {

        VStack(alignment: .leading, spacing: 14) {

            HStack {

                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(orange)

                Text("탐험 난이도 설정")
                    .font(.headline)

                Spacer()

                Button {

                    withAnimation {
                        showDifficultyOptions = false
                    }

                } label: {

                    Image(systemName: "xmark")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .padding(7)
                        .background(Color.gray.opacity(0.1))
                        .clipShape(Circle())
                }
            }

            Text("도전할 난이도를 선택해 줘!")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(StudyDifficulty.allCases) { difficulty in

                Button {

                    selectedDifficulty = difficulty

                } label: {

                    HStack(spacing: 12) {

                        Image(systemName: difficulty.icon)
                            .font(.system(size: 22))
                            .foregroundStyle(difficulty.color)
                            .frame(width: 42, height: 42)
                            .background(difficulty.color.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 4) {

                            HStack(spacing: 7) {

                                Text(difficulty.title)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)

                                Text(difficulty.monsterTitle)
                                    .font(.caption.bold())
                                    .foregroundStyle(difficulty.color)
                            }

                            Text(difficulty.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(
                            systemName: selectedDifficulty == difficulty
                            ? "checkmark.circle.fill"
                            : "circle"
                        )
                        .font(.title3)
                        .foregroundStyle(
                            selectedDifficulty == difficulty
                            ? orange
                            : Color.gray.opacity(0.35)
                        )
                    }
                    .padding(12)
                    .background(
                        selectedDifficulty == difficulty
                        ? orange.opacity(0.09)
                        : Color.white
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                    .overlay {

                        RoundedRectangle(cornerRadius: 13)
                            .stroke(
                                selectedDifficulty == difficulty
                                ? orange
                                : Color.gray.opacity(0.12),
                                lineWidth: selectedDifficulty == difficulty ? 1.5 : 1
                            )
                    }
                }
                .buttonStyle(.plain)
                .disabled(isGeneratingQuestions)
            }

            // 선택한 난이도로 문제 생성
            Button {

                generateAIQuestions()

            } label: {

                HStack(spacing: 8) {

                    Image(systemName: "sparkles")

                    Text("\(selectedDifficulty.title) 난이도로 문제 생성하기")
                }
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(orange)
                .clipShape(RoundedRectangle(cornerRadius: 13))
            }
            .disabled(isGeneratingQuestions)
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .overlay {

            RoundedRectangle(cornerRadius: 17)
                .stroke(orange.opacity(0.15), lineWidth: 1)
        }
    }

    // MARK: - AI 문제 생성

    private func generateAIQuestions() {

        guard hasExtractedText,
              !extractedText.isEmpty else {
            return
        }

        let difficulty = selectedDifficulty

        isGeneratingQuestions = true
        aiStatusMessage = ""

        Task {

            do {

                let generatedParts = try await AIQuestionService.generateAllParts(
                    from: extractedText,
                    difficulty: difficulty
                )

                let data = try JSONEncoder().encode(generatedParts)

                UserDefaults.standard.set(
                    data,
                    forKey: "EDUMONSTER_AI_PARTS_\(file.id.uuidString)"
                )

                UserDefaults.standard.removeObject(
                    forKey: "EDUMONSTER_WRONG_\(file.id.uuidString)"
                )

                // PDF별 난이도 저장
                UserDefaults.standard.set(
                    difficulty.rawValue,
                    forKey: "EDUMONSTER_STUDY_DIFFICULTY_\(file.id.uuidString)"
                )

                // PDF별 몬스터 등급 저장
                UserDefaults.standard.set(
                    difficulty.monsterRarityRawValue,
                    forKey: "EDUMONSTER_MONSTER_RARITY_\(file.id.uuidString)"
                )

                aiStatusMessage = """

                PDF 분석 및 문제 생성 완료!

                선택 난이도: \(difficulty.title)
                예상 몬스터 등급: \(difficulty.monsterTitle)

                총 \(generatedParts.count)개 파트,
                \(generatedParts.reduce(0) { $0 + $1.count })개 문제가 생성됐어.

                탐험 탭에서 시작해 줘.
                """

                showDifficultyOptions = false

            } catch {

                aiStatusMessage = """

                문제 생성에 실패했어.

                \(error.localizedDescription)
                """
            }

            isGeneratingQuestions = false
            showAIAlert = true
        }
    }

    // MARK: - 탐험 기록 분석

    private func analyzeFile() {

        let url = file.url
        let isPDF = file.isPDF

        isAnalyzing = true
        hasExtractedText = false
        extractedText = ""
        showDifficultyOptions = false

        Task {

            let result = OCRService.extractText(
                url: url,
                isPDF: isPDF
            )

            if result.isEmpty {

                extractedText = "탐험 기록에서 지식의 흔적을 찾지 못했어. 글자가 선명한지 확인해 줘."
                hasExtractedText = false

            } else {

                extractedText = result
                hasExtractedText = true
            }

            isAnalyzing = false
        }
    }
}
