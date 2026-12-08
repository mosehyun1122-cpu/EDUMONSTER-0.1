
import SwiftUI

struct MonsterDetailView: View {

    @EnvironmentObject private var game: GameStore

    let monsterID: UUID

    @State private var showFeedAlert = false
    @State private var feedAlertMessage = ""
    @State private var showFoodPicker = false

    @State private var isReviewMenuExpanded = false
    @State private var showReview = false
    @State private var selectedReviewMode = "all"

    @State private var showPDFPreview = false
    @State private var showStory = false

    private var monster: Monster? {
        game.ownedMonsters.first { $0.id == monsterID }
    }

    private var linkedStudyFile: StudyFile? {

        guard let fileID = monster?.studyFileID,
              let data = UserDefaults.standard.data(
                forKey: "EduMonsterStudyFiles"
              ),
              let files = try? JSONDecoder().decode(
                [StudyFile].self,
                from: data
              ) else {
            return nil
        }

        return files.first { $0.id == fileID }
    }

    var body: some View {

        Group {

            if let monster = monster {

                ScrollView {

                    VStack(spacing: 22) {

                        monsterCard(monster)

                        reviewSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 30)
                }
                .background(
                    Color(
                        red: 0.965,
                        green: 0.957,
                        blue: 0.992
                    )
                    .ignoresSafeArea()
                )
                .navigationTitle("몬스터 상세")
                .navigationBarTitleDisplayMode(.inline)

                .onAppear {
                    game.refreshDailySatiety()
                }

                .alert("알림", isPresented: $showFeedAlert) {

                    Button("확인", role: .cancel) { }

                } message: {

                    Text(feedAlertMessage)
                }

                .confirmationDialog(
                    "몬스터에게 먹일 간식",
                    isPresented: $showFoodPicker,
                    titleVisibility: .visible
                ) {

                    Button(
                        "🍖 전용 간식 · 보유 \(monster.exclusiveSnackCount)개 · 포만감 +5"
                    ) {

                        let success = game.feedMonsterWithExclusiveSnack(
                            monsterID
                        )

                        showFeedResult(success: success)
                    }

                    ForEach(MonsterFood.allCases) { food in

                        Button(
                            "\(food.emoji) \(food.title) · 보유 \(game.sharedFoodCount(food))개 · 포만감 +\(food.satietyValue)"
                        ) {

                            let success = game.feedMonster(
                                monsterID,
                                food: food
                            )

                            showFeedResult(success: success)
                        }
                    }

                    Button("취소", role: .cancel) { }

                } message: {

                    Text("먹이를 선택해 몬스터의 포만감을 올려 보자. 포만감 100을 달성하면 EXP +50을 받을 수 있어.")
                }

                .sheet(isPresented: $showPDFPreview) {

                    if let file = linkedStudyFile {
                        QuickLookPreview(url: file.url)
                    }
                }

                .sheet(isPresented: $showStory) {

                    NavigationStack {
                        MonsterStoryView(monster: monster)
                    }
                }

                .navigationDestination(isPresented: $showReview) {

                    MonsterReviewView(
                        monsterID: monsterID,
                        mode: selectedReviewMode
                    )
                }

            } else {

                ContentUnavailableView(
                    "몬스터를 찾을 수 없어",
                    systemImage: "pawprint",
                    description: Text("몬스터 정보를 불러오지 못했어.")
                )
            }
        }
    }

    // MARK: - 먹이 결과 표시

    private func showFeedResult(success: Bool) {

        feedAlertMessage = game.battleMessage

        if !success && feedAlertMessage.isEmpty {
            feedAlertMessage = "간식을 먹일 수 없어."
        }

        showFeedAlert = true
    }

    // MARK: - 몬스터 카드

