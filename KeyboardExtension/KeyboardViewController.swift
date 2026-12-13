import UIKit

final class KeyboardViewController: UIInputViewController {
    private var isKaitag = true
    private let rootStack = UIStackView()

    private let kaitagRows = [
        ["Й","Ц","У","К","Е","Н","Г","Ш","Щ","З","Х"],
        ["Ф","Ы","В","А","П","Р","О","Л","Д","Ж","Э"],
        ["Я","Ч","С","М","И","Т","Ь","Б","Ю","Г|","Х|"],
        ["Хъ","Ц|","К|","Къ","П|","Ч|","Т|","|"]
    ]
    private let russianRows = [
        ["Й","Ц","У","К","Е","Н","Г","Ш","Щ","З","Х"],
        ["Ф","Ы","В","А","П","Р","О","Л","Д","Ж","Э"],
        ["Я","Ч","С","М","И","Т","Ь","Б","Ю"]
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .secondarySystemBackground
        rootStack.axis = .vertical
        rootStack.spacing = 8
        rootStack.distribution = .fillEqually
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(rootStack)
        NSLayoutConstraint.activate([
            rootStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            rootStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            rootStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            rootStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8)
        ])
        rebuildKeys()
    }

    private func rebuildKeys() {
        rootStack.arrangedSubviews.forEach {
            rootStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        let rows = isKaitag ? kaitagRows : russianRows
        for letters in rows {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 4
            row.distribution = .fillEqually
            for letter in letters {
                let button = makeKey(letter) { [weak self] in
                    self?.textDocumentProxy.insertText(letter)
                }
                if isKaitag, let variants = longPressVariants[letter] {
                    let hold = UILongPressGestureRecognizer(
                        target: self,
                        action: #selector(handleLongPress(_:))
                    )
                    hold.minimumPressDuration = 0.45
                    button.addGestureRecognizer(hold)
                    button.accessibilityHint = "Зажмите, чтобы увидеть дополнительные буквы"
                    longPressOptions[ObjectIdentifier(button)] = variants
                }
                row.addArrangedSubview(button)
            }
            rootStack.addArrangedSubview(row)
        }
        let bottom = UIStackView()
        bottom.axis = .horizontal
        bottom.spacing = 4
        bottom.distribution = .fillEqually
        bottom.addArrangedSubview(makeKey("🌐") { [weak self] in
            self?.dismissVariantPopup()
            self?.isKaitag.toggle()
            self?.rebuildKeys()
        })
        bottom.addArrangedSubview(makeKey("⌫") { [weak self] in
            self?.textDocumentProxy.deleteBackward()
        })
        bottom.addArrangedSubview(makeKey("Пробел") { [weak self] in
            self?.textDocumentProxy.insertText(" ")
        })
        bottom.addArrangedSubview(makeKey("Ввод") { [weak self] in
            self?.textDocumentProxy.insertText("\\n")
        })
        rootStack.addArrangedSubview(bottom)
    }

    private let longPressVariants: [String: [String]] = [
        "Г": ["Гь"],
        "Х": ["Хь", "Хъ", "Х|"],
        "К": ["Кь", "Къ", "К|"]
    ]
    private var longPressOptions: [ObjectIdentifier: [String]] = [:]
    private var variantPopup: UIView?

    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard let button = gesture.view as? UIButton else { return }
        switch gesture.state {
        case .began:
            guard let variants = longPressOptions[ObjectIdentifier(button)] else { return }
            showVariantPopup(for: button, variants: variants)
        case .cancelled, .failed, .ended:
            // Popup remains visible after the long press so the user can tap a variant.
            break
        default:
            break
        }
    }

    private func showVariantPopup(for keyButton: UIButton, variants: [String]) {
        dismissVariantPopup()
        let popup = UIStackView()
        popup.axis = .horizontal
        popup.spacing = 5
        popup.distribution = .fillEqually
        popup.alignment = .center
        popup.backgroundColor = .secondarySystemBackground
        popup.layer.cornerRadius = 9
        popup.layer.borderWidth = 0.5
        popup.layer.borderColor = UIColor.separator.cgColor
        popup.layoutMargins = UIEdgeInsets(top: 6, left: 6, bottom: 6, right: 6)
        popup.isLayoutMarginsRelativeArrangement = true

        for variant in variants {
            let option = UIButton(type: .system)
            option.setTitle(variant, for: .normal)
            option.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
            option.backgroundColor = .systemBackground
            option.layer.cornerRadius = 6
            option.addAction(UIAction { [weak self] _ in
                self?.textDocumentProxy.insertText(variant)
                self?.dismissVariantPopup()
            }, for: .touchUpInside)
            popup.addArrangedSubview(option)
            option.widthAnchor.constraint(greaterThanOrEqualToConstant: 42).isActive = true
            option.heightAnchor.constraint(equalToConstant: 42).isActive = true
        }

        view.addSubview(popup)
        popup.translatesAutoresizingMaskIntoConstraints = false
        let keyFrame = keyButton.convert(keyButton.bounds, to: view)
        let desiredWidth = CGFloat(variants.count) * 47 + 20
        let centerX = min(max(keyFrame.midX, desiredWidth / 2 + 4), view.bounds.width - desiredWidth / 2 - 4)
        NSLayoutConstraint.activate([
            popup.centerXAnchor.constraint(equalTo: view.leadingAnchor, constant: centerX),
            popup.bottomAnchor.constraint(equalTo: view.topAnchor, constant: max(4, keyFrame.minY - 5)),
            popup.heightAnchor.constraint(equalToConstant: 56),
            popup.widthAnchor.constraint(greaterThanOrEqualToConstant: desiredWidth)
        ])
        variantPopup = popup
    }

    private func dismissVariantPopup() {
        variantPopup?.removeFromSuperview()
        variantPopup = nil
    }

    private func makeKey(_ title: String, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: title.count > 3 ? 13 : 17, weight: .medium)
        button.backgroundColor = .systemBackground
        button.setTitleColor(.label, for: .normal)
        button.layer.cornerRadius = 5
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }
}
