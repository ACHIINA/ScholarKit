import Vision
import UIKit
import PDFKit

struct VisionService {
    // UIImage から日本語・英語のテキストを OCR する
    static func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else { throw VisionError.invalidImage }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error { continuation.resume(throwing: error); return }
                let text = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: "\n") ?? ""
                continuation.resume(returning: text)
            }
            request.recognitionLanguages = ["ja-JP", "en-US"]
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    // PDF の最初のページをサムネイル画像に変換
    static func pdfThumbnail(url: URL, size: CGSize = CGSize(width: 200, height: 280)) -> UIImage? {
        guard let doc = PDFDocument(url: url),
              let page = doc.page(at: 0) else { return nil }
        return page.thumbnail(of: size, for: .mediaBox)
    }

    // PDF からテキストを全ページ抽出
    static func extractText(from url: URL) -> String {
        guard let doc = PDFDocument(url: url) else { return "" }
        return (0..<doc.pageCount)
            .compactMap { doc.page(at: $0)?.string }
            .joined(separator: "\n")
    }

    // MARK: - Batch OCR

    /// 複数画像を順番に OCR してページ区切りつきテキストを返す
    static func ocrBatch(
        images: [UIImage],
        progress: ((Int, Int) -> Void)? = nil
    ) async -> String {
        var pages: [String] = []
        for (i, image) in images.enumerated() {
            progress?(i + 1, images.count)
            let text = (try? await recognizeText(in: image)) ?? ""
            pages.append("=== ページ \(i + 1) ===\n\(text)")
        }
        return pages.joined(separator: "\n\n")
    }

    // MARK: - PDF Creation

    /// UIImage の配列から PDF を生成して Data を返す
    static func createPDF(from images: [UIImage]) -> Data? {
        guard !images.isEmpty else { return nil }
        let document = PDFDocument()
        for (i, image) in images.enumerated() {
            guard let page = PDFPage(image: image) else { continue }
            document.insert(page, at: i)
        }
        return document.dataRepresentation()
    }

    /// PDF を Archive フォルダに保存してファイル名を返す
    static func savePDF(from images: [UIImage], filename: String) throws -> String {
        guard let data = createPDF(from: images) else {
            throw VisionError.pdfCreationFailed
        }
        let safeName = filename.isEmpty
            ? "scan_\(Int(Date().timeIntervalSince1970)).pdf"
            : filename.hasSuffix(".pdf") ? filename : "\(filename).pdf"
        let url = FileService.archiveDir.appendingPathComponent(safeName)
        try data.write(to: url)
        return safeName
    }

    // MARK: - Document Scan Pipeline

    /// 書類スキャン処理結果
    struct DocumentScanResult {
        let original: UIImage
        let processed: UIImage   // 台形補正 + 画質強調済み
        let detectedRect: Bool   // 書類の四隅を検出できたか
    }

    /// 書類スキャン全処理：①書類検出 → ②台形補正 → ③指・背景除去 → ④画質強調
    static func processDocumentScan(image: UIImage) async -> DocumentScanResult {
        // ① 書類の矩形を検出
        let observation = await detectDocumentRectangle(in: image)

        // ② 台形補正（書類領域のみ切り出し）
        var corrected = image
        if let obs = observation {
            corrected = perspectiveCorrected(image: image, observation: obs) ?? image
        }

        // ③ 指・人物を白で除去
        let deFinged = await removeFingers(from: corrected) ?? corrected

        // ④ 画質強調（スキャナー調）
        let enhanced = enhanceDocumentImage(deFinged) ?? deFinged

        return DocumentScanResult(
            original: image,
            processed: enhanced,
            detectedRect: observation != nil
        )
    }

    /// 人物セグメンテーションで指・手を白く塗りつぶす
    static func removeFingers(from image: UIImage) async -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }

        return await withCheckedContinuation { continuation in
            let request = VNGeneratePersonSegmentationRequest()
            request.qualityLevel = .balanced
            request.outputPixelFormat = kCVPixelFormatType_OneComponent8

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: nil)
                return
            }

            guard let maskBuffer = request.results?.first?.pixelBuffer else {
                continuation.resume(returning: nil)
                return
            }

            let ci = CIImage(cgImage: cgImage)
            var mask = CIImage(cvPixelBuffer: maskBuffer)

            // マスクを元画像サイズにスケール
            let sx = ci.extent.width  / mask.extent.width
            let sy = ci.extent.height / mask.extent.height
            mask = mask.transformed(by: CGAffineTransform(scaleX: sx, y: sy))

            // エッジをわずかにぼかして自然に見せる
            if let blur = CIFilter(name: "CIGaussianBlur") {
                blur.setValue(mask, forKey: kCIInputImageKey)
                blur.setValue(2.5, forKey: kCIInputRadiusKey)
                if let b = blur.outputImage { mask = b.cropped(to: ci.extent) }
            }

            // 人物領域を白で塗りつぶす（mask=1→白、mask=0→元画像）
            let white = CIImage(color: CIColor.white).cropped(to: ci.extent)
            guard let blend = CIFilter(name: "CIBlendWithMask") else {
                continuation.resume(returning: nil)
                return
            }
            blend.setValue(white, forKey: kCIInputImageKey)
            blend.setValue(ci,    forKey: kCIInputBackgroundImageKey)
            blend.setValue(mask,  forKey: kCIInputMaskImageKey)

            guard let blended = blend.outputImage else {
                continuation.resume(returning: nil)
                return
            }

            let ctx = CIContext()
            guard let result = ctx.createCGImage(blended, from: blended.extent) else {
                continuation.resume(returning: nil)
                return
            }
            continuation.resume(returning: UIImage(cgImage: result,
                                                    scale: image.scale,
                                                    orientation: image.imageOrientation))
        }
    }

    /// Vision で書類の四角形を検出
    static func detectDocumentRectangle(in image: UIImage) async -> VNRectangleObservation? {
        guard let cgImage = image.cgImage else { return nil }

        return await withCheckedContinuation { continuation in
            let request = VNDetectRectanglesRequest { req, _ in
                let best = (req.results as? [VNRectangleObservation])?
                    .max(by: { $0.confidence < $1.confidence })
                continuation.resume(returning: best)
            }
            request.minimumConfidence = 0.6
            request.maximumObservations = 1
            request.minimumAspectRatio = 0.3

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([request])
        }
    }

    /// 台形補正（Vision の正規化座標 → CIPerspectiveCorrection）
    static func perspectiveCorrected(
        image: UIImage,
        observation: VNRectangleObservation
    ) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        let ciImage = CIImage(cgImage: cgImage)
        let size = CGSize(width: cgImage.width, height: cgImage.height)

        // Vision 座標 (0,0)=左下 → CIImage 座標 (0,0)=左下 へスケール変換
        func point(_ normalized: CGPoint) -> CIVector {
            CIVector(x: normalized.x * size.width,
                     y: normalized.y * size.height)
        }

        guard let filter = CIFilter(name: "CIPerspectiveCorrection") else { return nil }
        filter.setValue(ciImage,                             forKey: kCIInputImageKey)
        filter.setValue(point(observation.topLeft),         forKey: "inputTopLeft")
        filter.setValue(point(observation.topRight),        forKey: "inputTopRight")
        filter.setValue(point(observation.bottomRight),     forKey: "inputBottomRight")
        filter.setValue(point(observation.bottomLeft),      forKey: "inputBottomLeft")

        guard let output = filter.outputImage else { return nil }
        let ctx = CIContext()
        guard let result = ctx.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: result, scale: image.scale, orientation: image.imageOrientation)
    }

    /// 書類画像を強調（グレースケール＋高コントラスト＋シャープ）
    static func enhanceDocumentImage(_ image: UIImage) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        var ci = CIImage(cgImage: cgImage)

        // グレースケール変換
        if let mono = CIFilter(name: "CIColorControls") {
            mono.setValue(ci, forKey: kCIInputImageKey)
            mono.setValue(0.0, forKey: kCIInputSaturationKey)
            mono.setValue(1.4, forKey: kCIInputContrastKey)
            mono.setValue(0.05, forKey: kCIInputBrightnessKey)
            if let out = mono.outputImage { ci = out }
        }

        // アンシャープマスク（エッジ強調）
        if let sharp = CIFilter(name: "CIUnsharpMask") {
            sharp.setValue(ci,   forKey: kCIInputImageKey)
            sharp.setValue(1.5,  forKey: kCIInputRadiusKey)
            sharp.setValue(0.8,  forKey: kCIInputIntensityKey)
            if let out = sharp.outputImage { ci = out }
        }

        let ctx = CIContext()
        guard let result = ctx.createCGImage(ci, from: ci.extent) else { return nil }
        return UIImage(cgImage: result, scale: image.scale, orientation: image.imageOrientation)
    }
}

enum VisionError: LocalizedError {
    case invalidImage
    case pdfCreationFailed
    var errorDescription: String? {
        switch self {
        case .invalidImage:      return "画像の変換に失敗しました"
        case .pdfCreationFailed: return "PDF の生成に失敗しました"
        }
    }
}
