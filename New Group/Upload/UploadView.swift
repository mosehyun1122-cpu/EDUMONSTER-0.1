
import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import PDFKit

struct UploadView: View {

    @State private var files: [StudyFile] = []
    @State private var searchText = ""
    @State private var showPDFPicker = false
    @State private var showPhotoPicker = false
    @State private var showAddOptions = false
    @State private var photoItem: PhotosPickerItem?
    @State private var previewFile: StudyFile?
    @State private var isSelecting = false
    @State private var selectedIDs: Set<UUID> = []
    @State private var newestFirst = true
    @State private var analysisFile: StudyFile?

    private let metadataKey = "EduMonsterStudyFiles"
    private let cream = AppTheme.background
    private let orange = AppTheme.primary

    private var displayedFiles: [StudyFile] {

        let filtered = files.filter {
            searchText.isEmpty ||
            $0.name.localizedCaseInsensitiveContains(searchText)
        }

        return filtered.sorted {
            newestFirst ? $0.date > $1.date : $0.date < $1.date
        }
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {

        ZStack {

            cream.ignoresSafeArea()

            ScrollView {

                VStack(alignment: .leading, spacing: 20) {

                    // 화면 제목
                    VStack(alignment: .leading, spacing: 5) {

                        Text("탐험 기록 보관소")
                            .font(.system(size: 25, weight: .bold))
                            .foregroundStyle(Color.black.opacity(0.85))

                        Text("모험에 필요한 지식의 기록을 모아보자!")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // 자료 추가 버튼
                    Button {

                        showAddOptions = true

                    } label: {

                        HStack(spacing: 14) {

                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(orange)

                            VStack(alignment: .leading, spacing: 4) {

                                Text("새로운 탐험 기록 가져오기")
                                    .font(.headline)
                                    .foregroundStyle(.primary)

                                Text("PDF 또는 사진으로 탐험 기록을 등록해 보자.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .shadow(color: .black.opacity(0.04), radius: 5, y: 3)
                    }
                    .buttonStyle(.plain)

                    // 검색 및 정렬
                    HStack(spacing: 10) {

                        HStack {

                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(.secondary)

                            TextField("탐험 기록 검색", text: $searchText)
                        }
                        .padding(12)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        Button {

                            newestFirst.toggle()

                        } label: {

                            Image(systemName: "arrow.up.arrow.down")
                                .font(.headline)
                                .foregroundStyle(orange)
                                .frame(width: 46, height: 46)
                                .background(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // 등록 자료 제목
                    HStack {

                        Text("보관 중인 탐험 기록")
                            .font(.headline)

                        Spacer()

                        Text("\(files.count)개")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Button(isSelecting ? "완료" : "선택") {

                            isSelecting.toggle()
                            selectedIDs.removeAll()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(orange)
                    }

                    // 자료 목록
                    if displayedFiles.isEmpty {

                        VStack(spacing: 12) {

                            Image(systemName: "folder")
                                .font(.system(size: 42))
                                .foregroundStyle(orange.opacity(0.7))

                            Text(
                                searchText.isEmpty
                                ? "아직 발견한 탐험 기록이 없어!"
                                : "일치하는 탐험 기록을 찾지 못했어."
                            )
                            .font(.subheadline.weight(.medium))

                            Text("새로운 기록을 가져와 탐험을 시작해 보자!")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 55)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18))

                    } else {

                        LazyVGrid(columns: columns, spacing: 14) {

                            ForEach(displayedFiles) { file in

                                VStack(spacing: 8) {

                                    // PDF 카드 클릭 → AI 분석 화면
                                    Button {

                                        if isSelecting {

                                            if selectedIDs.contains(file.id) {
                                                selectedIDs.remove(file.id)
                                            } else {
                                                selectedIDs.insert(file.id)
                                            }

                                        } else {

                                            analysisFile = file
                                        }

                                    } label: {

                                        VStack(alignment: .leading, spacing: 9) {

                                            DocumentThumbnail(file: file)
                                                .frame(height: 145)
                                                .frame(maxWidth: .infinity)
                                                .background(AppTheme.primaryLight)
                                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                                .overlay(alignment: .topTrailing) {

                                                    if isSelecting {

                                                        Image(
                                                            systemName: selectedIDs.contains(file.id)
                                                            ? "checkmark.circle.fill"
                                                            : "circle"
                                                        )
                                                        .font(.title2)
                                                        .foregroundStyle(orange)
                                                        .padding(8)
                                                    }
                                                }

                                            Text(file.name)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)

                                            HStack(spacing: 5) {

                                                Image(systemName: file.isPDF ? "doc.fill" : "photo")

                                                Text(file.isPDF ? "PDF" : "사진")

                                                Text("·")

                                                Text(
                                                    file.date.formatted(
                                                        date: .numeric,
                                                        time: .omitted
                                                    )
                                                )
                                            }
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        }
                                        .padding(10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 17))
                                        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
                                    }
                                    .buttonStyle(.plain)

                                    // 작은 PDF 미리보기 버튼
                                    if !isSelecting {

                                        Button {

                                            previewFile = file

                                        } label: {

                                            Label(
                                                "PDF 미리보기",
                                                systemImage: "doc.text.magnifyingglass"
                                            )
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(orange)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 9)
                                            .background(.white)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                            .overlay {
                                                RoundedRectangle(cornerRadius: 10)
                                                    .stroke(orange.opacity(0.2), lineWidth: 1)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    // 선택한 자료 삭제
                    if isSelecting && !selectedIDs.isEmpty {

                        Button(role: .destructive) {

                            deleteSelectedFiles()

                        } label: {

                            Label(
                                "선택한 탐험 기록 삭제",
                                systemImage: "trash"
                            )
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
                .padding(18)
            }
        }
        .navigationTitle("탐험 기록 보관소")
        .navigationBarTitleDisplayMode(.inline)

        .confirmationDialog(
            "탐험 기록 가져오기",
            isPresented: $showAddOptions,
            titleVisibility: .visible
        ) {

            Button("PDF 파일 가져오기") {
                showPDFPicker = true
            }

            Button("사진 가져오기") {
                showPhotoPicker = true
            }

            Button("취소", role: .cancel) {}
        }

        .fileImporter(
            isPresented: $showPDFPicker,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: true
        ) { result in
            importPDFs(result)
        }

        .photosPicker(
            isPresented: $showPhotoPicker,
            selection: $photoItem,
            matching: .images
        )

        .onChange(of: photoItem) { _, item in

            guard let item else { return }

            Task {

                if let data = try? await item.loadTransferable(type: Data.self) {

                    await MainActor.run {

                        saveFile(
                            data: data,
                            name: "사진 \(Date().formatted(date: .numeric, time: .omitted))",
                            ext: "jpg",
                            isPDF: false
                        )
                    }
                }

                photoItem = nil
            }
        }

        // PDF 미리보기
        .sheet(item: $previewFile) { file in

            QuickLookPreview(url: file.url)
                .ignoresSafeArea()
        }

        // AI 분석 화면
        .sheet(item: $analysisFile) { file in

            AnalysisView(file: file)
        }

        .onAppear {
            loadFiles()
        }
    }

    // MARK: - PDF 가져오기

    private func importPDFs(_ result: Result<[URL], Error>) {

        guard case .success(let urls) = result else { return }

        for url in urls {

            let accessed = url.startAccessingSecurityScopedResource()

            defer {
                if accessed {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            if let data = try? Data(contentsOf: url) {

                saveFile(
                    data: data,
                    name: url.deletingPathExtension().lastPathComponent,
                    ext: "pdf",
                    isPDF: true
                )
            }
        }
    }

    // MARK: - 파일 저장

    private func saveFile(
        data: Data,
        name: String,
        ext: String,
        isPDF: Bool
    ) {

        let fileName = "\(UUID().uuidString).\(ext)"

        let url = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent(fileName)

        do {

            try data.write(to: url)

            let file = StudyFile(
                id: UUID(),
                name: name,
                fileName: fileName,
                date: Date(),
                isPDF: isPDF
            )

            files.insert(file, at: 0)
            saveMetadata()

        } catch {

            print("파일 저장 실패: \(error)")
        }
    }

    // MARK: - 파일 목록 불러오기

    private func loadFiles() {

        guard
            let data = UserDefaults.standard.data(forKey: metadataKey),
            let saved = try? JSONDecoder().decode([StudyFile].self, from: data)
        else {
            return
        }

        files = saved.filter {
            FileManager.default.fileExists(atPath: $0.url.path)
        }
    }

    // MARK: - 메타데이터 저장

    private func saveMetadata() {

        if let data = try? JSONEncoder().encode(files) {

            UserDefaults.standard.set(data, forKey: metadataKey)
        }
    }

    // MARK: - 파일 삭제

    private func deleteSelectedFiles() {

        for file in files where selectedIDs.contains(file.id) {

            try? FileManager.default.removeItem(at: file.url)
        }

        files.removeAll {
            selectedIDs.contains($0.id)
        }

        selectedIDs.removeAll()

        saveMetadata()
    }
}
