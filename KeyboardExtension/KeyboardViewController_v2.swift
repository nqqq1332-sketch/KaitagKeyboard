import UIKit

final class KeyboardViewController: UIInputViewController {
    private let rootStack = UIStackView()
    private let hintBar = UIStackView()
    private let lettersStack = UIStackView()
    private let emojiScroll = UIScrollView()
    private let emojiGrid = UIStackView()

    private var isKaitag = true
    private var isShifted = true
    private var capsLocked = false
    private var longPressOptions: [ObjectIdentifier: [String]] = [:]
    private var deleteTimer: Timer?
    private var showingEmoji = false
    private var lastShiftTap: Date?

    private let rows = [
        ["Й","Ц","У","К","Е","Н","Г","Ш","Щ","З","Х"],
        ["Ф","Ы","В","А","П","Р","О","Л","Д","Ж","Э"],
        ["Я","Ч","С","М","И","Т","Ь","Б","Ю"]
    ]

    private let longPressVariants: [String: [String]] = [
        "Г": ["Гь", "Г|"],
        "Х": ["Хь", "Хъ", "Х|"],
        "Ц": ["Ц|"],
        "К": ["Кь", "Къ", "К|"],
        "П": ["П|"],
        "Ч": ["Ч|"],
        "Т": ["Т|"]
    ]

