import Foundation

enum AIError: LocalizedError {
    case noAPIKey(provider: String)
    case httpError(Int, provider: String)
    case parseError

    var errorDescription: String? {
        switch self {
        case .noAPIKey(let p):
            return "\(p) の API キーが未設定です。設定画面から入力してください。"
        case .httpError(let code, let p):
            return "\(p) API エラー (HTTP \(code))"
        case .parseError:
            return "レスポンスの解析に失敗しました"
        }
    }
}
