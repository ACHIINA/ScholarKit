import Foundation
import SwiftData

@Model
final class Memo {
    var id: UUID
    var title: String
    var content: String
    var tags: [String]
    var isPinned: Bool
    var createdAt: Date
    var updatedAt: Date
    var project: ResearchProject?

    init(title: String = "新規メモ", content: String = "") {
        self.id = UUID()
        self.title = title
        self.content = content
        self.tags = []
        self.isPinned = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

@Model
final class VoiceMemoItem {
    var id: UUID
    var title: String
    var transcript: String
    var audioFilename: String   // Documents フォルダ内のファイル名
    var duration: Double        // 秒
    var createdAt: Date

    init(audioFilename: String) {
        self.id = UUID()
        self.title = "録音 \(Date().formatted(date: .abbreviated, time: .shortened))"
        self.transcript = ""
        self.audioFilename = audioFilename
        self.duration = 0
        self.createdAt = Date()
    }
}
