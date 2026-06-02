import SwiftUI
import SwiftData

struct MemoEditorView: View {
    @Bindable var memo: Memo
    @FocusState private var isTitleFocused: Bool
    @FocusState private var isBodyFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField("タイトル", text: $memo.title)
                .font(.title2.bold())
                .padding(.horizontal)
                .padding(.top, 12)
                .focused($isTitleFocused)
                .onChange(of: memo.title) { _, _ in touch() }

            Divider().padding(.horizontal)

            TextEditor(text: $memo.content)
                .font(.body)
                .padding(.horizontal, 12)
                .focused($isBodyFocused)
                .onChange(of: memo.content) { _, _ in touch() }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                TagEditor(tags: $memo.tags)
                    .frame(maxWidth: .infinity)
                Spacer()
                Button("完了") {
                    isTitleFocused = false
                    isBodyFocused = false
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        memo.isPinned.toggle()
                    } label: {
                        Label(memo.isPinned ? "ピン解除" : "ピン留め",
                              systemImage: memo.isPinned ? "pin.slash" : "pin")
                    }
                    ShareLink(
                        item: "# \(memo.title)\n\n\(memo.content)",
                        subject: Text(memo.title),
                        message: Text(memo.title)
                    ) {
                        Label("メモを共有", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
    }

    private func touch() {
        memo.updatedAt = Date()
    }
}
