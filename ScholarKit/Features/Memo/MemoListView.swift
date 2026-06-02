import SwiftUI
import SwiftData

struct MemoListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Memo.updatedAt, order: .reverse) private var memos: [Memo]
    private let project: ResearchProject?
    @State private var searchText = ""
    @State private var showVoice = false

    init(project: ResearchProject? = nil) {
        self.project = project
    }

    private var scopedMemos: [Memo] {
        guard let project else { return memos }
        return memos.filter { $0.project?.id == project.id }
    }

    var filtered: [Memo] {
        guard !searchText.isEmpty else { return scopedMemos }
        return scopedMemos.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.content.localizedCaseInsensitiveContains(searchText)
        }
    }

    // ピン留めを上にまとめる
    private var pinned: [Memo]   { filtered.filter { $0.isPinned } }
    private var unpinned: [Memo] { filtered.filter { !$0.isPinned } }

    var body: some View {
        Group {
            if scopedMemos.isEmpty {
                ContentUnavailableView {
                    Label("メモがありません", systemImage: "note.text")
                } description: {
                    Text(project == nil ? "右上のボタンでメモを追加するか\nマイクで音声メモを録音できます" : "このプロジェクトのメモを追加できます")
                } actions: {
                    Button { addMemo() } label: {
                        Label("メモを作成", systemImage: "square.and.pencil")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.skIndigo)
                }
            } else {
                List {
                    if !pinned.isEmpty {
                        Section {
                            ForEach(pinned) { memo in
                                memoRow(memo)
                            }
                        } header: {
                            Label("ピン留め", systemImage: "pin.fill")
                                .font(.caption.bold())
                                .foregroundStyle(.orange)
                        }
                    }
                    if !unpinned.isEmpty {
                        Section {
                            ForEach(unpinned) { memo in
                                memoRow(memo)
                            }
                            .onDelete(perform: deleteMemos)
                        }
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "メモを検索")
        .navigationTitle(project == nil ? "ノート" : "ノート: \(project?.title ?? "")")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 16) {
                    Button { showVoice = true } label: {
                        Image(systemName: "mic.fill").foregroundStyle(Color.skIndigo)
                    }
                    Button { addMemo() } label: {
                        Image(systemName: "square.and.pencil").foregroundStyle(Color.skIndigo)
                    }
                }
            }
        }
        .sheet(isPresented: $showVoice) { VoiceMemoView() }
    }

    @ViewBuilder
    private func memoRow(_ memo: Memo) -> some View {
        NavigationLink(destination: MemoEditorView(memo: memo)) {
            VStack(alignment: .leading, spacing: 5) {
                Text(memo.title)
                    .font(.system(size: 15, weight: .medium))
                    .lineLimit(1)
                if !memo.content.isEmpty {
                    Text(memo.content.prefix(100))
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                HStack(spacing: 6) {
                    Text(memo.updatedAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    if !memo.tags.isEmpty {
                        ForEach(memo.tags.prefix(2), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption2)
                                .foregroundStyle(Color.skIndigo)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .swipeActions(edge: .leading) {
            Button {
                memo.isPinned.toggle()
            } label: {
                Label(memo.isPinned ? "ピン解除" : "ピン留め",
                      systemImage: memo.isPinned ? "pin.slash" : "pin")
            }
            .tint(.orange)
        }
    }

    private func addMemo() {
        let memo = Memo()
        memo.project = project
        context.insert(memo)
    }

    private func deleteMemos(at offsets: IndexSet) {
        for i in offsets { context.delete(filtered[i]) }
    }
}
