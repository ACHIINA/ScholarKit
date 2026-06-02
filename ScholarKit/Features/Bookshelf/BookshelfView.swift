import SwiftUI
import SwiftData
import PhotosUI

struct BookshelfView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Book.addedAt, order: .reverse) private var books: [Book]
    @State private var searchText = ""
    @State private var showAdd = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isAnalyzing = false
    @State private var errorMessage: String?

    private let columns = [GridItem(.adaptive(minimum: 110))]

    var filtered: [Book] {
        guard !searchText.isEmpty else { return books }
        return books.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.author.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ScrollView {
            if isAnalyzing {
                ProgressView("本棚を解析中…")
                    .padding()
            }
            if let error = errorMessage {
                Text(error).font(.caption).foregroundStyle(.red).padding()
            }
            if filtered.isEmpty {
                ContentUnavailableView(
                    "本棚が空です",
                    systemImage: "books.vertical",
                    description: Text("本棚の写真をインポートしてAIに解析させるか、手動で追加してください")
                )
                .padding(.top, 60)
            } else {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(filtered) { book in
                        NavigationLink(destination: BookDetailView(book: book)) {
                            BookCard(book: book)
                        }
                    }
                }
                .padding()
            }
        }
        .searchable(text: $searchText, prompt: "タイトル・著者で検索")
        .navigationTitle("本棚 (\(books.count)冊)")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label("本棚の写真から解析", systemImage: "photo")
                    }
                    Button { showAdd = true } label: {
                        Label("手動で追加", systemImage: "plus")
                    }
                } label: { Image(systemName: "plus") }
            }
        }
        .onChange(of: selectedPhoto) { _, item in
            guard let item else { return }
            Task { await analyzeShelfPhoto(item) }
        }
        .sheet(isPresented: $showAdd) { BookAddView() }
    }

    private func analyzeShelfPhoto(_ item: PhotosPickerItem) async {
        isAnalyzing = true
        errorMessage = nil
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { return }
            let base64 = data.base64EncodedString()
            let json = try await ClaudeService.analyzeBookshelftImage(base64Image: base64)

            // JSON パース
            guard let jsonData = json.data(using: .utf8),
                  let array = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: String]]
            else {
                errorMessage = "解析結果のパースに失敗しました"
                isAnalyzing = false
                return
            }

            for entry in array {
                let book = Book(title: entry["title"] ?? "不明", author: entry["author"] ?? "")
                context.insert(book)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isAnalyzing = false
        selectedPhoto = nil
    }
}

struct BookCard: View {
    let book: Book

    var body: some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(.systemGray5))
                .frame(width: 90, height: 120)
                .overlay {
                    VStack(spacing: 4) {
                        Image(systemName: "book.closed.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.blue.opacity(0.6))
                        Text(book.title.prefix(20))
                            .font(.caption2)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 4)
                    }
                }
            Text(book.author.prefix(15))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

struct BookDetailView: View {
    @Bindable var book: Book

    var body: some View {
        Form {
            Section("書誌情報") {
                TextField("タイトル", text: $book.title)
                TextField("著者", text: $book.author)
                TextField("出版社", text: $book.publisher)
                TextField("発行年", text: $book.year).keyboardType(.numberPad)
                TextField("ISBN", text: $book.isbn).keyboardType(.numberPad)
            }
            Section("保管場所") {
                TextField("場所", text: $book.location)
            }
            Section("メモ") {
                TextEditor(text: $book.notes).frame(minHeight: 80)
            }
        }
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BookAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var author = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("タイトル", text: $title)
                TextField("著者", text: $author)
            }
            .navigationTitle("本を追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") {
                        let b = Book(title: title, author: author)
                        context.insert(b)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}
