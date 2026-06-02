import SwiftUI
import SwiftData

struct ContentView: View {
    @AppStorage("color_scheme_pref") private var schemePref = 0
    @AppStorage("selected_tab") private var selectedTab = 0
    @AppStorage("has_seen_intro") private var hasSeenIntro = false
    @AppStorage("active_project_id") private var activeProjectID = ""
    @Query(sort: \ResearchProject.createdAt) private var projects: [ResearchProject]
    @State private var showIntro = false
    @State private var showSettings = false
    @State private var showSearch = false

    private var activeProject: ResearchProject? {
        projects.first { $0.id.uuidString == activeProjectID }
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            // 0: ダッシュボード（ホーム）
            NavigationStack { DashboardView() }
                .tabItem { Label("ホーム", systemImage: "house.fill") }
                .tag(0)

            // 1: 保管庫（資料）
            NavigationStack { MaterialsView(project: activeProject) }
                .tabItem { Label("保管庫", systemImage: "tray.full.fill") }
                .tag(1)

            // 2: タスク
            NavigationStack { TasksView() }
                .tabItem { Label("タスク", systemImage: "checklist") }
                .tag(2)

            // 3: ノート
            NavigationStack { MemoListView(project: activeProject) }
                .tabItem { Label("ノート", systemImage: "note.text") }
                .tag(3)

            // 4: カメラ・取込
            NavigationStack { CaptureWorkspaceView() }
                .tabItem { Label("カメラ", systemImage: "camera.viewfinder") }
                .tag(4)

            // 5: AI Hub
            NavigationStack {
                HomeView(project: activeProject, showSettings: $showSettings, showSearch: $showSearch)
            }
            .sheet(isPresented: $showSearch) { GlobalSearchView() }
            .tabItem { Label("AI Hub", systemImage: "sparkles") }
            .tag(5)
        }
        .preferredColorScheme(resolvedScheme)
        .onAppear {
            if !hasSeenIntro { showIntro = true }
            // スクリーンショット用: INITIAL_TAB 環境変数でタブ指定
            if let t = ProcessInfo.processInfo.environment["INITIAL_TAB"], let i = Int(t) {
                selectedTab = i
            }
        }
        .sheet(isPresented: $showIntro) {
            IntroSheet {
                hasSeenIntro = true
                showIntro = false
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    private var resolvedScheme: ColorScheme? {
        switch schemePref {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }
}

struct IntroSheet: View {
    let onContinue: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: "graduationcap.fill")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(Color.skBlue)
                            .frame(width: 62, height: 62)
                            .background(Color.skBlue.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

                        Text("ScholarKitへようこそ")
                            .font(.system(size: 30, weight: .bold))
                        Text("資料、ノート、タスク、スキャン、AI支援を研究の流れにまとめる作業台です。")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(spacing: 12) {
                        IntroFeatureRow(icon: "tray.full.fill", title: "資料を集める", subtitle: "PDF、画像、OCR結果、本棚情報を保管庫にまとめます。", color: .skBlue)
                        IntroFeatureRow(icon: "note.text", title: "ノートに残す", subtitle: "授業メモ、読書メモ、音声メモを研究素材として積み上げます。", color: .skTeal)
                        IntroFeatureRow(icon: "checklist", title: "締切まで進める", subtitle: "プロジェクト、タスク、カレンダーで次の一手を見失いません。", color: .skRose)
                        IntroFeatureRow(icon: "sparkles", title: "AIは受付サーバー経由", subtitle: "スマホにAI APIキーは保存しません。設定画面で自分のAI接続URLを指定します。", color: .skAmber)
                    }

                    Button(action: onContinue) {
                        Text("はじめる")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.skNavy)
                    .padding(.top, 4)
                }
                .padding(22)
            }
            .navigationTitle("初回ガイド")
            .navigationBarTitleDisplayMode(.inline)
        }
        .interactiveDismissDisabled()
    }
}

private struct IntroFeatureRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 38, height: 38)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
    }
}

struct HomeView: View {
    let project: ResearchProject?
    @Binding var showSettings: Bool
    @Binding var showSearch: Bool

