import Foundation
import UIKit

struct FileService {
    static let archiveDir: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Archive", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    static let voiceDir: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Voice", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    // セキュリティスコープ付き URL からアプリ Archive フォルダへコピー
    // 戻り値: Archive フォルダ内のファイル名（相対パスとして保存する）
    @discardableResult
    static func importToArchive(from sourceURL: URL, project: ResearchProject? = nil) throws -> String {
        let accessing = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessing { sourceURL.stopAccessingSecurityScopedResource() } }

        let targetDir = project.map(projectArchiveDir(for:)) ?? archiveDir

        // 重複ファイル名を避ける
        var dest = targetDir.appendingPathComponent(sourceURL.lastPathComponent)
        var counter = 1
        let baseName = sourceURL.deletingPathExtension().lastPathComponent
        let ext = sourceURL.pathExtension
        while FileManager.default.fileExists(atPath: dest.path) {
            let name = "\(baseName)_\(counter).\(ext)"
            dest = targetDir.appendingPathComponent(name)
            counter += 1
        }

        try FileManager.default.copyItem(at: sourceURL, to: dest)
        if let project {
            return "\(projectFolderName(for: project))/\(dest.lastPathComponent)"
        }
        return dest.lastPathComponent
    }

    // ファイル名から Archive 内のフル URL を返す
    static func archiveURL(for filename: String) -> URL {
        archiveDir.appendingPathComponent(filename)
    }

    // ファイルを新しい名前にリネームする（Archive 内）
    static func rename(filename: String, to newFilename: String) throws -> String {
        let src = archiveDir.appendingPathComponent(filename)
        let parent = (filename as NSString).deletingLastPathComponent
        let relative = parent.isEmpty || parent == "." ? newFilename : "\(parent)/\(newFilename)"
        let dst = archiveDir.appendingPathComponent(relative)
        try FileManager.default.moveItem(at: src, to: dst)
        return relative
    }

    // 画像を Archive に保存して名前を返す
    static func saveImage(_ image: UIImage, name: String = "") throws -> String {
        let filename = name.isEmpty ? "img_\(Date().timeIntervalSince1970).jpg" : name
        let url = archiveDir.appendingPathComponent(filename)
        guard let data = image.jpegData(compressionQuality: 0.85) else {
            throw FileServiceError.conversionFailed
        }
        try data.write(to: url)
        return filename
    }

    private static func projectArchiveDir(for project: ResearchProject) -> URL {
        let dir = archiveDir.appendingPathComponent(projectFolderName(for: project), isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static func projectFolderName(for project: ResearchProject) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let title = project.title
            .unicodeScalars
            .map { allowed.contains($0) ? Character($0) : "_" }
            .reduce("") { $0 + String($1) }
            .trimmingCharacters(in: CharacterSet(charactersIn: "_"))
        let safeTitle = title.isEmpty ? "project" : String(title.prefix(32))
        return "\(safeTitle)_\(project.id.uuidString.prefix(8))"
    }
}

enum FileServiceError: LocalizedError {
    case conversionFailed
    var errorDescription: String? { "画像の変換に失敗しました" }
}
