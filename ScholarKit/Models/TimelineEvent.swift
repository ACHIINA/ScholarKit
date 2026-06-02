import Foundation
import SwiftData

@Model
final class TimelineEvent {
    var id: UUID
    var year: Int
    var month: Int?
    var day: Int?
    var title: String
    var detail: String
    var sourceTitle: String     // 出典（資料名）
    var category: String        // 政治・経済・社会など
    var persons: [String]       // 関連人物
    var createdAt: Date
    var project: ResearchProject?

    var dateLabel: String {
        var label = "\(year)年"
        if let m = month { label += "\(m)月" }
        if let d = day   { label += "\(d)日" }
        return label
    }

    init(year: Int, title: String) {
        self.id = UUID()
        self.year = year
        self.title = title
        self.detail = ""
        self.sourceTitle = ""
        self.category = ""
        self.persons = []
        self.createdAt = Date()
    }
}

@Model
final class HistoricalPerson {
    var id: UUID
    var name: String
    var birthYear: Int?
    var deathYear: Int?
    var role: String
    var notes: String
    var relatedEvents: [String]   // TimelineEvent の id 文字列
    var createdAt: Date
    var project: ResearchProject?

    init(name: String, role: String = "") {
        self.id = UUID()
        self.name = name
        self.role = role
        self.notes = ""
        self.relatedEvents = []
        self.createdAt = Date()
    }
}
