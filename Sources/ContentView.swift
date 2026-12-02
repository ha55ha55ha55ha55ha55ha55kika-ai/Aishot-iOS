import SwiftUI

struct ContentView: View {
    @AppStorage("provider") private var providerRaw = Provider.gemini.rawValue
    @AppStorage("prompt") private var prompt = Store.defaultPrompt
    @State private var key = ""
    @State private var model = ""
    @State private var testResult = ""
    @State private var testing = false

    private var provider: Provider { Provider(rawValue: providerRaw) ?? .gemini }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Провайдер", selection: $providerRaw) {
                    ForEach(Provider.allCases) { Text($0.rawValue).tag($0.rawValue) }
                }
                Section("API ключ") {
                    SecureField("Вставь ключ", text: $key)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section("Модель") {
                    TextField(provider.defaultModel, text: $model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section("Промпт") {
                    TextEditor(text: $prompt).frame(minHeight: 140)
                    Button("Сбросить промпт") { prompt = Store.defaultPrompt }
                }
                Section("Проверка") {
                    Button(testing ? "Жду ответ…" : "Тест без скриншота") { runTest() }
                        .disabled(testing)
                    if !testResult.isEmpty { Text(testResult).font(.footnote) }
                }
            }
            .navigationTitle("Aishot")
            .onAppear(perform: load)
            .onChange(of: providerRaw) { _, _ in load() }
            .onChange(of: key) { _, v in Store.setKey(v, provider) }
            .onChange(of: model) { _, v in Store.setModel(v, provider) }
        }
    }

    private func load() {
        key = Store.key(provider)
        let m = Store.d.string(forKey: "model." + provider.rawValue) ?? ""
        model = m
    }

    private func runTest() {
        testing = true
        testResult = ""
        Task {
            do { testResult = try await AIClient.ask(image: nil) }
            catch { testResult = "⚠️ " + error.localizedDescription }
            testing = false
        }
    }
}
