import SwiftUI
import SwiftData

struct TasksView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ResearchProject.createdAt) private var projects: [ResearchProject]
    @Query(sort: \ArchiveItem.createdAt, order: .reverse) private var materials: [ArchiveItem]
    @Query(sort: \TimelineEvent.year) private var events: [TimelineEvent]
    @Query(sort: \HistoricalPerson.name) private var persons: [HistoricalPerson]
    @Query(sort: \QuoteCard.createdAt, order: .reverse) private var quoteCards: [QuoteCard]
    @Query(sort: \InterviewRecord.createdAt, order: .reverse) private var interviews: [InterviewRecord]
    @Query(sort: \ResearchQuestion.createdAt, order: .reverse) private var questions: [ResearchQuestion]
    @State private var showAddProject = false

    var body: some View {
        content
            .navigationTitle("タスク")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAddProject = true } label: {
                        Image(systemName: "folder.badge.plus").foregroundStyle(Color.skIndigo)
                    }
                }
            }
            .sheet(isPresented: $showAddProject) { ProjectAddView() }
    }

    @ViewBuilder
    private var content: some View {
        Group {
            if projects.isEmpty {
                emptyState
            } else {
                projectList
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("プロジェクトなし", systemImage: "checklist")
        } description: {
            Text("＋ボタンで研究プロジェクトを追加してください")
        } actions: {
            Button("プロジェクトを追加") { showAddProject = true }
        }
    }

    private var projectList: some View {
        List {
            Section {
                TaskCalendarStrip(projects: projects)
            }
            .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))

            Section("プロジェクト") {
                projectRows
            }
        }
        .listStyle(.insetGrouped)
    }

    private var projectRows: some View {
        ForEach(projects) { project in
            ProjectNavigationRow(
                project: project,
                materialCount: countMaterials(for: project),
                eventCount: countEvents(for: project),
                personCount: countPersons(for: project),
                quoteCount: countQuoteCards(for: project),
                interviewCount: countInterviews(for: project),
                questionCount: countQuestions(for: project)
            )
        }
        .onDelete(perform: deleteProjects)
    }

    private func deleteProjects(at offsets: IndexSet) {
        for i in offsets { context.delete(projects[i]) }
    }

    private func countMaterials(for project: ResearchProject) -> Int {
        materials.filter { $0.project?.id == project.id }.count
    }

    private func countEvents(for project: ResearchProject) -> Int {
        events.filter { $0.project?.id == project.id }.count
    }

    private func countPersons(for project: ResearchProject) -> Int {
        persons.filter { $0.project?.id == project.id }.count
    }

    private func countQuoteCards(for project: ResearchProject) -> Int {
        quoteCards.filter { $0.project?.id == project.id }.count
    }

    private func countInterviews(for project: ResearchProject) -> Int {
        interviews.filter { $0.project?.id == project.id }.count
    }

    private func countQuestions(for project: ResearchProject) -> Int {
        questions.filter { $0.project?.id == project.id }.count
    }
}

struct ProjectNavigationRow: View {
    let project: ResearchProject
    let materialCount: Int
    let eventCount: Int
    let personCount: Int
    let quoteCount: Int
    let interviewCount: Int
    let questionCount: Int

    var body: some View {
        NavigationLink {
            ProjectWorkspaceView(project: project)
        } label: {
            ProjectCard(
                project: project,
                materialCount: materialCount,
                eventCount: eventCount,
                personCount: personCount,
                quoteCount: quoteCount,
                interviewCount: interviewCount,
                questionCount: questionCount
            )
        }
    }
}

struct ProjectCard: View {
    let project: ResearchProject
    let materialCount: Int
    let eventCount: Int
    let personCount: Int
    let quoteCount: Int
    let interviewCount: Int
    let questionCount: Int

