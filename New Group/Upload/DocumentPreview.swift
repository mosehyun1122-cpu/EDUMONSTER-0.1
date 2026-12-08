import SwiftUI
import QuickLook
import PDFKit

struct DocumentThumbnail: View {
    let file: StudyFile

    var body: some View {
        Group {
            if file.isPDF {
                if let document = PDFDocument(url: file.url),
                   let page = document.page(at: 0) {
                    Image(uiImage: page.thumbnail(
                        of: CGSize(width: 300, height: 380),
                        for: .mediaBox
                    ))
                    .resizable()
                    .scaledToFit()
                } else {
                    placeholder
                }
            } else if let image = UIImage(contentsOfFile: file.url.path) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                placeholder
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.secondarySystemBackground))
    }

    private var placeholder: some View {
        VStack(spacing: 10) {
            Image(systemName: file.isPDF ? "doc.pdf" : "photo")
                .font(.system(size: 40))
            Text(file.isPDF ? "PDF" : "사진")
                .font(.caption)
        }
        .foregroundStyle(.secondary)
    }
}

struct QuickLookPreview: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(
        _ controller: QLPreviewController,
        context: Context
    ) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url)
    }
    class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL

        init(url: URL) {
            self.url = url
        }

        func numberOfPreviewItems(
            in controller: QLPreviewController
        ) -> Int {
            1
        }

        func previewController(
            _ controller: QLPreviewController,
            previewItemAt index: Int
        ) -> QLPreviewItem {
            url as NSURL
        }
    }
}
