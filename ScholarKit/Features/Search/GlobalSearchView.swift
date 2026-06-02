import SwiftUI
import SwiftData

struct GlobalSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var archiveItems: [ArchiveItem]
    @Query private var memos: [Memo]
    @Query private var books: [Book]
    @Query private var events: [TimelineEvent]
    @Query private var tasks: [ResearchTask]

    @State private var searchText = ""

    // MARK: - Filtered results

    private var filteredArchive: [ArchiveItem] {
        guard !searchText.isEmpty else { return [] }
        let q = searchText.lowercased()
        return archiveItems.filter {
            $0.title.lowercased().contains(q) ||
            $0.author.lowercased().contains(q) ||
            $0.notes.lowercased().contains(q)
        }
    }

    private var filteredMemos: [Memo] {
        guard !searchText.isEmpty else { return [] }
        let q = searchText.lowercased()
        return memos.filter {
            $0.title.lowercased().contains(q) ||
            $0.content.lowercased().contains(q)
        }
    }

    private var filteredBooks: [Book] {
        guard !searchText.isEmpty else { return [] }
        let q = searchText.lowercased()
        return books.filter {
            $0.title.lowercased().contains(q) ||
            $0.author.lowercased().contains(q) ||
            $0.notes.lowercased().contains(q)
        }
    }

    private var filteredEvents: [TimelineEvent] {
        guard !searchText.isEmpty else { return [] }
        let q = searchText.lowercased()
        return events.filter {
            $0.title.lowercased().contains(q) ||
            $0.detail.lowercased().contains(q) ||
            $0.category.lowercased().contains(q)
        }
    }

    private var filteredTasks: [ResearchTask] {
        guard !searchText.isEmpty else { return [] }
        let q = searchText.lowercased()
        return tasks.filter {
            $0.title.lowercased().contains(q) ||
            $0.notes.lowercased().contains(q)
        }
    }

    private var hasResults: Bool {
        !filteredArchive.isEmpty || !filteredMemos.isEmpty ||
        !filteredBooks.isEmpty  || !filteredEvents.isEmpty ||
        !filteredTasks.isEmpty
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if searchText.isEmpty {
                    emptyPrompt
                } else if !hasResults {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    resultsList
                }
            }
            .navigationTitle("全文検索")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "保管庫・メモ・本・年表・タスクを検索")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }

    // MARK: - Subviews

    private var emptyPrompt: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("キーワードを入力してください")
                .foregroundStyle(.secondary)
        }
        .padding(.top, 60)
    }

    private var resultsList: some View {
        List {
            if !filteredArchive.isEmpty {
                Section("保管庫 (\(filteredArchive.count))") {
                    ForEach(filteredArchive) { item in
                        NavigationLink {
                            ArchiveDetailView(item: item)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).font(.body)
                                Text(item.author.isEmpty ? item.type.rawValue : "\(item.author) · \(item.type.rawValue)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            if !filteredMemos.isEmpty {
                Section("メモ (\(filteredMemos.count))") {
                    ForEach(filteredMemos) { memo in
                        NavigationLink {
                            MemoEditorView(memo: memo)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(memo.title).font(.body)
                                if !memo.content.isEmpty {
                                    Text(memo.content.prefix(60))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                }
            }

            if !filteredBooks.isEmpty {
                Section("本棚 (\(filteredBooks.count))") {
                    ForEach(filteredBooks) { book in
                        NavigationLink {
                            BookDetailView(book: book)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(book.title).font(.body)
                                Text(book.author.isEmpty ? book.location : "\(book.author) · \(book.location)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            if !filteredEvents.isEmpty {
                Section("年表 (\(filteredEvents.count))") {
                    ForEach(filteredEvents) { event in
                        NavigationLink {
                            TimelineEventDetailView(event: event)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(event.title).font(.body)
                                Text(event.category.isEmpty ? event.dateLabel : "\(event.dateLabel) · \(event.category)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            if !filteredTasks.isEmpty {
                Section("タスク (\(filteredTasks.count))") {
                    ForEach(filteredTasks) { task in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Image(systemName: task.status.icon)
                                    .foregroundStyle(task.status == .done ? .green : .secondary)
                                    .font(.caption)
                                Text(task.title).font(.body)
                            }
                            HStack {
                                PriorityBadge(priority: task.priority)
                                if let project = task.project {
                                    Text(project.title)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                if let deadline = task.deadline {
                                    Text(deadline.formatted(date: .abbreviated, time: .omitted))
                                        .font(.caption2)
                                        .foregroundStyle(deadline < Date() ? .red : .secondary)
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
    }
}
