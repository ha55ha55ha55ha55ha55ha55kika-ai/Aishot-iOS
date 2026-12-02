import Foundation
import UIKit

enum AIError: LocalizedError {
    case noKey
    case http(Int, String)
    case parse

    var errorDescription: String? {
        switch self {
        case .noKey: return "Не задан API ключ. Открой приложение Aishot и вставь ключ."
        case .http(let code, let body): return "Ошибка API \(code): \(body.prefix(300))"
        case .parse: return "Не удалось разобрать ответ ИИ."
        }
    }
}

enum AIClient {
    /// Уменьшаем скриншот, чтобы запрос был быстрым и дешёвым
    static func prepare(_ data: Data) -> Data {
        guard let img = UIImage(data: data) else { return data }
        let px = CGSize(width: img.size.width * img.scale, height: img.size.height * img.scale)
        let k = min(1, 1600 / max(px.width, px.height))
        let target = CGSize(width: px.width * k, height: px.height * k)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let out = UIGraphicsImageRenderer(size: target, format: fmt).image { _ in
            img.draw(in: CGRect(origin: .zero, size: target))
        }
        return out.jpegData(compressionQuality: 0.7) ?? data
    }

    static func ask(image: Data?) async throws -> String {
        let p = Store.provider
        let key = Store.key(p).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw AIError.noKey }
        let model = Store.model(p)
        let prompt = Store.prompt
        let b64 = image.map { prepare($0).base64EncodedString() }

        var req: URLRequest
        var body: [String: Any]

        switch p {
        case .gemini:
            req = URLRequest(url: URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!)
            req.setValue(key, forHTTPHeaderField: "x-goog-api-key")
            var parts: [[String: Any]] = [["text": prompt]]
            if let b64 { parts.append(["inline_data": ["mime_type": "image/jpeg", "data": b64]]) }
            body = ["contents": [["parts": parts]]]

        case .claude:
            req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
            req.setValue(key, forHTTPHeaderField: "x-api-key")
            req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
            var content: [[String: Any]] = []
            if let b64 {
                content.append(["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": b64]])
            }
            content.append(["type": "text", "text": prompt])
            body = ["model": model, "max_tokens": 1024, "messages": [["role": "user", "content": content]]]

        default:
            req = URLRequest(url: URL(string: p.openAIBase! + "/chat/completions")!)
            req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            var content: [[String: Any]] = [["type": "text", "text": prompt]]
            if let b64 {
                content.append(["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(b64)"]])
            }
            body = ["model": model, "messages": [["role": "user", "content": content]]]
        }

        req.httpMethod = "POST"
        req.timeoutInterval = 90
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            throw AIError.http(code, String(data: data, encoding: .utf8) ?? "")
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw AIError.parse }

        var text: String?
        switch p {
        case .gemini:
            let parts = ((json["candidates"] as? [[String: Any]])?.first?["content"] as? [String: Any])?["parts"] as? [[String: Any]]
            text = parts?.compactMap { $0["text"] as? String }.joined()
        case .claude:
            text = (json["content"] as? [[String: Any]])?.compactMap { $0["text"] as? String }.joined()
        default:
            let msg = (json["choices"] as? [[String: Any]])?.first?["message"] as? [String: Any]
            text = msg?["content"] as? String
        }
        guard let t = text, !t.isEmpty else { throw AIError.parse }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
