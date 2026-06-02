import Foundation
import SwiftData

enum TaskStatus: String, Codable, CaseIterable {
    case todo       = "未着手"
    case inProgress = "進行中"
    case done       = "完了"

    var icon: String {
        switch self {
        case .todo:       return "circle"
        case .inProgress: return "circle.dotted"
        case .done:       return "checkmark.circle.fill"
        }
    }
}

enum TaskPriority: String, Codable, CaseIterable {
    case high   = "高"
    case medium = "中"
    case low    = "低"
}

@Model
final class ResearchTask {
    var id: UUID
    var title: String
    var status: TaskStatus
    var priority: TaskPriority
    var deadline: Date?
    var notes: String
    var createdAt: Date
    var project: ResearchProject?

    init(title: String, priority: TaskPriority = .medium) {
        self.id = UUID()
        self.title = title
        self.status = .todo
        self.priority = priority
        self.notes = ""
        self.createdAt = Date()
    }
}
