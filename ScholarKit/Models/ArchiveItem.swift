import Foundation
import SwiftData

enum ArchiveItemType: String, Codable, CaseIterable {
    case paper       = "先行研究"
    case primary     = "一次資料"
    case data        = "データ"
    case newspaper   = "新聞"
    case other       = "その他"

    var icon: String {
        switch self {
        case .paper:     return "doc.text"
        case .primary:   return "archivebox"
        case .data:      return "tablecells"
        case .newspaper: return "newspaper"
        case .other:     return "folder"
        }
    }
}

@Model
final class ArchiveItem {
    var id: UUID
    var title: String
    var type: ArchiveItemType
    var fileURL: String?      // ローカルパス
    var publishedYear: String
    var author: String
    var tags: [String]
    var notes: String
    var createdAt: Date
    var project: ResearchProject?

    init(title: String, type: ArchiveItemType, author: String = "", publishedYear: String = "") {
        self.id = UUID()
        self.title = title
        self.type = type
        self.author = author
        self.publishedYear = publishedYear
        self.tags = []
        self.notes = ""
        self.createdAt = Date()
    }
}