    @Query(sort: \ArchiveItem.createdAt, order: .reverse) private var archiveItems: [ArchiveItem]
    @Query(sort: \ResearchTask.createdAt, order: .reverse) private var tasks: [ResearchTask]
    @Query(sort: \Memo.updatedAt, order: .reverse) private var memos: [Memo]
    @Query(sort: \ScanSession.createdAt, order: .reverse) private var scanSessions: [ScanSession]

    private var scopedArchiveItems: [ArchiveItem] {
        guard let project else { return archiveItems }
        return archiveItems.filter { $0.project?.id == project.id }
    }

    private var scopedTasks: [ResearchTask] {
        guard let project else { return tasks }
        return project.tasks
    }

    private var scopedMemos: [Memo] {
        guard let project else { return memos }
        return memos.filter { $0.project?.id == project.id }
    }

    private var activeTasks: [ResearchTask] {
        Array(scopedTasks.filter { $0.status != .done }
            .sorted { lhs, rhs in
                switch (lhs.deadline, rhs.deadline) {
                case let (l?, r?): return l < r
                case (_?, nil): return true
                case (nil, _?): return false
                case (nil, nil): return lhs.createdAt > rhs.createdAt
                }
            }
            .prefix(4))
    }

    private var pinnedOrRecentMemos: [Memo] {
        Array(scopedMemos.sorted {
            if $0.isPinned != $1.isPinned { return $0.isPinned && !$1.isPinned }
            return $0.updatedAt > $1.updatedAt
        }.prefix(3))
    }

    private var overdueCount: Int {
        tasks.filter { task in
            if let project, task.project?.id != project.id { return false }
            guard let deadline = task.deadline else { return false }
            return task.status != .done && deadline < Calendar.current.startOfDay(for: Date())
        }.count
    }

