
import SwiftUI

struct HomeView: View {

    @EnvironmentObject private var game: GameStore

    @Binding var selectedTab: Int

    @State private var showUploadSheet = false
    @State private var studyFiles: [StudyFile] = []

    @State private var isDeleting = false
    @State private var fileToDelete: StudyFile? = nil
    @State private var showDeleteConfirmation = false

    private let metadataKey = "EduMonsterStudyFiles"

    private let gridColumns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var uncaughtStudyFiles: [StudyFile] {
        studyFiles.filter { file in
            file.id == CaptureTest.fileID || !game.isCaught(fileID: file.id)
        }
    }

    var body: some View {

        GeometryReader { geometry in

            let heroHeight = min(
                370,
                max(260, geometry.size.height - 430)
            )

            NavigationStack {

                ScrollView {

                    VStack(alignment: .leading, spacing: 16) {

                        HStack(spacing: 18) {

                            compactStat(
                                icon: "star.fill",
                                value: "LV.\(game.playerLevel)",
                                color: AppTheme.primary
                            )

                            compactStat(
                                icon: "bitcoinsign.circle.fill",
                                value: "\(game.gold)G",
                                color: AppTheme.mint
                            )

                            compactStat(
                                icon: "pawprint.fill",
                                value: "\(game.ownedMonsters.count)",
                                color: AppTheme.pink
                            )
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)

                        favoriteMonsterSection(
                            heroHeight: heroHeight
                        )

                        uploadButton

                        uncaughtMonsterSection
                    }
                    .padding()
                }
                .background(AppTheme.background)
                .toolbar(.hidden, for: .navigationBar)

                .sheet(isPresented: $showUploadSheet) {
                    UploadView()
                }

                .onAppear {
                    loadStudyFiles()
                }

                .onChange(of: showUploadSheet) { _, isPresented in
                    if !isPresented {
                        loadStudyFiles()
                    }
                }

                .alert(
                    "몬스터와 학습 자료를 삭제할까요?",
                    isPresented: $showDeleteConfirmation
                ) {

                    Button("취소", role: .cancel) {
                        fileToDelete = nil
                    }

                    Button("삭제", role: .destructive) {
                        deleteSelectedStudyFile()
                    }

                } message: {

                    Text("연결된 PDF와 생성된 문제, 오답 기록, 학습 진행도가 모두 삭제돼. 삭제 후 복구할 수 없어.")
                }
            }
        }
    }

    // MARK: - 대표 몬스터 영역