    private var doneCount: Int { project.tasks.filter { $0.status == .done }.count }
    private var totalTasks: Int { project.tasks.count }
    private var activeTasks: Int { project.tasks.filter { $0.status != .done }.count }
    private var progress: Double { totalTasks == 0 ? 0 : Double(doneCount) / Double(totalTasks) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: project.type.icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color.skBlue)
                    .frame(width: 38, height: 38)
                    .background(Color.skBlue.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 4) {
                    Text(project.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Text(project.type.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let deadline = project.deadline {
                    SKMetaChip(
                        text: deadline.formatted(date: .abbreviated, time: .omitted),
                        color: deadline < Date() ? .skRose : .skSlate
                    )
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("進捗")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(doneCount)/\(totalTasks)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: progress)
                    .tint(Color.skBlue)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ProjectStatChip(title: "タスク", value: "\(activeTasks)", color: .skRose)
                ProjectStatChip(title: "資料", value: "\(materialCount)", color: .skBlue)
                ProjectStatChip(title: "引用", value: "\(quoteCount)", color: .skIndigo)
                ProjectStatChip(title: "面接", value: "\(interviewCount)", color: .skTeal)
                ProjectStatChip(title: "問い", value: "\(questionCount)", color: .skAmber)
                ProjectStatChip(title: "年表", value: "\(eventCount)", color: .skSlate)
            }
        }
        .padding(.vertical, 6)
    }
}

