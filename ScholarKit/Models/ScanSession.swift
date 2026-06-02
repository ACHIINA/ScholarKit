import Foundation
import SwiftData

@Model
final class ScanSession {
    var id: UUID
    var title: String             // "田中2020 第3章" など
    var imageFilenames: [String]  // Documents/Archive/ 内の JPEG ファイル名
    var pdfFilename: String?      // 生成済み PDF ファイル名
    var ocrText: String           // 一括 OCR 結果
    var createdAt: Date

    var imageCount: Int { imageFilenames.count }

    init(title: String = "") {
        self.id = UUID()
        self.title = title.isEmpty
            ? "スキャン \(Date().formatted(date: .abbreviated, time: .shortened))"
            : title
        self.imageFilenames = []
        self.ocrText = ""
        self.createdAt = Date()
    }
}
