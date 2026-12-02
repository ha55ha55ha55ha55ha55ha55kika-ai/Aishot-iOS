import Foundation

enum Provider: String, CaseIterable, Identifiable {
    case gemini = "Gemini"
    case claude = "Claude"
    case openai = "OpenAI"
    case grok = "Grok"
    case mistral = "Mistral"
    case openrouter = "OpenRouter"

    var id: String { rawValue }

    var defaultModel: String {
        switch self {
        case .gemini: return "gemini-2.5-flash"
        case .claude: return "claude-sonnet-5-5"
        case .openai: return "gpt-4o"
        case .grok: return "grok-2-vision-1212"
        case .mistral: return "pixtral-large-latest"
        case .openrouter: return "google/gemini-2.5-flash"
        }
    }

    /// База для OpenAI-совместимых API
    var openAIBase: String? {
        switch self {
        case .openai: return "https://api.openai.com/v1"
        case .grok: return "https://api.x.ai/v1"
        case .mistral: return "https://api.mistral.ai/v1"
        case .openrouter: return "https://openrouter.ai/api/v1"
        default: return nil
        }
    }
}

enum Store {
    static let d = UserDefaults.standard

    static let defaultPrompt = "Ты ИИ-помощник. Ты видишь скриншот экрана пользователя. Если на нём есть вопрос или задача — дай точный ответ. Если нет — кратко опиши, что происходит. Отвечай чётко и по делу, 2-4 предложения максимум."

    static var provider: Provider {
        Provider(rawValue: d.string(forKey: "provider") ?? "") ?? .gemini
    }
    static func key(_ p: Provider) -> String { d.string(forKey: "key." + p.rawValue) ?? "" }
    static func setKey(_ v: String, _ p: Provider) { d.set(v, forKey: "key." + p.rawValue) }
    static func model(_ p: Provider) -> String {
        let m = d.string(forKey: "model." + p.rawValue) ?? ""
        return m.isEmpty ? p.defaultModel : m
    }
    static func setModel(_ v: String, _ p: Provider) { d.set(v, forKey: "model." + p.rawValue) }
    static var prompt: String {
        let p = d.string(forKey: "prompt") ?? ""
        return p.isEmpty ? defaultPrompt : p
    }
}
