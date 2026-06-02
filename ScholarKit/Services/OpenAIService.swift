import Foundation

// MARK: - OpenAI Service (Phase 1: Direct API + Keychain)

struct OpenAIService {
    private static let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!

    enum Model: String, CaseIterable {
        case gpt4o  = "gpt-4o"
        case o3     = "o3"
        case o4mini = "o4-mini"

        var displayName: String {
            switch self {
            case .gpt4o:  return "GPT-4o（バランス）"
            case .o3:     return "o3（高精度推論）"
            case .o4mini: return "o4-mini（高速・低コスト）"
            }
        }
    }

    static var apiKey: String {
        if let key = KeychainService.read(KeychainService.Key.openAIAPIKey), !key.isEmpty {
            return key
        }
        // UserDefaults からの移行
        if let legacy = UserDefaults.standard.string(forKey: "openai_api_key"), !legacy.isEmpty {
            KeychainService.save(legacy, for: KeychainService.Key.openAIAPIKey)
            UserDefaults.standard.removeObject(forKey: "openai_api_key")
            return legacy
        }
        return ""
    }

    static var isConfigured: Bool { !apiKey.isEmpty }

    // 選択中モデルを UserDefaults に保存（機密ではないため Keychain 不要）
    static var selectedModel: Model {
        get {
            let raw = UserDefaults.standard.string(forKey: "openai_model") ?? ""
            return Model(rawValue: raw) ?? .gpt4o
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "openai_model")
        }
    }

    // MARK: - Public API

    static func ask(
        system: String = "",
        prompt: String,
        model: Model? = nil,
        maxTokens: Int = 1024
    ) async throws -> String {
        let useModel = model ?? selectedModel
        var messages: [[String: Any]] = []
        if !system.isEmpty {
            messages.append(["role": "system", "content": system])
        }
        messages.append(["role": "user", "content": prompt])

        let body: [String: Any] = [
            "model": useModel.rawValue,
            "messages": messages,
            "max_completion_tokens": maxTokens
        ]
        return try await send(body: body)
    }

    // MARK: - Private

    private static func send(body: [String: Any]) async throws -> String {
        guard isConfigured else { throw AIError.noAPIKey(provider: "OpenAI") }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json",       forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)",        forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            throw AIError.httpError(code, provider: "OpenAI")
        }
        guard
            let json    = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let choices = json["choices"] as? [[String: Any]],
            let msg     = choices.first?["message"] as? [String: Any],
            let text    = msg["content"] as? String
        else { throw AIError.parseError }

        return text
    }
}
