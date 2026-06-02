import SwiftUI
import SwiftData
import PDFKit

struct ArchiveDetailView: View {
    @Bindable var item: ArchiveItem
    @Environment(\.modelContext) private var context
    @Query(sort: \ResearchProject.createdAt) private var projects: [ResearchProject]
    @State private var isSuggestingName = false
    @State private var suggestedName = ""
    @State private var errorMessage: String?
    @State private var selectedTab = 0   // 0=情報 1=プレビュー
    @State private var isExtractingEvents = false
    @State private var extractedEventCount: Int? = nil
    @State private var extractionError: String?
    @State private var citationStyle: CitationService.Style = .apa

    var fileURL: URL? {
        guard let fn = item.fileURL else { return nil }
        return FileService.archiveURL(for: fn)
    }

    var body: some View {
        VStack(spacing: 0) {
            if item.fileURL != nil {
                Picker("", selection: $selectedTab) {
                    Text("情報").tag(0)
                    Text("プレビュー").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)
            }

            if selectedTab == 1, let url = fileURL {
                AnnotatablePDFView(url: url)
            } else {
                infoForm
            }
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    if let fn = item.fileURL {
                        ShareLink(item: FileService.archiveURL(for: fn)) {
                            Label("ファイルを共有", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        ShareLink(
                            item: "\(item.title)\n著者: \(item.author)",
                            subject: Text(item.title),
                            message: Text(item.title)
                        ) {
                            Label("情報を共有", systemImage: "square.and.arrow.up")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
    }

    private var infoForm: some View {
        Form {
            Section("基本情報") {
                Picker("プロジェクト", selection: projectSelection) {
                    Text("未分類").tag(nil as UUID?)
                    ForEach(projects) { project in
                        Text(project.title).tag(project.id as UUID?)
                    }
                }
                LabeledContent("種別") {
                    Picker("", selection: $item.type) {
                        ForEach(ArchiveItemType.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .labelsHidden()
                }
                TextField("タイトル", text: $item.title)
                TextField("著者", text: $item.author)
                TextField("発行年", text: $item.publishedYear)
                    .keyboardType(.numberPad)
            }

            if let fn = item.fileURL {
                Section("ファイル") {
                    Label(fn, systemImage: "doc")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Section("タグ") {
                TagEditor(tags: $item.tags)
            }

            Section("メモ") {
                TextEditor(text: $item.notes)
                    .frame(minHeight: 80)
            }

            Section {
                Button {
                    Task { await suggestFilename() }
                } label: {
                    if isSuggestingName {
                        ProgressView().frame(maxWidth: .infinity)
                    } else {
                        Label("AIでファイル名を提案", systemImage: "sparkles")
                    }
                }
                .disabled(isSuggestingName)

                if !suggestedName.isEmpty {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("提案名").font(.caption).foregroundStyle(.secondary)
                            Text(suggestedName).font(.callout.monospaced())
                        }
                        Spacer()
                        Button("適用") { applyFilename() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
                if let error = errorMessage {
                    Text(error).font(.caption).foregroundStyle(.red)
                }
            }

            Section("引用形式") {
                Picker("スタイル", selection: $citationStyle) {
                    ForEach(CitationService.Style.allCases, id: \.self) { style in
                        Text(style.rawValue).tag(style)
                    }
                }
                .pickerStyle(.menu)

                let citation = CitationService.format(item, style: citationStyle)
                Text(citation)
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .padding(.vertical, 4)

                Button {
                    UIPasteboard.general.string = citation
                } label: {
                    Label("コピー", systemImage: "doc.on.doc")
                }
            }

            Section("AI 連携") {
                Button {
                    Task { await extractTimelineEvents() }
                } label: {
                    if isExtractingEvents {
                        ProgressView("抽出中…").frame(maxWidth: .infinity)
                    } else {
                        Label("この資料から年表イベントを抽出", systemImage: "calendar.badge.plus")
                    }
                }
                .disabled(isExtractingEvents)

                if let count = extractedEventCount {
                    Label("\(count) 件のイベントを追加しました", systemImage: "checkmark.circle")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                if let error = extractionError {
                    Text(error).font(.caption).foregroundStyle(.red)
                }
            }
        }
    }

    private func applyFilename() {
        guard let oldFn = item.fileURL, !suggestedName.isEmpty else { return }
        let ext = URL(fileURLWithPath: oldFn).pathExtension
        let newFn = suggestedName.hasSuffix(".\(ext)") ? suggestedName : "\(suggestedName).\(ext)"
        if let renamed = try? FileService.rename(filename: oldFn, to: newFn) {
            item.fileURL = renamed
            item.title = URL(fileURLWithPath: renamed).deletingPathExtension().lastPathComponent
        }
        suggestedName = ""
    }

    private func suggestFilename() async {
        isSuggestingName = true
        errorMessage = nil
        do {
            let input = "\(item.author) \(item.publishedYear) \(item.title)"
            suggestedName = try await ClaudeService.suggestFilename(for: input)
        } catch {
            errorMessage = error.localizedDescription
        }
        isSuggestingName = false
    }

    private func extractTimelineEvents() async {
        isExtractingEvents = true
        extractionError = nil
        extractedEventCount = nil

        do {
            // PDFテキストを取得（ファイルがない場合はタイトル+著者をフォールバック）
            let text: String
            if let fn = item.fileURL {
                let url = FileService.archiveURL(for: fn)
                let extracted = VisionService.extractText(from: url)
                text = extracted.isEmpty ? "\(item.title) \(item.author)" : extracted
            } else {
                text = "\(item.title) \(item.author) \(item.notes)"
            }

            let jsonString = try await ClaudeService.extractTimelineEvents(from: text)

            // JSON をクリーンアップ（```json ... ``` ブロックを除去）
            let cleaned = jsonString
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard let data = cleaned.data(using: .utf8),
                  let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                throw AIError.parseError
            }

            var count = 0
            for dict in array {
                guard let year = dict["year"] as? Int,
                      let title = dict["title"] as? String else { continue }
                let event = TimelineEvent(year: year, title: title)
                event.detail = dict["detail"] as? String ?? ""
                event.sourceTitle = item.title
                event.persons = dict["persons"] as? [String] ?? []
                event.project = item.project
                context.insert(event)
                count += 1
            }
            extractedEventCount = count
        } catch {
            extractionError = error.localizedDescription
        }

        isExtractingEvents = false
    }

    private var projectSelection: Binding<UUID?> {
        Binding {
            item.project?.id
        } set: { newValue in
            item.project = projects.first { $0.id == newValue }
        }
    }
}

struct ArchiveAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ResearchProject.createdAt) private var projects: [ResearchProject]
    let project: ResearchProject?

    @State private var title = ""
    @State private var author = ""
    @State private var year = ""
    @State private var type: ArchiveItemType = .paper
    @State private var selectedProjectID: UUID?

    init(project: ResearchProject? = nil) {
        self.project = project
        _selectedProjectID = State(initialValue: project?.id)
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("プロジェクト", selection: $selectedProjectID) {
                    Text("未分類").tag(nil as UUID?)
                    ForEach(projects) { project in
                        Text(project.title).tag(project.id as UUID?)
                    }
                }
                Picker("種別", selection: $type) {
                    ForEach(ArchiveItemType.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                TextField("タイトル", text: $title)
                TextField("著者", text: $author)
                TextField("発行年", text: $year).keyboardType(.numberPad)
            }
            .navigationTitle("資料を追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") { save() }.disabled(title.isEmpty)
                }
            }
        }
    }

    private func save() {
        let item = ArchiveItem(title: title, type: type, author: author, publishedYear: year)
        item.project = projects.first { $0.id == selectedProjectID } ?? project
        context.insert(item)
        dismiss()
    }
}

// タグ編集コンポーネント（再利用）
struct TagEditor: View {
    @Binding var tags: [String]
    @State private var newTag = ""

    var body: some View {
        VStack(alignment: .leading) {
            FlowLayout(tags) { tag in
                HStack(spacing: 4) {
                    Text(tag).font(.caption)
                    Button { tags.removeAll { $0 == tag } } label: {
                        Image(systemName: "xmark").font(.caption2)
                    }
                }
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .clipShape(Capsule())
            }
            HStack {
                TextField("タグを追加", text: $newTag)
                    .onSubmit { addTag() }
                Button("追加", action: addTag).disabled(newTag.isEmpty)
            }
        }
    }

    private func addTag() {
        let t = newTag.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty, !tags.contains(t) else { return }
        tags.append(t)
        newTag = ""
    }
}

struct FlowLayout<Data: RandomAccessCollection, Content: View>: View where Data.Element: Hashable {
    let data: Data
    let content: (Data.Element) -> Content

    init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) {
        self.data = data
        self.content = content
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], alignment: .leading) {
            ForEach(Array(data), id: \.self) { item in content(item) }
        }
    }
}

// PDFKit ラッパー
struct PDFPreviewView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = PDFDocument(url: url)
        return view
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        if pdfView.document?.documentURL != url {
            pdfView.document = PDFDocument(url: url)
        }
    }
}

// アノテーション付き PDF ビュー
struct AnnotatablePDFView: View {
    let url: URL
    @State private var annotationMode: AnnotationMode = .none
    @State private var saveMessage: String?

