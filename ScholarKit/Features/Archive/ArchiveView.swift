import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ArchiveView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ArchiveItem.createdAt, order: .reverse) private var items: [ArchiveItem]
    private let project: ResearchProject?

    @State private var selectedType: ArchiveItemType? = nil
    @State private var searchText = ""
    @State private var showAdd = false
    @State private var isImportingFiles = false
    @State private var importError: String?

    init(project: ResearchProject? = nil) {
        self.project = project
    }

    private var scopedItems: [ArchiveItem] {
        guard let project else { return items }
        return items.filter { $0.project?.id == project.id }
    }

    private var filtered: [ArchiveItem] {
        scopedItems.filter { item in
            let typeMatch = selectedType == nil || item.type == selectedType
            let searchMatch = searchText.isEmpty ||
                item.title.localizedCaseInsensitiveContains(searchText) ||
                item.author.localizedCaseInsensitiveContains(searchText)
            return typeMatch && searchMatch
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if !scopedItems.isEmpty {
                ArchiveSummaryHeader(items: scopedItems)
                    .padding(.horizontal)
                    .padding(.top, 8)
            }

            // タイプフィルター
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    FilterChip(label: "すべて", isSelected: selectedType == nil) {
                        selectedType = nil
                    }
                    ForEach(ArchiveItemType.allCases, id: \.self) { type in
                        FilterChip(label: type.rawValue, isSelected: selectedType == type) {
                            selectedType = selectedType == type ? nil : type
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 8)

            if let error = importError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
            }

            if scopedItems.isEmpty {
                // 完全空状態
                ContentUnavailableView {
                    Label(project == nil ? "保管庫が空です" : "プロジェクト資料が空です", systemImage: "archivebox")
                } description: {
                    Text("PDF・画像・テキストをインポートするか\n手動で資料情報を追加してください")
                } actions: {
                    Button {
                        isImportingFiles = true
                    } label: {
                        Label("ファイルをインポート", systemImage: "doc.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.skIndigo)
                }
            } else if filtered.isEmpty {
                // フィルター後に一致なし
                ContentUnavailableView.search(text: searchText.isEmpty ? (selectedType?.rawValue ?? "") : searchText)
            } else {
                List {
                    ForEach(filtered) { item in
                        NavigationLink(destination: ArchiveDetailView(item: item)) {
                            ArchiveRow(item: item)
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
                    .onDelete(perform: deleteItems)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(Color.skGrouped)
            }
        }
        .searchable(text: $searchText, prompt: "タイトル・著者で検索")
        .navigationTitle(project == nil ? "保管庫 (\(filtered.count))" : "資料 (\(filtered.count))")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button { isImportingFiles = true } label: {
                        Label("ファイルをインポート（PDF等）", systemImage: "doc.badge.plus")
                    }
                    Button { showAdd = true } label: {
                        Label("手動で追加", systemImage: "square.and.pencil")
                    }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            ArchiveAddView(project: project)
        }
        .fileImporter(
            isPresented: $isImportingFiles,
            allowedContentTypes: [.pdf, .image, .text, .data, .item],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                importFiles(urls)
            case .failure(let error):
                importError = error.localizedDescription
            }
        }
    }

    private func deleteItems(at offsets: IndexSet) {
        for index in offsets { context.delete(filtered[index]) }
    }

    private func importFiles(_ urls: [URL]) {
        importError = nil
        for url in urls {
            do {
                let filename = try FileService.importToArchive(from: url, project: project)
                let title = url.deletingPathExtension().lastPathComponent
                let ext = url.pathExtension.lowercased()
                let type: ArchiveItemType = ext == "pdf" ? .paper : .other
                let item = ArchiveItem(title: title, type: type)
                item.fileURL = filename
                item.project = project

                // PDF からメタデータを自動抽出
                if ext == "pdf" {
                    let fullURL = FileService.archiveURL(for: filename)
                    let extractedText = VisionService.extractText(from: fullURL)
                    if !extractedText.isEmpty {
                        item.notes = String(extractedText.prefix(500))
                    }
                }
                context.insert(item)
            } catch {
                importError = "\(url.lastPathComponent): \(error.localizedDescription)"
            }
        }
    }
}

struct ArchiveSummaryHeader: View {
    let items: [ArchiveItem]

    private var attachedCount: Int {
        items.filter { $0.fileURL != nil }.count
    }

    private var taggedCount: Int {
        items.filter { !$0.tags.isEmpty }.count
    }

    var body: some View {
        HStack(spacing: 10) {
            SKMetricTile(title: "総資料", value: "\(items.count)", icon: "tray.full.fill", color: .skBlue)
            SKMetricTile(title: "添付あり", value: "\(attachedCount)", icon: "paperclip", color: .skTeal)
            SKMetricTile(title: "タグ付き", value: "\(taggedCount)", icon: "tag.fill", color: .skAmber)
        }
    }
}

struct ArchiveRow: View {
    let item: ArchiveItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: item.type.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(item.type.color)
                    .frame(width: 38, height: 38)
                    .background(item.type.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(2)
                        .foregroundStyle(.primary)

                    HStack(spacing: 6) {
                        SKMetaChip(text: item.type.rawValue, color: item.type.color)
                        if !item.author.isEmpty {
                            SKMetaChip(text: item.author)
                        }
                        if !item.publishedYear.isEmpty {
                            SKMetaChip(text: item.publishedYear)
                        }
                        if item.fileURL != nil {
                            SKMetaChip(text: "PDF/添付", color: .skBlue)
                        }
                        if let project = item.project {
                            SKMetaChip(text: project.title, color: .skTeal)
                        }
                    }
                    .lineLimit(1)
                }

                Spacer(minLength: 6)
            }

            if !item.notes.isEmpty {
                Text(String(item.notes.prefix(96)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            HStack(spacing: 6) {
                ForEach(item.tags.prefix(3), id: \.self) { tag in
                    SKMetaChip(text: "#\(tag)", color: .skIndigo)
                }
                Spacer()
                Label("詳細でAI操作", systemImage: "sparkles")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.skSlate)
            }
        }
        .padding(14)
        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.skLine, lineWidth: 1)
        )
    }
}

struct FilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.skNavy : Color(.systemGray5))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