    private var todayTask: ResearchTask? {
        activeTasks.first { task in
            guard let deadline = task.deadline else { return false }
            return Calendar.current.isDateInToday(deadline)
        } ?? activeTasks.first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                TodayFocusCard(task: todayTask, overdueCount: overdueCount)

                if let project {
                    HStack {
                        Label("作業中: \(project.title)", systemImage: "folder.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.skBlue)
                        Spacer()
                        Text("歯車で変更")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(Color.skBlue.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    SKMetricTile(title: "資料", value: "\(scopedArchiveItems.count)", icon: "tray.full.fill", color: .skBlue)
                    SKMetricTile(title: "未完了", value: "\(scopedTasks.filter { $0.status != .done }.count)", icon: "checklist", color: .skRose)
                    SKMetricTile(title: "ノート", value: "\(scopedMemos.count)", icon: "note.text", color: .skTeal)
                    SKMetricTile(title: "スキャン", value: "\(scanSessions.reduce(0) { $0 + $1.imageCount })", icon: "doc.viewfinder", color: .skAmber)
                }

                SKSectionHeader(title: "クイック作成")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                    NavigationLink { ArchiveView(project: project) } label: {
                        SKQuickAction(title: "資料", icon: "doc.badge.plus", color: .skBlue)
                    }
                    NavigationLink { MemoListView(project: project) } label: {
                        SKQuickAction(title: "メモ", icon: "square.and.pencil", color: .skTeal)
                    }
                    NavigationLink { CameraView() } label: {
                        SKQuickAction(title: "スキャン", icon: "camera.viewfinder", color: .skAmber)
                    }
                    NavigationLink { SupportView() } label: {
                        SKQuickAction(title: "AI相談", icon: "sparkles", color: .skIndigo)
                    }
                }
                .buttonStyle(.plain)

                if !activeTasks.isEmpty {
                    SKSectionHeader(title: "次に進める", trailing: "\(activeTasks.count)件")
                    VStack(spacing: 0) {
                        ForEach(activeTasks) { task in
                            NavigationLink { TasksView() } label: {
                                HomeTaskRow(task: task)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
                }

                if !scopedArchiveItems.isEmpty {
                    SKSectionHeader(title: "最近の資料", trailing: "最新\(min(scopedArchiveItems.count, 4))件")
                    VStack(spacing: 0) {
                        ForEach(Array(scopedArchiveItems.prefix(4))) { item in
                            NavigationLink { ArchiveDetailView(item: item) } label: {
                                HomeMaterialRow(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
                }

                if !pinnedOrRecentMemos.isEmpty {
                    SKSectionHeader(title: "ノート")
                    VStack(spacing: 0) {
                        ForEach(pinnedOrRecentMemos) { memo in
                            NavigationLink { MemoEditorView(memo: memo) } label: {
                                HomeMemoRow(memo: memo)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
                }

                SKSectionHeader(title: "研究ツール")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ToolLinkCard(title: "年表", subtitle: "時系列・出来事を整理", icon: "calendar.badge.clock", color: .skBlue) {
                        TimelineView()
                    }
                    ToolLinkCard(title: "人物整理", subtitle: "登場人物・関係を管理", icon: "person.2.fill", color: .skTeal) {
                        PersonListView()
                    }
                    ToolLinkCard(title: "カレンダー", subtitle: "締切を日程で確認", icon: "calendar", color: .skRose) {
                        ResearchCalendarView()
                    }
                    ToolLinkCard(title: "AI サポート", subtitle: "資格・就活・文章添削", icon: "bubble.left.and.sparkles.fill", color: .skIndigo) {
                        SupportView()
                    }
                    ToolLinkCard(title: "ファイル命名", subtitle: "AIで資料名を整える", icon: "wand.and.sparkles", color: .skAmber) {
                        RenameView()
                    }
                    ToolLinkCard(title: "学内図書館", subtitle: "検索先へすぐ移動", icon: "building.columns.fill", color: .skSlate) {
                        LibraryBrowserView()
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 18)
        }
        .background(Color.skGrouped)
        .navigationTitle("今日の研究")
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button { showSearch = true } label: {
                    Image(systemName: "magnifyingglass")
                }
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
    }
}

private struct TodayFocusCard: View {
    let task: ResearchTask?
    let overdueCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(Date().formatted(date: .abbreviated, time: .omitted), systemImage: "sun.max.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.78))
                Spacer()
                if overdueCount > 0 {
                    Text("遅れ \(overdueCount)")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.white.opacity(0.16), in: Capsule())
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("次に進める")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.72))
                Text(task?.title ?? "資料を追加して、研究の拠点を作る")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                Text(taskSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(2)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.skNavy, Color.skTeal],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 8)
        )
    }

    private var taskSubtitle: String {
        guard let task else {
            return "保管庫、ノート、スキャンをホームから動かせるようにした。ここが新しい司令盤。"
        }
        if let deadline = task.deadline {
            return "\(task.priority.rawValue)優先度 / 締切 \(deadline.formatted(date: .abbreviated, time: .omitted))"
        }
        return "\(task.priority.rawValue)優先度 / 期限なし"
    }
}

private struct HomeTaskRow: View {
    let task: ResearchTask

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(priorityColor)
                .frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                HStack(spacing: 6) {
                    SKMetaChip(text: task.priority.rawValue, color: priorityColor)
                    if let deadline = task.deadline {
                        SKMetaChip(text: deadline.formatted(date: .abbreviated, time: .omitted), color: deadline < Date() ? .skRose : .skSlate)
                    }
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var priorityColor: Color {
        switch task.priority {
        case .high: return .skRose
        case .medium: return .skAmber
        case .low: return .skSlate
        }
    }
}

private struct HomeMaterialRow: View {
    let item: ArchiveItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.type.icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(item.type.color)
                .frame(width: 36, height: 36)
                .background(item.type.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 5) {
                Text(item.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                HStack(spacing: 6) {
                    SKMetaChip(text: item.type.rawValue, color: item.type.color)
                    if !item.author.isEmpty {
                        SKMetaChip(text: item.author)
                    }
                    if !item.publishedYear.isEmpty {
                        SKMetaChip(text: item.publishedYear)
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

private struct HomeMemoRow: View {
    let memo: Memo

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: memo.isPinned ? "pin.fill" : "note.text")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(memo.isPinned ? Color.skAmber : Color.skTeal)
                .frame(width: 36, height: 36)
                .background((memo.isPinned ? Color.skAmber : Color.skTeal).opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 4) {
                Text(memo.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(memo.content.isEmpty ? memo.updatedAt.formatted(date: .abbreviated, time: .shortened) : String(memo.content.prefix(72)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

private struct ToolLinkCard<Destination: View>: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    private let destination: Destination

    init(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        @ViewBuilder destination: () -> Destination
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.color = color
        self.destination = destination()
    }

    var body: some View {
        NavigationLink {
            destination
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 36, height: 36)
                    .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct MaterialsView: View {
    let project: ResearchProject?
    @State private var selectedPane: MaterialPane = .archive

    var body: some View {
        VStack(spacing: 0) {
            Picker("資料", selection: $selectedPane) {
                ForEach(MaterialPane.allCases) { pane in
                    Text(pane.rawValue).tag(pane)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 6)

            switch selectedPane {
            case .archive:
                ArchiveView(project: project)
            case .bookshelf:
                BookshelfView()
            case .library:
                LibraryBrowserView()
            }
        }
        .background(Color.skGrouped)
    }

    private enum MaterialPane: String, CaseIterable, Identifiable {
        case archive = "保管庫"
        case bookshelf = "本棚"
        case library = "図書館"
        var id: String { rawValue }
    }
}

struct CaptureWorkspaceView: View {
    @State private var selectedPane: CapturePane = .camera

    var body: some View {
        VStack(spacing: 0) {
            Picker("取込", selection: $selectedPane) {
                ForEach(CapturePane.allCases) { pane in
                    Text(pane.rawValue).tag(pane)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 6)

            switch selectedPane {
            case .camera:
                CameraView()
            case .rename:
                RenameView()
            }
        }
        .background(Color.skGrouped)
    }

    private enum CapturePane: String, CaseIterable, Identifiable {
        case camera = "スキャン"
        case rename = "命名"
        var id: String { rawValue }
    }
}

// AI系機能をまとめたハブ
struct AIHubView: View {
    @Binding var showSettings: Bool

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    struct HubFeature: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let icon: String
        let color: FeatureColor
        let destination: AnyView
    }

    private var features: [HubFeature] { [
        HubFeature(title: "年表",     subtitle: "時系列を自動生成",     icon: "calendar.badge.clock",         color: .timeline,  destination: AnyView(TimelineView())),
        HubFeature(title: "人物整理", subtitle: "登場人物を管理",        icon: "person.2.fill",                color: .person,    destination: AnyView(PersonListView())),
        HubFeature(title: "本棚",     subtitle: "写真から書籍を解析",    icon: "books.vertical.fill",          color: .bookshelf, destination: AnyView(BookshelfView())),
        HubFeature(title: "リネーム", subtitle: "AIがファイル名を提案",  icon: "wand.and.sparkles",            color: .rename,    destination: AnyView(RenameView())),
        HubFeature(title: "図書館",   subtitle: "学内ブラウザ",          icon: "building.columns.fill",        color: .library,   destination: AnyView(LibraryBrowserView())),
        HubFeature(title: "カレンダー", subtitle: "締切を一覧表示",      icon: "calendar",                    color: .calendar,  destination: AnyView(ResearchCalendarView())),
        HubFeature(title: "サポート", subtitle: "資格・就活・添削",      icon: "bubble.left.and.sparkles.fill", color: .support,  destination: AnyView(SupportView())),
    ] }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(features) { feature in
                    NavigationLink(destination: feature.destination) {
                        HubCard(feature: feature)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .background(Color.skGrouped)
        .navigationTitle("AI Hub")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                        .foregroundStyle(.primary)
                }
            }
        }
    }
}

struct HubCard: View {
    let feature: AIHubView.HubFeature

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(feature.color.bg)
                    .frame(width: 44, height: 44)
                Image(systemName: feature.icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(feature.color.icon)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(feature.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(feature.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}
