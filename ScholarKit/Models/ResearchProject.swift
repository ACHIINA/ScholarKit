import Foundation
import SwiftData

enum ProjectType: String, Codable, CaseIterable {
    case masters   = "修士論文"
    case phd       = "博士論文"
    case paper     = "論文投稿"
    case report    = "レポート"
    case other     = "その他"

    var icon: String {
        switch self {
        case .masters: return "graduationcap"
        case .phd:     return "graduationcap.fill"
        case .paper:   return "doc.richtext"
        case .report:  return "doc"
        case .other:   return "folder"
        }
    }
}

@Model
final class ResearchProject {
    var id: UUID
    var title: String
    var type: ProjectType
    var deadline: Date?
    var notes: String
    var colorHex: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ResearchTask.project)
    var tasks: [ResearchTask] = []

    init(title: String, type: ProjectType) {
        self.id = UUID()
        self.title = title
        self.type = type
        self.notes = ""
        self.colorHex = "#5E7CE2"
        self.createdAt = Date()
    }
}

enum ResearchQuestionStatus: String, Codable, CaseIterable {
    case idea = "構想"
    case testing = "検証中"
    case supported = "支持"
    case rejected = "棄却"
    case revised = "修正"
}

enum ConsentStatus: String, Codable, CaseIterable {
    case notAsked = "未確認"
    case requested = "依頼中"
    case granted = "同意済み"
    case declined = "不同意"
}

@Model
final class ResearchQuestion {
    var id: UUID
    var title: String
    var question: String
    var hypothesis: String
    var variables: String
    var operationalization: String
    var status: ResearchQuestionStatus
    var notes: String
    var createdAt: Date
    var project: ResearchProject?

    init(title: String = "新しい研究問い") {
        self.id = UUID()
        self.title = title
        self.question = ""
        self.hypothesis = ""
        self.variables = ""
        self.operationalization = ""
        self.status = .idea
        self.notes = ""
        self.createdAt = Date()
    }
}

@Model
final class InterviewRecord {
    var id: UUID
    var participantCode: String
    var participantMemo: String
    var consentStatus: ConsentStatus
    var interviewDate: Date?
    var audioFilename: String
    var transcript: String
    var anonymizedMemo: String
    var tags: [String]
    var createdAt: Date
    var project: ResearchProject?

    init(participantCode: String = "P001") {
        self.id = UUID()
        self.participantCode = participantCode
        self.participantMemo = ""
        self.consentStatus = .notAsked
        self.audioFilename = ""
        self.transcript = ""
        self.anonymizedMemo = ""
        self.tags = []
        self.createdAt = Date()
    }
}

@Model
final class QuoteCard {
    var id: UUID
    var quote: String
    var interpretation: String
    var targetChapter: String
    var sourceTitle: String
    var sourcePage: String
    var tags: [String]
    var createdAt: Date
    var project: ResearchProject?
    var sourceItem: ArchiveItem?

    init(quote: String = "") {
        self.id = UUID()
        self.quote = quote
        self.interpretation = ""
        self.targetChapter = ""
        self.sourceTitle = ""
        self.sourcePage = ""
        self.tags = []
        self.createdAt = Date()
    }
}
