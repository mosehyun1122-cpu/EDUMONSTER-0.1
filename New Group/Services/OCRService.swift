import Foundation
import Vision
import PDFKit
import UIKit

nonisolated struct OCRService {
    static func extractText(url: URL, isPDF: Bool) -> String {
        if isPDF {
            return extractPDFText(url: url)
        } else {
            return extractImageText(url: url)
        }
    }
    // PDF는 먼저 내장 텍스트를 추출하고,
    // 글자가 없는 페이지는 OCR로 읽는다.
    private static func extractPDFText(url: URL) -> String {
        guard let document = PDFDocument(url: url) else {
            return ""
        }
        var results: [String] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else {
                continue
            }
            let pageText = page.string?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !pageText.isEmpty {
                results.append(
                    "===== \(index + 1)페이지 =====\n\(pageText)"
                )
            } else {
                // 스캔된 PDF 페이지라면 OCR 실행
                let image = page.thumbnail(
                    of: CGSize(width: 1800, height: 2400),
                    for: .mediaBox
                )
                if let cgImage = image.cgImage {
                    let text = recognizeText(from: cgImage)
                    if !text.isEmpty {
                        results.append(
                            "===== \(index + 1)페이지 =====\n\(text)"
                        )
                    }
                }
            }
        }
        return results.joined(separator: "\n\n")
    }
    // 사진 파일 OCR
    private static func extractImageText(url: URL) -> String {
        guard let image = UIImage(contentsOfFile: url.path),
              let cgImage = image.cgImage else {
            return ""
        }
        return recognizeText(from: cgImage)
    }
    // Vision 글자 인식
    private static func recognizeText(from image: CGImage) -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["ko-KR", "en-US"]
        request.usesLanguageCorrection = true
        do {
            let handler = VNImageRequestHandler(
                cgImage: image,
                options: [:]
            )
            try handler.perform([request])
            return (request.results ?? [])
                .compactMap {
                    $0.topCandidates(1).first?.string
                }
                .joined(separator: "\n")
        } catch {
            print("OCR 오류: \(error)")
            return ""
        }
    }
}
