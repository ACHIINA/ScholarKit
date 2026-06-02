import SwiftUI
import SwiftData

struct SupportView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ChatMessage.createdAt) private var allMessages: [ChatMessage]

    @State private var selectedMode: SupportMode = .certification
    @State private var question = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    enum SupportMode: String, CaseIterable {
        case certification = "資格勉強"
        case jobHunting    = "就活"
        case writing       = "文章添削"
        case general       = "なんでも質問"
    }

    // 現在のモードのメッセージだけを表示
    private var messages: [ChatMessage] {
        allMessages.filter { $0.mode == selectedMode.rawValue }
    }

    var systemPrompt: String {
        switch selectedMode {
        case .certification:
            return "あなたは日本の資格試験（社会調査士・統計検定・TOEFL・英検など）のサポートをする学習アシスタントです。大学院生向けに丁寧かつ具体的に説明してください。"
        case .jobHunting:
            return "あなたは日本の大学院生の就職活動をサポートするキャリアアドバイザーです。研究職・公務員・シンクタンク・民間企業など幅広く対応します。ES添削、面接対策、自己PR作成を得意とします。"
        case .writing:
            return "あなたは日本語・英語の学術文章の添削を行うエキスパートです。大学院生の論文・レポートを対象に、文体・論理構造・表現を改善するフィードバックをください。"
        case .general:
            return "あなたは大学院生の研究・勉強・キャリアを総合的にサポートするアシスタントです。"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // モード選択
            Picker("モード", selection: $selectedMode) {
                ForEach(SupportMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding()

            // メッセージ履歴
            ScrollViewReader { proxy in
                ScrollView {
                    if messages.isEmpty && !isLoading {
                        VStack(spacing: 12) {
                            Image(systemName: modeIcon)
                                .font(.system(size: 50))
                                .foregroundStyle(.blue.opacity(0.4))
                            Text(modePlaceholder)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 60)
                    } else {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(messages) { message in
                                ChatBubble(message: message)
                                    .id(message.id)
                            }
                            if isLoading {
                                HStack {
                                    ProgressView()
                                    Text("考え中…")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal)
                                .id("loading")
                            }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                    }
                    if let error = errorMessage {
                        Text(error).font(.caption).foregroundStyle(.red).padding()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
                .onChange(of: isLoading) { _, loading in
                    if loading {
                        withAnimation { proxy.scrollTo("loading", anchor: .bottom) }
                    }
                }
            }

            Divider()

            // 入力エリア
            HStack(alignment: .bottom, spacing: 8) {
                TextEditor(text: $question)
                    .frame(minHeight: 44, maxHeight: 120)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .font(.body)

                Button {
                    Task { await sendQuestion() }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(question.isEmpty ? .gray : .blue)
                }
                .disabled(question.isEmpty || isLoading)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .navigationTitle("サポート")
    }

    private var modeIcon: String {
        switch selectedMode {
        case .certification: return "book.fill"
        case .jobHunting:    return "briefcase.fill"
        case .writing:       return "pencil.and.scribble"
        case .general:       return "sparkles"
        }
    }

    private var modePlaceholder: String {
        switch selectedMode {
        case .certification: return "資格名・出題範囲・疑問点を入力してください"
        case .jobHunting:    return "ES文章・志望動機・面接質問などを入力してください"
        case .writing:       return "添削してほしい文章を貼り付けてください"
        case .general:       return "何でも聞いてください"
        }
    }

    private func sendQuestion() async {
        let userText = question
        question = ""
        isLoading = true
        errorMessage = nil

        // ユーザーメッセージを保存
        let userMsg = ChatMessage(role: .user, content: userText, mode: selectedMode.rawValue)
        context.insert(userMsg)

        do {
            let answer = try await ClaudeService.ask(
                system: systemPrompt,
                prompt: userText,
                maxTokens: 2048
            )
            // アシスタントメッセージを保存
            let assistantMsg = ChatMessage(role: .assistant, content: answer, mode: selectedMode.rawValue)
            context.insert(assistantMsg)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

// MARK: - Chat Bubble

struct ChatBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if message.role == .assistant {
                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.blue)
                    .padding(.top, 4)
            }
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .font(.body)
                    .padding(10)
                    .background(
                        message.role == .user
                            ? Color.blue.opacity(0.15)
                            : Color(.systemGray5)
                    )
                    .cornerRadius(12)
                Text(message.createdAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if message.role == .user {
                Image(systemName: "person.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
    }
}
