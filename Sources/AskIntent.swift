import AppIntents
import UniformTypeIdentifiers

struct AskAIIntent: AppIntent {
    static var title: LocalizedStringResource = "Спросить ИИ про скриншот"
    static var description = IntentDescription("Отправляет скриншот выбранному ИИ и возвращает ответ текстом.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Скриншот", supportedTypeIdentifiers: ["public.image"])
    var screenshot: IntentFile

    static var parameterSummary: some ParameterSummary {
        Summary("Спросить ИИ про \(\.$screenshot)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        do {
            let answer = try await AIClient.ask(image: screenshot.data)
            return .result(value: answer)
        } catch {
            return .result(value: "⚠️ " + error.localizedDescription)
        }
    }
}

struct AishotShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AskAIIntent(),
            phrases: ["Ask \(.applicationName) about the screen"],
            shortTitle: "Спросить ИИ",
            systemImageName: "sparkles"
        )
    }
}
