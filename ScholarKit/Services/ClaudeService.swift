import Foundation

// MARK: - Claude Service (Phase 1: Direct API + Keychain)
// Phase 2 移行時は endpoint と buildRequest() をプロキシ向けに差し替えるだけ

struct ClaudeService {
    private static let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private static let model    = "claude-sonnet-4-6"

    // Keychain からAPIキーを取得（初回起動時に UserDefaults から自動移行）
    static var apiKey: String {
        if let key = KeychainService.read(KeychainService.Key.claudeAPIKey), !key.isEmpty {
            return key
        }
        // UserDefaults に古いキーが残っていれば Keychain に移行して削除
        if let legacy = UserDefaults.standard.string(forKey: "claude_api_key"), !legacy.isEmpty {
            KeychainService.save(legacy, for: KeychainService.Key.claudeAPIKey)
            UserDefaults.standard.removeObject(forKey: "claude_api_key")
            return legacy
        }
        return ""
    }

    static var isConfigured: Bool { !apiKey.isEmpty }

    // MARK: - Public API

    static func ask(
        system: String = "",
        prompt: String,
        maxTokens: Int = 1024
    ) async throws -> String {
        let messages: [[String: Any]] = [["role": "user", "content": prompt]]
        var body: [String: Any] = [
            "model": model,
            "max_tokens": maxTokens,
            "messages": messages
        ]
        if !system.isEmpty { body["system"] = system }
        return try await send(body: body)
    }

    static func suggestFilename(for text: String) async throws -> String {
        let prompt = """
        次の文章・タイトル・内容から、研究資料のファイル名（半角英数字、アンダースコア区切り、最大60文字）を1つだけ提案してください。
        フォーマット例: 2024_author_title_keyword
        返答はファイル名のみにしてください。

        内容:
        \(text.prefix(500))
        """
        return try await ask(prompt: prompt, maxTokens: 128)
    }

    static func extractTimelineEvents(from text: String) async throws -> String {
        let system = "あなたは歴史研究・社会科学研究のアシスタントです。"
        let prompt = """
        次のテキストから時系列イベントを抽出し、JSON配列として返してください。
        各要素は {"year": 整数, "title": "文字列", "detail": "文字列", "persons": ["名前"]} の形式にしてください。
        JSONのみ返してください。

        テキスト:
        \(text.prefix(2000))
        """
        return try await ask(system: system, prompt: prompt, maxTokens: 2048)
    }

    static func analyzeBookshelftImage(base64Image: String) async throws -> String {
        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "image",
                     "source": ["type": "base64",
                                "media_type": "image/jpeg",
                                "data": base64Image]],
                    ["type": "text",
                     "text": "この本棚の写真に写っている書籍のタイトルと著者をできる限り読み取り、JSON配列で返してください。形式: [{\"title\": \"タイトル\", \"author\": \"著者\"}]。JSONのみ返してください。"]
                ]
            ]]
        ]
        return try await send(body: body)
    }

    // MARK: - Private

    private static func send(body: [String: Any]) async throws -> String {
        guard isConfigured else { throw AIError.noAPIKey(provider: "Claude") }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json",  forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey,              forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01",        forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            throw AIError.httpError(code, provider: "Claude")
        }
        guard
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let content = (json["content"] as? [[String: Any]])?.first,
            let text = content["text"] as? String
        else { throw AIError.parseError }

        return text
    }
}