struct ProjectStatChip: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.caption.weight(.bold))
                .monospacedDigit()
            Text(title)
                .font(.caption2)
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct ProjectWorkspaceView: View {
    @Bindable var project: ResearchProject
    @Query(sort: \ArchiveItem.createdAt, order: .reverse) private var materials: [ArchiveItem]
    @Query(sort: \TimelineEvent.year) private var events: [TimelineEvent]
    @Query(sort: \HistoricalPerson.name) private var persons: [HistoricalPerson]
    @Query(sort: \QuoteCard.createdAt, order: .reverse) private var quoteCards: [QuoteCard]
    @Query(sort: \InterviewRecord.createdAt, order: .reverse) private var interviews: [InterviewRecord]
    @Query(sort: \ResearchQuestion.createdAt, order: .reverse) private var questions: [ResearchQuestion]
    @State private var selectedArea: ProjectArea = .overview

    private var projectMaterials: [ArchiveItem] { materials.filter { $0.project?.id == project.id } }
    private var projectEvents: [TimelineEvent] { events.filter { $0.project?.id == project.id } }
    private var projectPersons: [HistoricalPerson] { persons.filter { $0.project?.id == project.id } }
    private var projectQuotes: [QuoteCard] { quoteCards.filter { $0.project?.id == project.id } }
    private var projectInterviews: [InterviewRecord] { interviews.filter { $0.project?.id == project.id } }
    private var projectQuestions: [ResearchQuestion] { questions.filter { $0.project?.id == project.id } }

    var body: some View {
        VStack(spacing: 0) {
            ProjectAreaSwitcher(selectedArea: $selectedArea)

            switch selectedArea {
            case .overview:
                ProjectOverviewView(
                    project: project,
                    materialCount: projectMaterials.count,
                    eventCount: projectEvents.count,
                    personCount: projectPersons.count,
                    quoteCount: projectQuotes.count,
                    interviewCount: projectInterviews.count,
                    questionCount: projectQuestions.count,
                    selectedArea: $selectedArea
                )
            case .tasks:
                List {
                    Section {
                        ProjectTaskSection(project: project)
                    } header: {
                        ProjectHeader(project: project)
                    }
                }
                .listStyle(.insetGrouped)
            case .materials:
                ArchiveView(project: project)
            case .quotes:
                QuoteCardListView(project: project)
            case .citations:
                BibliographyView(project: project)
            case .interviews:
                InterviewListView(project: project)
            case .questions:
                ResearchQuestionListView(project: project)
            case .timeline:
                TimelineView(project: project)
            case .people:
                PersonListView(project: project)
            }
        }
        .background(Color.skGrouped)
        .navigationTitle(project.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    enum ProjectArea: String, CaseIterable, Identifiable {
        case overview = "概要"
        case tasks = "タスク"
        case materials = "資料"
        case quotes = "引用カード"
        case citations = "文献リスト"
        case interviews = "インタビュー"
        case questions = "問い/仮説"
        case timeline = "年表"
        case people = "人物"

        var id: String { rawValue }
    }
}

struct ProjectAreaSwitcher: View {
    @Binding var selectedArea: ProjectWorkspaceView.ProjectArea

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ProjectWorkspaceView.ProjectArea.allCases) { area in
                    Button {
                        selectedArea = area
                    } label: {
                        Text(area.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(selectedArea == area ? Color.skNavy : Color(.systemGray5), in: Capsule())
                            .foregroundStyle(selectedArea == area ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .padding(.top, 8)
        .padding(.bottom, 6)
    }
}

struct ProjectOverviewView: View {
    @Bindable var project: ResearchProject
    let materialCount: Int
    let eventCount: Int
    let personCount: Int
    let quoteCount: Int
    let interviewCount: Int
    let questionCount: Int
    @Binding var selectedArea: ProjectWorkspaceView.ProjectArea

    private var activeTasks: [ResearchTask] {
        Array(project.tasks
            .filter { $0.status != .done }
            .sorted { ($0.deadline ?? .distantFuture) < ($1.deadline ?? .distantFuture) }
            .prefix(4))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label(project.type.rawValue, systemImage: project.type.icon)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.skBlue)
                        Spacer()
                        if let deadline = project.deadline {
                            Label(deadline.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                                .font(.caption)
                                .foregroundStyle(deadline < Date() ? Color.skRose : Color.skSlate)
                        }
                    }
                    Text(project.title)
                        .font(.system(size: 24, weight: .bold))
                    if !project.notes.isEmpty {
                        Text(project.notes)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(16)
                .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ProjectOverviewButton(title: "タスク", value: "\(project.tasks.filter { $0.status != .done }.count)", icon: "checklist", color: .skRose) {
                        selectedArea = .tasks
                    }
                    ProjectOverviewButton(title: "資料", value: "\(materialCount)", icon: "tray.full.fill", color: .skBlue) {
                        selectedArea = .materials
                    }
                    ProjectOverviewButton(title: "引用カード", value: "\(quoteCount)", icon: "quote.bubble.fill", color: .skIndigo) {
                        selectedArea = .quotes
                    }
                    ProjectOverviewButton(title: "文献リスト", value: "\(materialCount)", icon: "book.closed.fill", color: .skSlate) {
                        selectedArea = .citations
                    }
                    ProjectOverviewButton(title: "インタビュー", value: "\(interviewCount)", icon: "person.2.fill", color: .skTeal) {
                        selectedArea = .interviews
                    }
                    ProjectOverviewButton(title: "問い/仮説", value: "\(questionCount)", icon: "questionmark.bubble.fill", color: .skAmber) {
                        selectedArea = .questions
                    }
                    ProjectOverviewButton(title: "年表", value: "\(eventCount)", icon: "calendar.badge.clock", color: .skAmber) {
                        selectedArea = .timeline
                    }
                    ProjectOverviewButton(title: "人物", value: "\(personCount)", icon: "person.2.fill", color: .skTeal) {
                        selectedArea = .people
                    }
                }

                if !activeTasks.isEmpty {
                    SKSectionHeader(title: "次のタスク", trailing: "\(activeTasks.count)件")
                    VStack(spacing: 0) {
                        ForEach(activeTasks) { task in
                            TaskRow(task: task)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                            if task.id != activeTasks.last?.id {
                                Divider().padding(.leading, 44)
                            }
                        }
                    }
                    .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
                }
            }
            .padding(16)
        }
    }
}

struct ProjectOverviewButton: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 36, height: 36)
                    .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 1) {
                    Text(value)
                        .font(.title3.bold())
                        .monospacedDigit()
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

enum CitationStyle: String, CaseIterable, Identifiable {
    case apa = "APA"
    case chicago = "Chicago"
    case mla = "MLA"
    case japanese = "日本語論文"

    var id: String { rawValue }
}

struct BibliographyView: View {
    let project: ResearchProject
    @Query(sort: \ArchiveItem.author) private var allItems: [ArchiveItem]
    @State private var style: CitationStyle = .apa

    private var items: [ArchiveItem] {
        allItems.filter { $0.project?.id == project.id }
            .sorted { citationSortKey($0) < citationSortKey($1) }
    }

    private var bibliographyText: String {
        items.map { citation(for: $0, style: style) }.joined(separator: "\n")
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("形式", selection: $style) {
                ForEach(CitationStyle.allCases) { style in
                    Text(style.rawValue).tag(style)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            if items.isEmpty {
                ContentUnavailableView {
                    Label("文献リストが空です", systemImage: "book.closed")
                } description: {
                    Text("このプロジェクトの資料に著者・年・タイトルを入れると文献リストを生成できます")
                }
            } else {
                List {
                    Section {
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(citation(for: item, style: style))
                                    .font(.callout)
                                    .textSelection(.enabled)
                                HStack {
                                    SKMetaChip(text: item.type.rawValue, color: item.type.color)
                                    if !item.tags.isEmpty {
                                        SKMetaChip(text: "#\(item.tags.first ?? "")", color: .skIndigo)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text("\(style.rawValue) 形式")
                    }

                    Section("一括コピー用") {
                        Text(bibliographyText)
                            .font(.caption)
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .navigationTitle("文献リスト")
    }

    private func citationSortKey(_ item: ArchiveItem) -> String {
        "\(item.author) \(item.publishedYear) \(item.title)"
    }

    private func citation(for item: ArchiveItem, style: CitationStyle) -> String {
        let author = item.author.isEmpty ? "著者不明" : item.author
        let year = item.publishedYear.isEmpty ? "n.d." : item.publishedYear
        let title = item.title.isEmpty ? "無題" : item.title

        switch style {
        case .apa:
            return "\(author). (\(year)). \(title)."
        case .chicago:
            return "\(author). \(title). \(year)."
        case .mla:
            return "\(author). \"\(title).\" \(year)."
        case .japanese:
            return "\(author)（\(year)）「\(title)」。"
        }
    }
}

struct QuoteCardListView: View {
    @Environment(\.modelContext) private var context
    let project: ResearchProject
    @Query(sort: \QuoteCard.createdAt, order: .reverse) private var allCards: [QuoteCard]
    @State private var showAdd = false

    private var cards: [QuoteCard] {
        allCards.filter { $0.project?.id == project.id }
    }

    var body: some View {
        List {
            if cards.isEmpty {
                ContentUnavailableView {
                    Label("引用カードが空です", systemImage: "quote.bubble")
                } description: {
                    Text("引用文、解釈、使う章、出典ページをカード化できます")
                }
            } else {
                ForEach(cards) { card in
                    NavigationLink {
                        QuoteCardDetailView(card: card, project: project)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(card.quote.isEmpty ? "引用文なし" : card.quote)
                                .font(.callout.weight(.semibold))
                                .lineLimit(3)
                            HStack {
                                if !card.sourceTitle.isEmpty {
                                    SKMetaChip(text: card.sourceTitle, color: .skBlue)
                                }
                                if !card.sourcePage.isEmpty {
                                    SKMetaChip(text: "p.\(card.sourcePage)", color: .skSlate)
                                }
                                if !card.targetChapter.isEmpty {
                                    SKMetaChip(text: card.targetChapter, color: .skTeal)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete { offsets in
                    for i in offsets { context.delete(cards[i]) }
                }
            }
        }
        .navigationTitle("引用カード")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            QuoteCardAddView(project: project)
        }
    }
}

struct QuoteCardAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let project: ResearchProject
    @State private var quote = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("引用文", text: $quote, axis: .vertical)
                    .lineLimit(3...)
            }
            .navigationTitle("引用カードを追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") {
                        let card = QuoteCard(quote: quote)
                        card.project = project
                        context.insert(card)
                        dismiss()
                    }
                    .disabled(quote.isEmpty)
                }
            }
        }
    }
}

struct QuoteCardDetailView: View {
    @Bindable var card: QuoteCard
    let project: ResearchProject
    @Query(sort: \ArchiveItem.title) private var allItems: [ArchiveItem]

    private var projectItems: [ArchiveItem] {
        allItems.filter { $0.project?.id == project.id }
    }

    var body: some View {
        Form {
            Section("引用") {
                TextEditor(text: $card.quote).frame(minHeight: 100)
            }
            Section("解釈") {
                TextEditor(text: $card.interpretation).frame(minHeight: 100)
            }
            Section("使う場所") {
                TextField("使う章・節", text: $card.targetChapter)
                TextField("出典ページ", text: $card.sourcePage)
            }
            Section("出典") {
                Picker("資料", selection: sourceSelection) {
                    Text("手入力").tag(nil as UUID?)
                    ForEach(projectItems) { item in
                        Text(item.title).tag(item.id as UUID?)
                    }
                }
                TextField("出典タイトル", text: $card.sourceTitle)
            }
            Section("タグ") {
                TagEditor(tags: $card.tags)
            }
        }
        .navigationTitle("引用カード")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var sourceSelection: Binding<UUID?> {
        Binding {
            card.sourceItem?.id
        } set: { newValue in
            let item = projectItems.first { $0.id == newValue }
            card.sourceItem = item
            if let item { card.sourceTitle = item.title }
        }
    }
}

struct InterviewListView: View {
    @Environment(\.modelContext) private var context
    let project: ResearchProject
    @Query(sort: \InterviewRecord.createdAt, order: .reverse) private var allRecords: [InterviewRecord]
    @State private var showAdd = false

    private var records: [InterviewRecord] {
        allRecords.filter { $0.project?.id == project.id }
    }

    var body: some View {
        List {
            if records.isEmpty {
                ContentUnavailableView {
                    Label("インタビュー記録が空です", systemImage: "person.2")
                } description: {
                    Text("対象者コード、同意状況、録音、文字起こし、匿名化メモを管理できます")
                }
            } else {
                ForEach(records) { record in
                    NavigationLink {
                        InterviewDetailView(record: record)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(record.participantCode)
                                .font(.callout.weight(.bold))
                            HStack {
                                SKMetaChip(text: record.consentStatus.rawValue, color: record.consentStatus == .granted ? .skTeal : .skAmber)
                                if let date = record.interviewDate {
                                    SKMetaChip(text: date.formatted(date: .abbreviated, time: .omitted), color: .skSlate)
                                }
                                if !record.audioFilename.isEmpty {
                                    SKMetaChip(text: "録音あり", color: .skBlue)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete { offsets in
                    for i in offsets { context.delete(records[i]) }
                }
            }
        }
        .navigationTitle("インタビュー")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            InterviewAddView(project: project)
        }
    }
}

struct InterviewAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let project: ResearchProject
    @State private var code = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("対象者コード（例: P001）", text: $code)
            }
            .navigationTitle("インタビューを追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") {
                        let record = InterviewRecord(participantCode: code)
                        record.project = project
                        context.insert(record)
                        dismiss()
                    }
                    .disabled(code.isEmpty)
                }
            }
        }
    }
}

struct InterviewDetailView: View {
    @Bindable var record: InterviewRecord
    @State private var hasDate = false
    @State private var date = Date()

    var body: some View {
        Form {
            Section("対象者") {
                TextField("対象者コード", text: $record.participantCode)
                TextField("対象者メモ", text: $record.participantMemo, axis: .vertical)
                    .lineLimit(3...)
            }
            Section("同意・日程") {
                Picker("同意状況", selection: $record.consentStatus) {
                    ForEach(ConsentStatus.allCases, id: \.self) { status in
                        Text(status.rawValue).tag(status)
                    }
                }
                Toggle("実施日あり", isOn: $hasDate)
                    .onAppear {
                        hasDate = record.interviewDate != nil
                        date = record.interviewDate ?? Date()
                    }
                    .onChange(of: hasDate) { _, value in
                        record.interviewDate = value ? date : nil
                    }
                if hasDate {
                    DatePicker("実施日", selection: $date, displayedComponents: .date)
                        .onChange(of: date) { _, value in record.interviewDate = value }
                }
            }
            Section("録音・文字起こし") {
                TextField("録音ファイル名", text: $record.audioFilename)
                TextEditor(text: $record.transcript).frame(minHeight: 120)
            }
            Section("匿名化メモ") {
                TextEditor(text: $record.anonymizedMemo).frame(minHeight: 120)
            }
            Section("タグ") {
                TagEditor(tags: $record.tags)
            }
        }
        .navigationTitle(record.participantCode)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ResearchQuestionListView: View {
    @Environment(\.modelContext) private var context
    let project: ResearchProject
    @Query(sort: \ResearchQuestion.createdAt, order: .reverse) private var allQuestions: [ResearchQuestion]
    @State private var showAdd = false

    private var questions: [ResearchQuestion] {
        allQuestions.filter { $0.project?.id == project.id }
    }

    var body: some View {
        List {
            if questions.isEmpty {
                ContentUnavailableView {
                    Label("問い・仮説が空です", systemImage: "questionmark.bubble")
                } description: {
                    Text("研究問い、仮説、変数、操作化、検証状況を管理できます")
                }
            } else {
                ForEach(questions) { question in
                    NavigationLink {
                        ResearchQuestionDetailView(item: question)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(question.title)
                                .font(.callout.weight(.bold))
                            Text(question.question.isEmpty ? "研究問い未入力" : question.question)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                            SKMetaChip(text: question.status.rawValue, color: question.status == .supported ? .skTeal : .skAmber)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete { offsets in
                    for i in offsets { context.delete(questions[i]) }
                }
            }
        }
        .navigationTitle("問い/仮説")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            ResearchQuestionAddView(project: project)
        }
    }
}

struct ResearchQuestionAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let project: ResearchProject
    @State private var title = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("タイトル", text: $title)
            }
            .navigationTitle("問い/仮説を追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") {
                        let item = ResearchQuestion(title: title)
                        item.project = project
                        context.insert(item)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}

struct ResearchQuestionDetailView: View {
    @Bindable var item: ResearchQuestion

    var body: some View {
        Form {
            Section("概要") {
                TextField("タイトル", text: $item.title)
                Picker("検証状況", selection: $item.status) {
                    ForEach(ResearchQuestionStatus.allCases, id: \.self) { status in
                        Text(status.rawValue).tag(status)
                    }
                }
            }
            Section("研究問い") {
                TextEditor(text: $item.question).frame(minHeight: 90)
            }
            Section("仮説") {
                TextEditor(text: $item.hypothesis).frame(minHeight: 90)
            }
            Section("変数") {
                TextEditor(text: $item.variables).frame(minHeight: 90)
            }
            Section("操作化") {
                TextEditor(text: $item.operationalization).frame(minHeight: 100)
            }
            Section("メモ") {
                TextEditor(text: $item.notes).frame(minHeight: 80)
            }
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct TaskCalendarStrip: View {
    let projects: [ResearchProject]
    @State private var selectedDate = Date()

    private var tasksWithDeadline: [ResearchTask] {
        projects.flatMap(\.tasks).filter { $0.deadline != nil && $0.status != .done }
    }

    private var tasksByDate: [Date: [ResearchTask]] {
        Dictionary(grouping: tasksWithDeadline) { task in
            Calendar.current.startOfDay(for: task.deadline!)
        }
    }

    private var selectedTasks: [ResearchTask] {
        tasksByDate[Calendar.current.startOfDay(for: selectedDate)] ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("締切カレンダー")
                .font(.headline)

            CalendarGrid(selectedDate: $selectedDate, markedDates: Set(tasksByDate.keys))

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text(selectedDate.formatted(date: .complete, time: .omitted))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                if selectedTasks.isEmpty {
                    Text("この日の締切はありません")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(selectedTasks) { task in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(task.priority == .high ? Color.skRose : task.priority == .medium ? Color.skAmber : Color.skSlate)
                                .frame(width: 7, height: 7)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(task.title)
                                    .font(.caption.weight(.semibold))
                                if let project = task.project {
                                    Text(project.title)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                        }
                    }
                }
            }
        }
        .padding(4)
    }
}

struct ProjectWorkspaceLinks: View {
    let project: ResearchProject

    var body: some View {
        HStack(spacing: 10) {
            NavigationLink {
                ArchiveView(project: project)
            } label: {
                ProjectLinkPill(title: "資料", icon: "tray.full.fill", color: .skBlue)
            }

            NavigationLink {
                TimelineView(project: project)
            } label: {
                ProjectLinkPill(title: "年表", icon: "calendar.badge.clock", color: .skAmber)
            }

            NavigationLink {
                PersonListView(project: project)
            } label: {
                ProjectLinkPill(title: "人物", icon: "person.2.fill", color: .skTeal)
            }
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }
}

struct ProjectLinkPill: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(color)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct ProjectHeader: View {
    let project: ResearchProject

    var doneCount: Int { project.tasks.filter { $0.status == .done }.count }
    var total: Int { project.tasks.count }
    var progress: Double { total == 0 ? 0 : Double(doneCount) / Double(total) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: project.type.icon)
                    .foregroundStyle(Color.skIndigo)
                    .font(.caption.bold())
                Text(project.type.rawValue)
                    .font(.caption.bold())
                    .foregroundStyle(Color.skIndigo)
                Spacer()
                if let deadline = project.deadline {
                    Label(deadline.formatted(date: .abbreviated, time: .omitted),
                          systemImage: "calendar")
                        .font(.caption2)
                        .foregroundStyle(deadline < Date() ? .red : .secondary)
                }
            }
            Text(project.title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.primary)
            if total > 0 {
                HStack(spacing: 8) {
                    ProgressView(value: progress)
                        .tint(Color.skIndigo)
                        .frame(maxWidth: .infinity)
                    Text("\(doneCount)/\(total)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .padding(.vertical, 4)
        .textCase(nil)
    }
}

struct ProjectTaskSection: View {
    @Environment(\.modelContext) private var context
    @Bindable var project: ResearchProject
    @State private var showAddTask = false

    var sorted: [ResearchTask] {
        project.tasks.sorted { $0.createdAt < $1.createdAt }
    }

    var body: some View {
        ForEach(sorted) { task in
            TaskRow(task: task)
        }
        .onDelete { offsets in
            for i in offsets { context.delete(sorted[i]) }
        }

        Button {
            showAddTask = true
        } label: {
            Label("タスクを追加", systemImage: "plus.circle")
                .font(.subheadline)
                .foregroundStyle(.blue)
        }
        .sheet(isPresented: $showAddTask) { TaskAddView(project: project) }
    }
}

struct TaskRow: View {
    @Bindable var task: ResearchTask

    var body: some View {
        HStack {
            Button {
                let wasDone = task.status == .done
                task.status = wasDone ? .todo : .done
                if !wasDone {
                    // タスクが完了になったら通知をキャンセル
                    NotificationService.cancelTaskNotifications(taskId: task.id)
                }
            } label: {
                Image(systemName: task.status.icon)
                    .foregroundStyle(task.status == .done ? .green : .secondary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .strikethrough(task.status == .done)
                    .foregroundStyle(task.status == .done ? .secondary : .primary)
                HStack {
                    PriorityBadge(priority: task.priority)
                    if let deadline = task.deadline {
                        Text(deadline.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(deadline < Date() ? .red : .secondary)
                    }
                }
            }
        }
    }
}

struct PriorityBadge: View {
    let priority: TaskPriority
    var color: Color {
        switch priority {
        case .high:   return .red
        case .medium: return .orange
        case .low:    return .gray
        }
    }
    var body: some View {
        Text(priority.rawValue)
            .font(.caption2)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

struct ProjectAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var type: ProjectType = .masters
    @State private var deadline: Date = Calendar.current.date(byAdding: .month, value: 6, to: Date())!
    @State private var hasDeadline = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("プロジェクト名", text: $title)
                Picker("種別", selection: $type) {
                    ForEach(ProjectType.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Toggle("締切あり", isOn: $hasDeadline)
                if hasDeadline {
                    DatePicker("締切", selection: $deadline, displayedComponents: .date)
                }
            }
            .navigationTitle("プロジェクトを追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") { save() }.disabled(title.isEmpty)
                }
            }
        }
    }

    private func save() {
        let p = ResearchProject(title: title, type: type)
        if hasDeadline { p.deadline = deadline }
        context.insert(p)
        dismiss()
    }
}

struct TaskAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let project: ResearchProject
    @State private var title = ""
    @State private var priority: TaskPriority = .medium
    @State private var hasDeadline = false
    @State private var deadline = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField("タスク名", text: $title)
                Picker("優先度", selection: $priority) {
                    ForEach(TaskPriority.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Toggle("締切あり", isOn: $hasDeadline)
                if hasDeadline {
                    DatePicker("締切", selection: $deadline, displayedComponents: .date)
                }
            }
            .navigationTitle("タスクを追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") { save() }.disabled(title.isEmpty)
                }
            }
        }
    }

    private func save() {
        let task = ResearchTask(title: title, priority: priority)
        if hasDeadline { task.deadline = deadline }
        task.project = project
        project.tasks.append(task)
        Task { await NotificationService.scheduleTaskDeadline(task: task) }
        dismiss()
    }
}
