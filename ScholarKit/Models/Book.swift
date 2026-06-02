import Foundation
import SwiftData

@Model
final class Book {
    var id: UUID
    var title: String
    var author: String
    var publisher: String
    var year: String
    var isbn: String
    var location: String      // 書架の場所（図書館 / 自宅など）
    var notes: String
    var coverImageFilename: String?
    var addedAt: Date

    init(title: String, author: String = "") {
        self.id = UUID()
        self.title = title
        self.author = author
        self.publisher = ""
        self.year = ""
        self.isbn = ""
        self.location = "自宅"
        self.notes = ""
        self.addedAt = Date()
    }
}
