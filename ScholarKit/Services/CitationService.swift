import Foundation

struct CitationService {
    enum Style: String, CaseIterable {
        case apa     = "APA 7th"
        case jst     = "JST（日本語）"
        case mla     = "MLA 9th"
        case chicago = "Chicago"
    }

    // ArchiveItem → 指定スタイルの引用文字列を生成
    static func format(_ item: ArchiveItem, style: Style) -> String {
        let author      = item.author.isEmpty      ? "著者不明" : item.author
        let title       = item.title.isEmpty       ? "タイトル不明" : item.title
        let year        = item.publishedYear.isEmpty ? "年不明" : item.publishedYear
        let notes       = item.notes

        // notes から補助情報をパース（"雑誌名:XXX" "出版社:XXX" "出版地:XXX" "巻:XXX" "号:XXX" "ページ:XXX" に対応）
        let journal     = extractField("雑誌名", from: notes)
        let publisher   = extractField("出版社", from: notes)
        let place       = extractField("出版地", from: notes)
        let volume      = extractField("巻", from: notes)
        let issue       = extractField("号", from: notes)
        let pages       = extractField("ページ", from: notes)

        switch style {
        case .apa:
            return formatAPA(author: author, year: year, title: title,
                             journal: journal, publisher: publisher,
                             volume: volume, issue: issue, pages: pages)
        case .jst:
            return formatJST(author: author, title: title,
                             journal: journal, year: year,
                             volume: volume, issue: issue, pages: pages)
        case .mla:
            return formatMLA(author: author, title: title,
                             journal: journal, year: year, pages: pages)
        case .chicago:
            return formatChicago(author: author, title: title,
                                 place: place, publisher: publisher, year: year)
        }
    }

    // 複数ArchiveItemのリストを生成（アルファベット順・五十音順）
    static func bibliography(_ items: [ArchiveItem], style: Style) -> String {
        let sorted = items.sorted { lhs, rhs in
            let l = lhs.author.isEmpty ? lhs.title : lhs.author
            let r = rhs.author.isEmpty ? rhs.title : rhs.author
            return l.localizedCompare(r) == .orderedAscending
        }
        return sorted.enumerated().map { index, item in
            format(item, style: style)
        }.joined(separator: "\n\n")
    }

    // MARK: - Private formatters

    private static func formatAPA(author: String, year: String,
                                   title: String, journal: String?,
                                   publisher: String?,
                                   volume: String?, issue: String?,
                                   pages: String?) -> String {
        if let journal = journal, !journal.isEmpty {
            // 雑誌論文
            var vol = ""
            if let v = volume, !v.isEmpty {
                vol = v
                if let iss = issue, !iss.isEmpty { vol += "(\(iss))" }
            }
            let pp = pages.map { ", \($0)" } ?? ""
            return "\(author)（\(year)）. \(title). \(journal), \(vol)\(pp)."
        } else {
            // 書籍
            let pub = publisher ?? "出版社不明"
            return "\(author)（\(year)）. \(title). \(pub)."
        }
    }

    private static func formatJST(author: String, title: String,
                                   journal: String?, year: String,
                                   volume: String?, issue: String?,
                                   pages: String?) -> String {
        if let journal = journal, !journal.isEmpty {
            var volIssue = ""
            if let v = volume, !v.isEmpty {
                volIssue = v
                if let iss = issue, !iss.isEmpty { volIssue += "(\(iss))" }
            }
            let pp = pages ?? ""
            return "\(author). \(title). \(journal). \(year), \(volIssue), \(pp)."
        } else {
            return "\(author). \(title). \(year)."
        }
    }

    private static func formatMLA(author: String, title: String,
                                   journal: String?, year: String,
                                   pages: String?) -> String {
        if let journal = journal, !journal.isEmpty {
            let pp = pages.map { "pp. \($0)" } ?? ""
            return "\(author). \"\(title).\" \(journal), \(year), \(pp)."
        } else {
            return "\(author). \"\(title).\" \(year)."
        }
    }

    private static func formatChicago(author: String, title: String,
                                       place: String?, publisher: String?,
                                       year: String) -> String {
        let loc = place ?? "出版地不明"
        let pub = publisher ?? "出版社不明"
        return "\(author). \(title). \(loc): \(pub), \(year)."
    }

    // MARK: - Helper

    /// notes フィールドから "キー:値" 形式でデータを抽出する
    private static func extractField(_ key: String, from notes: String) -> String? {
        let lines = notes.components(separatedBy: CharacterSet.newlines)
        for line in lines {
            let prefix1 = "\(key):"
            let prefix2 = "\(key)："
            if line.hasPrefix(prefix1) {
                let value = String(line.dropFirst(prefix1.count)).trimmingCharacters(in: .whitespaces)
                return value.isEmpty ? nil : value
            }
            if line.hasPrefix(prefix2) {
                let value = String(line.dropFirst(prefix2.count)).trimmingCharacters(in: .whitespaces)
                return value.isEmpty ? nil : value
            }
        }
        return nil
    }
}
