import SwiftUI
import SwiftData

struct TimelineView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TimelineEvent.year) private var events: [TimelineEvent]
    private let project: ResearchProject?
    @State private var showAdd = false
    @State private var showAIImport = false
    @State private var filterCategory = ""

    init(project: ResearchProject? = nil) {
        self.project = project
    }

    private var scopedEvents: [TimelineEvent] {
        guard let project else { return events }
        return events.filter { $0.project?.id == project.id }
    }

    private var categories: [String] {
        Array(Set(scopedEvents.compactMap { $0.category.isEmpty ? nil : $0.category })).sorted()
    }

    private var filtered: [TimelineEvent] {
        guard !filterCategory.isEmpty else { return scopedEvents }
        return scopedEvents.filter { $0.category == filterCategory }
    }

    // 年でグループ化
    private var groupedEvents: [(key: Int, value: [TimelineEvent])] {
        Dictionary(grouping: filtered, by: \.year)
            .sorted { $0.key < $1.key }
    }

    var body: some View {
        VStack(spacing: 0) {
            // カテゴリーフィルター
            if !categories.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        FilterChip(label: "すべて", isSelected: filterCategory.isEmpty) {
                            filterCategory = ""
                        }
                        ForEach(categories, id: \.self) { cat in
                            FilterChip(label: cat, isSelected: filterCategory == cat) {
                                filterCategory = filterCategory == cat ? "" : cat
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 6)
            }

            ScrollView {
                if groupedEvents.isEmpty {
                    ContentUnavailableView {
                        Label("年表が空です", systemImage: "calendar.badge.clock")
                    } description: {
                        Text(project == nil ? "資料やテキストから年表イベントを追加してください" : "このプロジェクトの資料から年表を作れます")
                    } actions: {
                        Button { showAIImport = true } label: {
                            Label("AIで年表抽出", systemImage: "sparkles")
                        }
                    }
                    .padding(.top, 40)
                } else {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(groupedEvents, id: \.key) { year, yearEvents in
                            TimelineYearSection(year: year, events: yearEvents)
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle(project == nil ? "年表" : "\(project?.title ?? "")の年表")
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button { showAIImport = true } label: {
                    Image(systemName: "sparkles")
                }
                Button { showAdd = true } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAdd) { TimelineAddView(project: project) }
        .sheet(isPresented: $showAIImport) { TimelineAIImportView(project: project) }
    }
}

struct TimelineYearSection: View {
    let year: Int
    let events: [TimelineEvent]

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // 年ラベル
            Text(String(year))
                .font(.caption.bold())
                .foregroundStyle(.blue)
                .frame(width: 40, alignment: .trailing)

            // タイムライン線 + イベント
            VStack(alignment: .leading, spacing: 0) {
                ForEach(events) { event in
                    HStack(alignment: .top, spacing: 12) {
                        // 点
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 8, height: 8)
                            .padding(.top, 6)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.dateLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(event.title)
                                .font(.body)
                            if !event.detail.isEmpty {
                                Text(event.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if !event.persons.isEmpty {
                                Text(event.persons.joined(separator: "・"))
                                    .font(.caption2)
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                    .padding(.bottom, 16)

                    // 縦線
                    if event.id != events.last?.id {
                        Rectangle()
                            .fill(Color.blue.opacity(0.3))
                            .frame(width: 2, height: 16)
                            .padding(.leading, 3)
                    }
                }
            }
        }
    }
}

struct TimelineAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let project: ResearchProject?
    @State private var year = Calendar.current.component(.year, from: Date())
    @State private var month: Int? = nil
    @State private var title = ""
    @State private var detail = ""
    @State private var category = ""
    @State private var source = ""
    @State private var personInput = ""
    @State private var persons: [String] = []

    var body: some View {
        NavigationStack {
            Form {
                Section("日付") {
                    Stepper("西暦: \(year)", value: $year, in: 1800...2100)
                    Picker("月（任意）", selection: $month) {
                        Text("指定なし").tag(nil as Int?)
                        ForEach(1...12, id: \.self) { Text("\($0)月").tag($0 as Int?) }
                    }
                }
                Section("内容") {
                    TextField("イベントタイトル", text: $title)
                    TextField("詳細", text: $detail, axis: .vertical)
                        .lineLimit(3...)
                    TextField("カテゴリー（政治・経済など）", text: $category)
                    TextField("出典", text: $source)
                }
                Section("関連人物") {
                    HStack {
                        TextField("人名", text: $personInput)
                        Button("追加") {
                            let p = personInput.trimmingCharacters(in: .whitespaces)
                            if !p.isEmpty { persons.append(p); personInput = "" }
                        }
                    }
                    ForEach(persons, id: \.self) { Text($0) }
                        .onDelete { persons.remove(atOffsets: $0) }
                }
            }
            .navigationTitle("イベントを追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") { save() }.disabled(title.isEmpty)
                }
            }
        }
    }

    private func save() {
        let event = TimelineEvent(year: year, title: title)
        event.month = month
        event.detail = detail
        event.category = category
        event.sourceTitle = source
        event.persons = persons
        event.project = project
        context.insert(event)
        dismiss()
    }
}

struct TimelineAIImportView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let project: ResearchProject?
    @State private var inputText = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("一次資料・先行研究のテキストを貼り付けてください。AIが年表イベントを自動抽出します。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)

                TextEditor(text: $inputText)
                    .font(.body)
                    .padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .padding(.horizontal)

                if let error = errorMessage {
                    Text(error).font(.caption).foregroundStyle(.red).padding(.horizontal)
                }

                Button {
                    Task { await extractEvents() }
                } label: {
                    if isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Label("AIで抽出", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(inputText.isEmpty || isLoading)
                .padding(.horizontal)
            }
            .navigationTitle("AIで年表抽出")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }

    private func extractEvents() async {
        isLoading = true
        errorMessage = nil
        do {
            let json = try await ClaudeService.extractTimelineEvents(from: inputText)
            guard let data = json.data(using: .utf8),
                  let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]
            else {
                errorMessage = "JSONの解析に失敗しました"
                isLoading = false
                return
            }
            for entry in array {
                guard let year = entry["year"] as? Int,
                      let title = entry["title"] as? String else { continue }
                let event = TimelineEvent(year: year, title: title)
                event.detail = entry["detail"] as? String ?? ""
                event.persons = entry["persons"] as? [String] ?? []
                event.project = project
                context.insert(event)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

// 全文検索から遷移するイベント詳細ビュー
struct TimelineEventDetailView: View {
    @Bindable var event: TimelineEvent

    var body: some View {
        Form {
            Section("日付") {
                LabeledContent("年") { Text("\(event.year)年") }
                if let m = event.month { LabeledContent("月") { Text("\(m)月") } }
                if let d = event.day   { LabeledContent("日") { Text("\(d)日") } }
            }
            Section("内容") {
                TextField("タイトル", text: $event.title)
                TextField("詳細", text: $event.detail, axis: .vertical).lineLimit(3...)
                TextField("カテゴリー", text: $event.category)
                TextField("出典", text: $event.sourceTitle)
            }
            if !event.persons.isEmpty {
                Section("関連人物") {
                    ForEach(event.persons, id: \.self) { Text($0) }
                }
            }
        }
        .navigationTitle(event.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
