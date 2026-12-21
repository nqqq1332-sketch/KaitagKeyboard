import UIKit

final class KeyboardViewController: UIInputViewController {
    private var isKaitag = true
    private var isShifted = true
    private let rootStack = UIStackView()
    private var longPressOptions: [ObjectIdentifier: [String]] = [:]
    private var variantPopup: UIView?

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

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.12, green: 0.12, blue: 0.13, alpha: 1)
        rootStack.axis = .vertical
        rootStack.spacing = 9
        rootStack.distribution = .fillEqually
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(rootStack)
        NSLayoutConstraint.activate([
            rootStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 5),
            rootStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -5),
            rootStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            rootStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8)
        ])
        rebuildKeys()
    }

    private func rebuildKeys() {
        longPressOptions.removeAll()
        rootStack.arrangedSubviews.forEach {
            rootStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        for (index, letters) in rows.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 5
            row.distribution = .fillEqually

            if index == 2 {
                row.addArrangedSubview(makeKey("⇧", special: true) { [weak self] in
                    self?.isShifted.toggle()
                    self?.rebuildKeys()
                })
            }

            for letter in letters {
                let key = makeKey(display(letter)) { [weak self] in
                    guard let self else { return }
                    self.textDocumentProxy.insertText(self.display(letter))
                }
                if isKaitag, let variants = longPressVariants[letter] {
                    let hold = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
                    hold.minimumPressDuration = 0.42
                    hold.cancelsTouchesInView = true
                    key.addGestureRecognizer(hold)
                    key.accessibilityHint = "Зажмите, чтобы увидеть дополнительные буквы"
                    longPressOptions[ObjectIdentifier(key)] = variants
                }
                row.addArrangedSubview(key)
            }

            if index == 2 {
                row.addArrangedSubview(makeKey("⌫", special: true) { [weak self] in
                    self?.textDocumentProxy.deleteBackward()
                })
            }
            rootStack.addArrangedSubview(row)
        }

        let bottom = UIStackView()
        bottom.axis = .horizontal
        bottom.spacing = 5
        bottom.distribution = .fill
        let language = makeKey("🌐", special: true) { [weak self] in
            guard let self else { return }
            self.dismissVariantPopup()
            self.isKaitag.toggle()
            self.rebuildKeys()
        }
        let emoji = makeKey("☻", special: true) { [weak self] in
            self?.textDocumentProxy.insertText("😊")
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
        [language, emoji, bar, space, enter].forEach { bottom.addArrangedSubview($0) }
        language.widthAnchor.constraint(equalToConstant: 55).isActive = true
        emoji.widthAnchor.constraint(equalToConstant: 55).isActive = true
        bar.widthAnchor.constraint(equalToConstant: 48).isActive = true
        enter.widthAnchor.constraint(equalToConstant: 66).isActive = true
        rootStack.addArrangedSubview(bottom)
    }

    private func display(_ letter: String) -> String {
        isShifted ? letter : letter.lowercased()
    }

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard let button = gesture.view as? UIButton else { return }
        if gesture.state == .began,
           let variants = longPressOptions[ObjectIdentifier(button)] {
            showVariantPopup(for: button, variants: variants)
        }
    }

    private func showVariantPopup(for keyButton: UIButton, variants: [String]) {
        dismissVariantPopup()
        let popup = UIStackView()
        popup.axis = .horizontal
        popup.spacing = 5
        popup.distribution = .fillEqually
        popup.alignment = .center
        popup.backgroundColor = UIColor(red: 0.20, green: 0.20, blue: 0.21, alpha: 1)
        popup.layer.cornerRadius = 11
        popup.layoutMargins = UIEdgeInsets(top: 6, left: 6, bottom: 6, right: 6)
        popup.isLayoutMarginsRelativeArrangement = true

        for variant in variants {
            let option = makeKey(variant) { [weak self] in
                self?.textDocumentProxy.insertText(variant)
                self?.dismissVariantPopup()
            }
            option.titleLabel?.font = .systemFont(ofSize: 20, weight: .medium)
            option.widthAnchor.constraint(equalToConstant: 48).isActive = true
            option.heightAnchor.constraint(equalToConstant: 48).isActive = true
            popup.addArrangedSubview(option)
        }

        view.addSubview(popup)
        popup.translatesAutoresizingMaskIntoConstraints = false
        let keyFrame = keyButton.convert(keyButton.bounds, to: view)
        let width = CGFloat(variants.count) * 53 + 12
        let centerX = min(max(keyFrame.midX, width / 2 + 4), view.bounds.width - width / 2 - 4)
        NSLayoutConstraint.activate([
            popup.centerXAnchor.constraint(equalTo: view.leadingAnchor, constant: centerX),
            popup.bottomAnchor.constraint(equalTo: view.topAnchor, constant: max(4, keyFrame.minY - 5)),
            popup.heightAnchor.constraint(equalToConstant: 60),
            popup.widthAnchor.constraint(equalToConstant: width)
        ])
        variantPopup = popup
    }

    private func dismissVariantPopup() {
        variantPopup?.removeFromSuperview()
        variantPopup = nil
    }

    private func makeKey(_ title: String, special: Bool = false, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: title.count > 2 ? 17 : 23, weight: .regular)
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
