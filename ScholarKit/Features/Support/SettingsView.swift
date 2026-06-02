import SwiftUI
import SwiftData

struct SettingsView: View {
    @AppStorage("library_url")       private var libraryURL   = "https://opac.lib.u-tokyo.ac.jp"
    @AppStorage("library_name")      private var libraryName  = "東京大学附属図書館"
    @AppStorage("color_scheme_pref") private var schemePref   = 0
    @AppStorage("active_project_id") private var activeProjectID = ""
    @AppStorage("openai_model")      private var openAIModelRaw = OpenAIService.Model.gpt4o.rawValue

    // Keychain から読み込む（@AppStorage 非対応のため @State で管理）
    @State private var claudeKey  = KeychainService.read(KeychainService.Key.claudeAPIKey)  ?? ""
    @State private var openAIKey  = KeychainService.read(KeychainService.Key.openAIAPIKey) ?? ""
    @State private var showClaudeKey  = false
    @State private var showOpenAIKey  = false

    @Environment(\.modelContext) private var context
    @Query(sort: \ResearchProject.createdAt) private var projects: [ResearchProject]
    @State private var showClearAlert = false
    @State private var keySaveMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                // アプリヘッダー
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.skIndigo, Color(red: 0.45, green: 0.20, blue: 0.90)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 58, height: 58)
                            Image(systemName: "graduationcap.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("ScholarKit")
                                .font(.title3.bold())
                            Text("研究者のためのオールインワンツール")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Picker("作業中プロジェクト", selection: $activeProjectID) {
                        Text("すべて").tag("")
                        ForEach(projects) { project in
                            Text(project.title).tag(project.id.uuidString)
                        }
                    }
                    if activeProjectID.isEmpty {
                        Text("ホーム、資料、ノートを全プロジェクト横断で表示します。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if let project = projects.first(where: { $0.id.uuidString == activeProjectID }) {
                        Label("現在: \(project.title)", systemImage: "folder.fill")
                            .font(.caption)
                            .foregroundStyle(Color.skBlue)
                    }
                } header: {
                    Text("作業中プロジェクト")
                } footer: {
                    Text("タスク、取込、本棚、図書館は全体表示のままです。ホーム・資料・ノートだけこのプロジェクトに切り替わります。")
                }

                // ── Claude API ──────────────────────────────────────
                Section {
                    APIKeyRow(
                        label: "Claude API キー",
                        placeholder: "sk-ant-api03-…",
                        value: $claudeKey,
                        isVisible: $showClaudeKey
                    )
                    StatusBadge(isSet: !claudeKey.isEmpty, name: "Claude")

                    Button("保存") { saveClaudeKey() }
                        .disabled(claudeKey.isEmpty)
                } header: {
                    Text("Claude（Anthropic）")
                } footer: {
                    Text("キーは Keychain に保存されます。iCloudバックアップには含まれません。")
                }

                // ── OpenAI API ──────────────────────────────────────
                Section {
                    APIKeyRow(
                        label: "OpenAI API キー",
                        placeholder: "sk-proj-…",
                        value: $openAIKey,
                        isVisible: $showOpenAIKey
                    )
                    StatusBadge(isSet: !openAIKey.isEmpty, name: "OpenAI")

                    Picker("モデル", selection: $openAIModelRaw) {
                        ForEach(OpenAIService.Model.allCases, id: \.rawValue) { model in
                            Text(model.displayName).tag(model.rawValue)
                        }
                    }

                    Button("保存") { saveOpenAIKey() }
                        .disabled(openAIKey.isEmpty)
                } header: {
                    Text("OpenAI（GPT-4o / o3）")
                } footer: {
                    Text("キーは Keychain に保存されます。引用生成・年表抽出・サポートチャットで利用できます。")
                }

                if !keySaveMessage.isEmpty {
                    Section {
                        Label(keySaveMessage, systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Color.skTeal)
                            .font(.caption)
                    }
                }

                // 図書館
                Section("図書館ブラウザ") {
                    TextField("図書館名", text: $libraryName)
                    TextField("URL", text: $libraryURL)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .autocapitalization(.none)
                }

                // 表示設定
                Section("表示") {
                    Picker("カラーモード", selection: $schemePref) {
                        Text("システム設定に合わせる").tag(0)
                        Text("ライト").tag(1)
                        Text("ダーク").tag(2)
                    }
                }

                // データ管理
                Section("データ管理") {
                    NavigationLink("保管庫ファイルの保存場所") {
                        ArchiveFolderView()
                    }
                    Button(role: .destructive) {
                        showClearAlert = true
                    } label: {
                        Label("すべてのデータを削除", systemImage: "trash")
                    }
                }

                // アプリ情報
                Section("アプリについて") {
                    LabeledContent("バージョン") {
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                    LabeledContent("ビルド") {
                        Text(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("設定")
        }
        .preferredColorScheme(colorScheme)
        .alert("すべてのデータを削除しますか？", isPresented: $showClearAlert) {
            Button("削除", role: .destructive) { clearAllData() }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("この操作は元に戻せません。保管庫のファイルは残ります。")
        }
    }

    private func saveClaudeKey() {
        let trimmed = claudeKey.trimmingCharacters(in: .whitespaces)
        KeychainService.save(trimmed, for: KeychainService.Key.claudeAPIKey)
        claudeKey = trimmed
        flash("Claude キーを保存しました")
    }

    private func saveOpenAIKey() {
        let trimmed = openAIKey.trimmingCharacters(in: .whitespaces)
        KeychainService.save(trimmed, for: KeychainService.Key.openAIAPIKey)
        openAIKey = trimmed
        flash("OpenAI キーを保存しました")
    }

    private func flash(_ message: String) {
        keySaveMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            keySaveMessage = ""
        }
    }

    private var colorScheme: ColorScheme? {
        switch schemePref {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }

    private func clearAllData() {
        // SwiftData の全エンティティを削除
        try? context.delete(model: ArchiveItem.self)
        try? context.delete(model: ResearchProject.self)
        try? context.delete(model: ResearchTask.self)
        try? context.delete(model: Memo.self)
        try? context.delete(model: VoiceMemoItem.self)
        try? context.delete(model: Book.self)
        try? context.delete(model: TimelineEvent.self)
        try? context.delete(model: HistoricalPerson.self)
        try? context.delete(model: ResearchQuestion.self)
        try? context.delete(model: InterviewRecord.self)
        try? context.delete(model: QuoteCard.self)
        activeProjectID = ""
    }
}

// 保管庫ディレクトリの内容を一覧表示
struct ArchiveFolderView: View {
    @State private var files: [URL] = []

    var body: some View {
        List {
            if files.isEmpty {
                Text("ファイルなし").foregroundStyle(.secondary)
            } else {
                ForEach(files, id: \.path) { url in
                    HStack {
                        Image(systemName: iconForExtension(url.pathExtension))
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading) {
                            Text(url.lastPathComponent).font(.callout).lineLimit(1)
                            if let size = fileSize(url) {
                                Text(size).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("保管庫フォルダ")
        .onAppear { loadFiles() }
    }

    private func loadFiles() {
        files = (try? FileManager.default.contentsOfDirectory(
            at: FileService.archiveDir,
            includingPropertiesForKeys: [.fileSizeKey],
            options: .skipsHiddenFiles
        )) ?? []
    }

    private func fileSize(_ url: URL) -> String? {
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return nil }
        return ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
    }

    private func iconForExtension(_ ext: String) -> String {
        switch ext.lowercased() {
        case "pdf":  return "doc.richtext"
        case "jpg", "jpeg", "png", "heic": return "photo"
        case "mp3", "m4a", "wav": return "waveform"
        default: return "doc"
        }
    }
}

// MARK: - 共通コンポーネント

/// API キー入力行（表示/非表示トグル付き）
struct APIKeyRow: View {
    let label: String
    let placeholder: String
    @Binding var value: String
    @Binding var isVisible: Bool

    var body: some View {
        HStack {
            Group {
                if isVisible {
                    TextField(placeholder, text: $value)
                        .font(.system(.callout, design: .monospaced))
                } else {
                    SecureField(placeholder, text: $value)
                        .font(.system(.callout, design: .monospaced))
                }
            }
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)

            Button {
                isVisible.toggle()
            } label: {
                Image(systemName: isVisible ? "eye.slash" : "eye")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// キー設定済みバッジ
struct StatusBadge: View {
    let isSet: Bool
    let name: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: isSet ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(isSet ? Color.skTeal : Color.skAmber)
            Text(isSet ? "\(name) キー設定済み" : "\(name) キー未設定")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
