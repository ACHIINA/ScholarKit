import Foundation
import SwiftData

enum ChatRole: String, Codable {
    case user
    case assistant
}

@Model
final class ChatMessage {
    var id: UUID
    var role: ChatRole
    var content: String
    var mode: String       // SupportMode.rawValue
    var createdAt: Date

    init(role: ChatRole, content: String, mode: String) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.mode = mode
        self.createdAt = Date()
    }
}