    enum AnnotationMode: Equatable { case none, highlight, underline, note }

    var body: some View {
        VStack(spacing: 0) {
            // ツールバー
            HStack(spacing: 16) {
                Spacer()
                AnnotationToolButton(icon: "highlighter", label: "ハイライト",
                                     isActive: annotationMode == .highlight) {
                    annotationMode = annotationMode == .highlight ? .none : .highlight
                }
                AnnotationToolButton(icon: "underline", label: "下線",
                                     isActive: annotationMode == .underline) {
                    annotationMode = annotationMode == .underline ? .none : .underline
                }
                AnnotationToolButton(icon: "note.text.badge.plus", label: "メモ",
                                     isActive: annotationMode == .note) {
                    annotationMode = annotationMode == .note ? .none : .note
                }
                Spacer()
            }
            .padding(.vertical, 6)
            .background(Color(.systemGray6))

            // PDFView
            PDFPreviewView(url: url)

            // 保存ボタン
            Button("アノテーションを保存") {
                if let doc = PDFDocument(url: url) {
                    doc.write(to: url)
                    saveMessage = "保存しました"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        saveMessage = nil
                    }
                }
            }
            .buttonStyle(.bordered)
            .padding()

            if let msg = saveMessage {
                Text(msg)
                    .font(.caption)
                    .foregroundStyle(.green)
                    .padding(.bottom, 4)
            }
        }
    }
}

struct AnnotationToolButton: View {
    let icon: String
    let label: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                Text(label).font(.caption2)
            }
            .foregroundStyle(isActive ? Color.skIndigo : .secondary)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(isActive ? Color.skIndigo.opacity(0.12) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }
}