    private let emojis = Array("😀 😃 😄 😁 😆 😅 😂 🙂 🙃 😉 😊 😇 🥰 😍 🤩 😘 😗 😚 😙 😋 😛 😜 🤪 😝 🤗 🤭 🤫 🤔 🫡 🤐 🤨 😐 😑 😶 🙄 😏 😣 😥 😮 🤯 😴 🥱 😪 😵 🤒 🤕 🤧 🤢 🤮 🥵 🥶 🥴 😎 🤓 🧐 😕 😟 🙁 ☹️ 😮‍💨 😤 😢 😭 😱 😖 😞 😓 😩 😫 🥺 😬 😰 😨 😧 😦 😳 🥹 😠 😡 🤬 🤠 🥳 😷 🤥 🫠 👋 🤚 🖐️ ✋ 🖖 🫱 🫲 🫳 🫴 👌 🤌 🤏 ✌️ 🤞 🫰 🤟 🤘 🤙 👈 👉 👆 🖕 👇 ☝️ 👍 👎 ✊ 👊 🤛 🤜 👏 🙌 🫶 🤝 🙏 💪 🦾 🖕 👀 👁️ 🧠 🫀 ❤️ 🧡 💛 💚 💙 💜 🖤 🤍 🤎 💔 ❣️ 💕 💞 💓 💗 💖 💘 💝 💟 ⭐ 🌟 ✨ ⚡ 🔥 💥 💯 🎉 🎊 🎈 🎁 🏆 🥇 🚗 🚕 🚙 🚌 🚎 🏎️ 🚓 🚑 🚒 🚲 ✈️ 🚀 🛸 🌍 🌙 ☀️ 🌈 ☁️ ☔ ⚽ 🏀 🏈 ⚾ 🎾 🎮 🎧 📱 💻 📷 🍎 🍊 🍋 🍉 🍇 🍓 🍒 🍑 🥭 🍍 🥥 🥑 🍆 🍅 🌽 🥕 🍔 🍟 🍕 🌭 🥪 🌮 🍜 🍣 🍰 🎂 🍫 ☕ 🧃".split(separator: " ").map(String.init))

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.12, green: 0.12, blue: 0.13, alpha: 1)

        rootStack.axis = .vertical
        rootStack.spacing = 8
        rootStack.distribution = .fill
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(rootStack)
        NSLayoutConstraint.activate([
            rootStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 5),
            rootStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -5),
            rootStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 7),
            rootStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -7)
        ])

        hintBar.axis = .horizontal
        hintBar.spacing = 5
        hintBar.distribution = .fillEqually
        hintBar.alignment = .center
        hintBar.heightAnchor.constraint(equalToConstant: 40).isActive = true
        rootStack.addArrangedSubview(hintBar)

        lettersStack.axis = .vertical
        lettersStack.spacing = 8
        lettersStack.distribution = .fillEqually
        rootStack.addArrangedSubview(lettersStack)

        emojiScroll.isHidden = true
        emojiScroll.showsVerticalScrollIndicator = true
        emojiGrid.axis = .vertical
        emojiGrid.spacing = 5
        emojiGrid.translatesAutoresizingMaskIntoConstraints = false
        emojiScroll.addSubview(emojiGrid)
        NSLayoutConstraint.activate([
            emojiGrid.leadingAnchor.constraint(equalTo: emojiScroll.contentLayoutGuide.leadingAnchor),
            emojiGrid.trailingAnchor.constraint(equalTo: emojiScroll.contentLayoutGuide.trailingAnchor),
            emojiGrid.topAnchor.constraint(equalTo: emojiScroll.contentLayoutGuide.topAnchor),
            emojiGrid.bottomAnchor.constraint(equalTo: emojiScroll.contentLayoutGuide.bottomAnchor),
            emojiGrid.widthAnchor.constraint(equalTo: emojiScroll.frameLayoutGuide.widthAnchor)
        ])
        rootStack.addArrangedSubview(emojiScroll)
        buildEmojiGrid()
        buildLetterRows()
        showHint([])
        rootStack.addArrangedSubview(makeBottomRow())
    }

    private func buildLetterRows() {
        lettersStack.arrangedSubviews.forEach {
            lettersStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        longPressOptions.removeAll()

        for (index, letters) in rows.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 5
            row.distribution = .fillEqually

            if index == 2 {
                row.addArrangedSubview(makeKey(capsLocked ? "⇪" : "⇧", special: true) { [weak self] in
                    guard let self else { return }
                    let now = Date()
                    if self.capsLocked {
                        self.capsLocked = false
                        self.isShifted = false
                    } else if let previous = self.lastShiftTap, now.timeIntervalSince(previous) < 0.35 {
                        self.capsLocked = true
                        self.isShifted = true
                    } else {
                        self.isShifted.toggle()
                        self.lastShiftTap = now
                    }
                    self.buildLetterRows()
                })
            }

            for letter in letters {
                let key = makeKey(display(letter)) { [weak self] in
                    guard let self else { return }
                    self.textDocumentProxy.insertText(self.display(letter))
                    if !self.capsLocked {
                        self.isShifted = false
                        self.buildLetterRows()
                    }
                }
                if isKaitag, let variants = longPressVariants[letter] {
                    let hold = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
                    hold.minimumPressDuration = 0.42
                    hold.cancelsTouchesInView = true
                    key.addGestureRecognizer(hold)
                    longPressOptions[ObjectIdentifier(key)] = variants
                }
                row.addArrangedSubview(key)
            }

            if index == 2 {
                let delete = makeKey("⌫", special: true) { [weak self] in
                    self?.textDocumentProxy.deleteBackward()
                }
                let holdDelete = UILongPressGestureRecognizer(target: self, action: #selector(handleDeleteHold(_:)))
                holdDelete.minimumPressDuration = 0.38
                delete.addGestureRecognizer(holdDelete)
                row.addArrangedSubview(delete)
            }
            lettersStack.addArrangedSubview(row)
        }
    }

    private func makeBottomRow() -> UIView {
        let bottom = UIStackView()
        bottom.axis = .horizontal
        bottom.spacing = 5
        bottom.distribution = .fill
        let globe = makeKey("🌐", special: true) { [weak self] in
            guard let self else { return }
            self.isKaitag.toggle()
            self.showHint([])
            self.buildLetterRows()
        }
        let emoji = makeKey("☻", special: true) { [weak self] in
            self?.toggleEmojiPanel()
        }
        let bar = makeKey("|") { [weak self] in
            self?.textDocumentProxy.insertText("|")
        }
        let space = makeKey(" ", special: true) { [weak self] in
            self?.textDocumentProxy.insertText(" ")
        }
        let enter = makeKey("↵", special: true) { [weak self] in
            self?.textDocumentProxy.insertText("\n")
        }
        [globe, emoji, bar, space, enter].forEach { bottom.addArrangedSubview($0) }
        globe.widthAnchor.constraint(equalToConstant: 55).isActive = true
        emoji.widthAnchor.constraint(equalToConstant: 55).isActive = true
        bar.widthAnchor.constraint(equalToConstant: 48).isActive = true
        enter.widthAnchor.constraint(equalToConstant: 66).isActive = true
        return bottom
    }

    private func buildEmojiGrid() {
        let columns = 8
        for start in stride(from: 0, to: emojis.count, by: columns) {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 2
            row.distribution = .fillEqually
            for emoji in emojis[start..<min(start + columns, emojis.count)] {
                row.addArrangedSubview(makeKey(emoji) { [weak self] in
                    self?.textDocumentProxy.insertText(emoji)
                })
            }
            emojiGrid.addArrangedSubview(row)
            row.heightAnchor.constraint(equalToConstant: 43).isActive = true
        }
    }

    private func toggleEmojiPanel() {
        showingEmoji.toggle()
        lettersStack.isHidden = showingEmoji
        emojiScroll.isHidden = !showingEmoji
        showHint(showingEmoji ? ["Эмодзи"] : [])
    }

    private func display(_ letter: String) -> String {
        isShifted ? letter : letter.lowercased()
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let button = gesture.view as? UIButton,
              let variants = longPressOptions[ObjectIdentifier(button)] else { return }
        showHint(variants)
    }

    @objc private func handleDeleteHold(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began:
            textDocumentProxy.deleteBackward()
            deleteTimer?.invalidate()
            deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.09, repeats: true) { [weak self] _ in
                self?.textDocumentProxy.deleteBackward()
            }
        case .ended, .cancelled, .failed:
            deleteTimer?.invalidate()
            deleteTimer = nil
        default:
            break
        }
    }

    private func showHint(_ options: [String]) {
        hintBar.arrangedSubviews.forEach {
            hintBar.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        let values = options.isEmpty ? (isKaitag ? ["Кайтагский", "Зажмите букву", "Русский"] : ["Русский", "Кайтагский", "Зажмите букву"]) : options
        for value in values.prefix(4) {
            let item = makeKey(value, special: true) { [weak self] in
                guard let self else { return }
                if self.longPressVariants.values.contains(where: { $0.contains(value) }) {
                    self.textDocumentProxy.insertText(value)
                    self.showHint([])
                }
            }
            item.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
            hintBar.addArrangedSubview(item)
        }
    }

    private func makeKey(_ title: String, special: Bool = false, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: title.count > 2 ? 16 : 23, weight: .regular)
        button.backgroundColor = special
            ? UIColor(red: 0.20, green: 0.20, blue: 0.21, alpha: 1)
            : UIColor(red: 0.28, green: 0.28, blue: 0.29, alpha: 1)
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        button.clipsToBounds = true
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }
}