    private func monsterCard(_ monster: Monster) -> some View {

        VStack(spacing: 0) {

            // 몬스터 이미지 및 아이콘 영역

            ZStack {

                VStack(spacing: 12) {

                    Text(monster.emoji)
                        .font(.system(size: 125))
                        .minimumScaleFactor(0.8)

                    HStack(spacing: 10) {

                        Text(monster.name)
                            .font(.title2)
                            .fontWeight(.bold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text(monster.rarity.title)
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.purple)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.purple.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 25)
                .padding(.bottom, 22)

                // 스토리 및 먹이 아이콘

                VStack(spacing: 10) {

                    Button {
                        showStory = true
                    } label: {

                        Image(systemName: "book.closed.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 43, height: 43)
                            .background(AppTheme.primary)
                            .clipShape(Circle())
                    }

                    Button {
                        showFoodPicker = true
                    } label: {

                        ZStack(alignment: .topTrailing) {

                            Image(systemName: "fork.knife")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 43, height: 43)
                                .background(AppTheme.primary)
                                .clipShape(Circle())

                            Text("\(monster.exclusiveSnackCount)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(5)
                                .background(Color.red)
                                .clipShape(Circle())
                                .offset(x: 5, y: -5)
                        }
                    }
                }
                .padding(15)
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .bottomTrailing
                )
            }

            // MARK: 포만감 영역

            VStack(alignment: .leading, spacing: 10) {

                HStack {

                    Text("포만감")
                        .font(.subheadline)
                        .fontWeight(.bold)

                    Spacer()

                    Text("\(monster.satiety) / 100")
                        .font(.subheadline.bold())
                        .foregroundColor(.orange)
                }

                GeometryReader { geometry in

                    ZStack(alignment: .leading) {

                        Capsule()
                            .fill(Color.gray.opacity(0.15))

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.orange, .pink],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(
                                width: geometry.size.width
                                * CGFloat(monster.satiety) / 100
                            )
                    }
                }
                .frame(height: 10)

                HStack {

                    Text("전용 간식 🍖 \(monster.exclusiveSnackCount)개")

                    Spacer()

                    Text(
                        "공용 간식 \(MonsterFood.allCases.reduce(0) { $0 + game.sharedFoodCount($1) })개"
                    )
                }
                .font(.caption)
                .foregroundColor(.secondary)

                Text("포만감 100 달성 시 EXP +50")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)

            // MARK: 레벨 및 경험치 영역

            VStack(spacing: 8) {

                HStack {

                    Text("Lv. \(monster.level)")
                        .font(.subheadline)
                        .fontWeight(.bold)

                    Spacer()

                    Text(
                        "\(monster.exp) / \(monster.requiredExp) EXP"
                    )
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                GeometryReader { geometry in

                    ZStack(alignment: .leading) {

                        Capsule()
                            .fill(Color.gray.opacity(0.15))

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(
                                width: geometry.size.width
                                * monster.expProgress
                            )
                    }
                }
                .frame(height: 11)
            }
            .padding(.horizontal, 18)
            .padding(.top, 15)
            .padding(.bottom, 20)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 25))
    }

    // MARK: - 몬스터 훈련

    private var reviewSection: some View {

        VStack(alignment: .leading, spacing: 15) {

            HStack {

                VStack(alignment: .leading, spacing: 4) {

                    Text("몬스터 훈련")
                        .font(.title3)
                        .fontWeight(.bold)

                    Text("문제를 풀고 몬스터를 성장시켜 보자!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button {
                    openPDFPreview()
                } label: {

                    HStack(spacing: 5) {

                        Image(systemName: "doc.text")

                        Text("PDF 미리보기")
                    }
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.primary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 9)
                    .background(AppTheme.primary.opacity(0.09))
                    .clipShape(Capsule())
                }
            }

            if isReviewMenuExpanded {

                VStack(spacing: 9) {

                    reviewOption(
                        title: "틀린 문제 복습",
                        subtitle: "틀렸던 문제를 다시 풀어보자",
                        icon: "arrow.counterclockwise"
                    ) {
                        startReview(mode: "wrong")
                    }

                    reviewOption(
                        title: "전체 문제 복습",
                        subtitle: "학습했던 모든 문제를 다시 풀어보자",
                        icon: "book.fill"
                    ) {
                        startReview(mode: "all")
                    }
                }
                .transition(
                    .move(edge: .top).combined(with: .opacity)
                )
            }

            Button {

                withAnimation(.spring(response: 0.3)) {
                    isReviewMenuExpanded.toggle()
                }

            } label: {

                HStack {

                    Image(systemName: "dumbbell.fill")

                    Text(
                        isReviewMenuExpanded
                        ? "훈련 방식 선택하기"
                        : "복습 시작하기"
                    )
                    .fontWeight(.bold)

                    Spacer()

                    Image(
                        systemName: isReviewMenuExpanded
                        ? "chevron.up"
                        : "chevron.down"
                    )
                }
                .foregroundColor(.white)
                .padding()
                .background(AppTheme.primary)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    // MARK: - 복습 옵션

    private func reviewOption(
        title: String,
        subtitle: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            HStack(spacing: 12) {

                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(AppTheme.primary)
                    .frame(width: 40, height: 40)
                    .background(AppTheme.primary.opacity(0.09))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 3) {

                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(12)
            .background(Color.gray.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - 복습 시작

    private func startReview(mode: String) {

        selectedReviewMode = mode
        isReviewMenuExpanded = false
        showReview = true
    }

    // MARK: - PDF 미리보기

    private func openPDFPreview() {

        guard let file = linkedStudyFile else {

            feedAlertMessage = "연결된 학습 자료를 찾을 수 없어."
            showFeedAlert = true

            return
        }

        guard FileManager.default.fileExists(atPath: file.url.path) else {

            feedAlertMessage = "PDF 파일을 찾을 수 없어."
            showFeedAlert = true

            return
        }

        showPDFPreview = true
    }
}
