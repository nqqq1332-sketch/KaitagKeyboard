import SwiftUI

@main
struct KaitagKeyboardApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "keyboard").font(.system(size: 48))
            Text("Кайтагская клавиатура").font(.title2.bold())
            Text("Верхнекайтагская раскладка").font(.headline)
            Text("Чтобы включить клавиатуру: Настройки → Основные → Клавиатура → Клавиатуры → Добавить новую клавиатуру → KaitagKeyboard.")
                .multilineTextAlignment(.center).padding(.horizontal)
            Text("Словарь и подсказки добавим позже.")
                .font(.footnote).foregroundStyle(.secondary)
        }.padding()
    }
}