    private func favoriteMonsterSection(
        heroHeight: CGFloat
    ) -> some View {

        VStack(alignment: .leading, spacing: 10) {

            HStack {

                Text("나의 메인 몬스터")
                    .font(.title2.bold())

                Spacer()

                if !game.ownedMonsters.isEmpty {

                    Menu {

                        ForEach(game.ownedMonsters) { monster in

                            Button {

                                game.setFavoriteMonster(monster)

                            } label: {

                                Label(
                                    "\(monster.emoji) \(monster.name)",
                                    systemImage: monster.id == game.favoriteMonster?.id
                                        ? "star.fill"
                                        : "star"
                                )
                            }
                        }

                    } label: {

                        Label(
                            "대표 몬스터 선택",
                            systemImage: "arrow.left.arrow.right"
                        )
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.primary)
                    }
                }
            }

            VStack(spacing: 8) {

                ZStack {

                    RoundedRectangle(cornerRadius: 26)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.78, green: 0.83, blue: 0.96),
                                    Color(red: 0.68, green: 0.72, blue: 0.89)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Circle()
                        .fill(.white.opacity(0.16))
                        .frame(
                            width: heroHeight * 0.82,
                            height: heroHeight * 0.82
                        )
                        .offset(
                            x: heroHeight * 0.34,
                            y: -heroHeight * 0.20
                        )

                    Circle()
                        .stroke(.white.opacity(0.20), lineWidth: 2)
                        .frame(
                            width: heroHeight * 0.74,
                            height: heroHeight * 0.74
                        )

                    if let monster = game.favoriteMonster {

                        Text(monster.emoji)
                            .font(
                                .system(
                                    size: heroHeight * 0.76
                                )
                            )
                            .minimumScaleFactor(0.65)
                            .shadow(
                                color: .black.opacity(0.14),
                                radius: 10,
                                y: 7
                            )

                    } else {

                        VStack(spacing: 5) {

                            Text("🥚")
                                .font(
                                    .system(
                                        size: heroHeight * 0.68
                                    )
                                )
                                .shadow(
                                    color: .black.opacity(0.14),
                                    radius: 10,
                                    y: 7
                                )

                            Text("???")
                                .font(.system(size: 20, weight: .heavy))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                }
                .frame(height: heroHeight)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 26))

                if let monster = game.favoriteMonster {

                    VStack(spacing: 3) {

                        Text(monster.name)
                            .font(.headline.bold())
                            .foregroundStyle(.primary)

                        Text("\(monster.rarity.title) 등급  ·  Lv. \(monster.level)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                } else {

                    VStack(spacing: 3) {

                        Text("아직 나의 메인 몬스터가 없어!")
                            .font(.headline.bold())
                            .foregroundStyle(.primary)

                        Text("첫 번째 몬스터를 포획해 동료로 만들어 보자!")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    // MARK: - PDF 등록 버튼

    private var uploadButton: some View {

        Button {
            showUploadSheet = true
        } label: {

            HStack(spacing: 16) {

                Image(systemName: "doc.badge.plus")
                    .font(.system(size: 27, weight: .medium))

                VStack(alignment: .leading, spacing: 4) {

                    Text("새로운 학습 자료 등록")
                        .font(.headline.bold())

                    Text("PDF를 등록하고 몬스터 탐험을 시작해 보자")
                        .font(.caption)
                }

                Spacer(minLength: 0)

                Image(systemName: "arrow.up.doc.fill")
                    .font(.title3)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 17)
            .frame(maxWidth: .infinity, minHeight: 78)
            .background(
                LinearGradient(
                    colors: [
                        AppTheme.primary,
                        Color(red: 0.57, green: 0.65, blue: 0.84)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 미포획 몬스터 영역

    private var uncaughtMonsterSection: some View {

        VStack(alignment: .leading, spacing: 12) {

            HStack {

                Text("아직 만나지 못한 몬스터")
                    .font(.title2.bold())

                Spacer()

                Button {

                    isDeleting.toggle()

                } label: {

                    Image(systemName: isDeleting ? "xmark" : "trash")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(
                            isDeleting ? AppTheme.primary : .secondary
                        )
                        .padding(7)
                }
                .buttonStyle(.plain)
                .disabled(uncaughtStudyFiles.isEmpty)
            }

            Text(
                isDeleting
                ? "삭제할 몬스터를 선택해 줘."
                : "학습 자료마다 한 마리의 몬스터가 기다리고 있어!"
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            if uncaughtStudyFiles.isEmpty {

                Text("아직 탐험할 학습 자료가 없어. PDF를 등록해 보자!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

            } else {

                LazyVGrid(columns: gridColumns, spacing: 10) {

                    ForEach(uncaughtStudyFiles) { file in

                        monsterCard(file: file)
                    }
                }
            }
        }
    }

    // MARK: - 몬스터 카드

    private func monsterCard(file: StudyFile) -> some View {

        let monster = game.monsterPreview(for: file.id)
        let progress = game.progress(for: file.id)

        return Button {

            if isDeleting {

                fileToDelete = file
                showDeleteConfirmation = true

            } else if file.id == CaptureTest.fileID {

                game.startCaptureTest()
                selectedTab = 1

            } else {

                game.openStudyFile(file)
                selectedTab = 1
            }

        } label: {

            HStack(spacing: 8) {

                Text(monster.emoji)
                    .font(.system(size: 34))
                    .frame(width: 48, height: 58)
                    .background(AppTheme.primaryLight)
                    .clipShape(RoundedRectangle(cornerRadius: 11))

                VStack(alignment: .leading, spacing: 4) {

                    Text(
                        file.id == CaptureTest.fileID
                            ? CaptureTest.displayName
                            : monster.name
                    )
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    ProgressView(
                        value: Double(progress),
                        total: 100
                    )
                    .tint(AppTheme.primary)

                    Text("진행률 \(progress)%")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(8)
            .frame(
                maxWidth: .infinity,
                minHeight: 72,
                alignment: .leading
            )
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(
                        isDeleting ? Color.red.opacity(0.65) : AppTheme.border,
                        lineWidth: isDeleting ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - PDF 목록 불러오기

    private func loadStudyFiles() {

        CaptureTest.ensureRegistered()

        guard
            let refreshed = UserDefaults.standard.data(forKey: metadataKey),
            let files = try? JSONDecoder().decode([StudyFile].self, from: refreshed)
        else {
            studyFiles = []
            return
        }

        studyFiles = files.filter {
            $0.id == CaptureTest.fileID ||
            (
                $0.isPDF &&
                FileManager.default.fileExists(atPath: $0.url.path)
            )
        }
    }

    // MARK: - 학습 자료 삭제

    private func deleteSelectedStudyFile() {

        guard let file = fileToDelete else {
            return
        }

        try? FileManager.default.removeItem(at: file.url)

        let updatedFiles = studyFiles.filter {
            $0.id != file.id
        }

        if let data = try? JSONEncoder().encode(updatedFiles) {
            UserDefaults.standard.set(data, forKey: metadataKey)
        }

        studyFiles = updatedFiles

        CaptureTest.markRemovedIfNeeded(file)

        game.deleteStudyFile(fileID: file.id)

        fileToDelete = nil

        if uncaughtStudyFiles.isEmpty {
            isDeleting = false
        }
    }

    // MARK: - 상단 능력치

    private func compactStat(
        icon: String,
        value: String,
        color: Color
    ) -> some View {

        HStack(spacing: 5) {

            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.system(size: 15, weight: .semibold))

            Text(value)
                .font(.subheadline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 5)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 재화 카드

struct CurrencyCard: View {

    let title: String
    let amount: String
    let icon: String

    var body: some View {

        VStack(alignment: .leading, spacing: 8) {

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("\(icon) \(amount)")
                .font(.title3.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
