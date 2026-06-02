import SwiftUI
import UniformTypeIdentifiers

struct RenameCandidate: Identifiable {
    let id = UUID()
    var originalName: String
    var suggestedName: String
    var isLoading: Bool = false
    var isAccepted: Bool = false
}

struct RenameView: View {
    @State private var candidates: [RenameCandidate] = []
    @State private var isImporting = false
    @State private var isProcessingAll = false

    var body: some View {
        VStack(spacing: 0) {
            if candidates.isEmpty {
                ContentUnavailableView {
                    Label("ファイルを追加", systemImage: "doc.badge.plus")
                } description: {
                    Text("ファイルをインポートするとAIがリネームを提案します")
                } actions: {
                    Button("ファイルを選択") { isImporting = true }
                }
            } else {
                List {
                    ForEach($candidates) { $candidate in
                        RenameRow(candidate: $candidate)
                    }
                    .onDelete { offsets in
                        candidates.remove(atOffsets: offsets)
                    }
                }

                HStack {
                    Button("ファイル追加") { isImporting = true }
                        .buttonStyle(.bordered)
                    Spacer()
                    Button("すべて提案") {
                        Task { await suggestAll() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isProcessingAll)
                }
                .padding()
            }
        }
        .navigationTitle("ファイルリネーム")
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.item],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                for url in urls {
                    candidates.append(RenameCandidate(originalName: url.lastPathComponent, suggestedName: ""))
                }
            }
        }
    }

    private func suggestAll() async {
        isProcessingAll = true
        for i in candidates.indices {
            guard candidates[i].suggestedName.isEmpty else { continue }
            candidates[i].isLoading = true
            do {
                candidates[i].suggestedName = try await ClaudeService.suggestFilename(
                    for: candidates[i].originalName
                )
            } catch {
                candidates[i].suggestedName = "エラー: \(error.localizedDescription)"
            }
            candidates[i].isLoading = false
        }
        isProcessingAll = false
    }
}

struct RenameRow: View {
    @Binding var candidate: RenameCandidate

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "doc").foregroundStyle(.secondary)
                Text(candidate.originalName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if candidate.isLoading {
                ProgressView().scaleEffect(0.8)
            } else if candidate.suggestedName.isEmpty {
                Button("AIに提案させる") {
                    Task { await suggestOne() }
                }
                .font(.caption)
                .buttonStyle(.bordered)
            } else {
                HStack {
                    Image(systemName: "arrow.right").foregroundStyle(.green).font(.caption)
                    TextField("提案名", text: $candidate.suggestedName)
                        .font(.body.bold())
                    Button {
                        candidate.isAccepted.toggle()
                    } label: {
                        Image(systemName: candidate.isAccepted ? "checkmark.circle.fill" : "checkmark.circle")
                            .foregroundStyle(candidate.isAccepted ? .green : .secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func suggestOne() async {
        candidate.isLoading = true
        do {
            candidate.suggestedName = try await ClaudeService.suggestFilename(for: candidate.originalName)
        } catch {
            candidate.suggestedName = "エラー"
        }
        candidate.isLoading = false
    }
}
