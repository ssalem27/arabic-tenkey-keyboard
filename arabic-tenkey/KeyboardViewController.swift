//
//  KeyboardViewController.swift
//  arabic-tenkey
//
//  Created by Safi Salem on 7/20/24.
//

import UIKit

// MARK: - Modifier Families
//
// One combined modifier key (◌) handles both dots and hamza —
// no Arabic letter has both a dot variant AND a hamza variant.
// ل/ك treated as same base (visually similar, no dot variants of their own).

private let modifierFamilies: [String: [String]] = [
    // Ba family — includes nun (same bowl base)
    "ب": ["ب","ت","ث","ن"], "ت": ["ب","ت","ث","ن"],
    "ث": ["ب","ت","ث","ن"], "ن": ["ب","ت","ث","ن"],
    // Jim family
    "ح": ["ح","ج","خ"], "ج": ["ح","ج","خ"], "خ": ["ح","ج","خ"],
    // Dal / Ra / Sin / Sad / Ta / Ain / Fa families
    "د": ["د","ذ"], "ذ": ["د","ذ"],
    "ر": ["ر","ز"], "ز": ["ر","ز"],
    "س": ["س","ش"], "ش": ["س","ش"],
    "ص": ["ص","ض"], "ض": ["ص","ض"],
    "ط": ["ط","ظ"], "ظ": ["ط","ظ"],
    "ع": ["ع","غ"], "غ": ["ع","غ"],
    "ف": ["ف","ق"], "ق": ["ف","ق"],
    // Ha family (ta marbuta)
    "ه": ["ه","ة"], "ة": ["ه","ة"],
    // Lam / Kaf — visually similar, treated as same base
    "ل": ["ل","ك"], "ك": ["ل","ك"],
    // Hamza families — alef, waw, ya
    "ا": ["ا","أ","إ","آ","ء"],
    "أ": ["ا","أ","إ","آ","ء"],
    "إ": ["ا","أ","إ","آ","ء"],
    "آ": ["ا","أ","إ","آ","ء"],
    "ء": ["ا","أ","إ","آ","ء"],
    "و": ["و","ؤ"], "ؤ": ["و","ؤ"],
    "ي": ["ي","ئ"], "ئ": ["ي","ئ"],
]

private let punctChars = ["،", ".", "؟", "!", "؛"]

// MARK: - Key Model

private enum KeyType {
    case letter([String])   // tap cycles through base symbols
    case modifier           // ◌ — cycles dot or hamza family of last char
    case punct              // ، — cycles punctuation
    case space
    case delete
}

private struct Key { let type: KeyType }

// MARK: - Layout
//
//  [ا/ب]  [ح/د]  [ر/س]
//  [ص/ط]  [ع/ف]  [ه/م]
//  [ ل ]  [و/ي]  [ ⌫ ]      ← ل face hints ك; ◌ after ل gives ك
//  [ ، ]  [مسافة]  [ ◌ ]

private let keyGrid: [[Key]] = [
    [
        Key(type: .letter(["ا","ب"])),
        Key(type: .letter(["ح","د"])),
        Key(type: .letter(["ر","س"])),
    ],
    [
        Key(type: .letter(["ص","ط"])),
        Key(type: .letter(["ع","ف"])),
        Key(type: .letter(["ه","م"])),
    ],
    [
        Key(type: .letter(["ل"])),   // ك via ◌
        Key(type: .letter(["و","ي"])),
        Key(type: .delete),
    ],
    [
        Key(type: .punct),
        Key(type: .space),
        Key(type: .modifier),
    ],
]

// MARK: - Controller

class KeyboardViewController: UIInputViewController {

    private var lastTag:  Int  = -1
    private var cycleIdx: Int  = 0
    private var lastTap:  Date = .distantPast
    private let timeout: TimeInterval = 1.0

    private var deleteTimer: Timer?
    private var buttons: [Int: UIButton] = [:]
    private var nextKeyBtn: UIButton!

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        let h = view.heightAnchor.constraint(equalToConstant: 240)
        h.priority = UILayoutPriority(999)
        h.isActive = true
        buildKeyboard()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        DispatchQueue.main.async {
            self.nextKeyBtn?.isHidden = !self.needsInputModeSwitchKey
        }
    }

    override func textDidChange(_ textInput: UITextInput?) {
        applyTheme()
    }

    // MARK: - Build

    private func buildKeyboard() {
        let outer = makeStack(.vertical, spacing: 6)
        outer.layoutMargins = UIEdgeInsets(top: 8, left: 6, bottom: 8, right: 6)
        outer.isLayoutMarginsRelativeArrangement = true
        outer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(outer)
        NSLayoutConstraint.activate([
            outer.topAnchor.constraint(equalTo: view.topAnchor),
            outer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            outer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            outer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        for (r, row) in keyGrid.enumerated() {
            let rowStack = makeStack(.horizontal, spacing: 6)
            for (c, key) in row.enumerated() {
                let tag = r * 3 + c
                let btn = makeButton(key: key, tag: tag)
                buttons[tag] = btn
                rowStack.addArrangedSubview(btn)
            }
            outer.addArrangedSubview(rowStack)
        }

        nextKeyBtn = UIButton(type: .system)
        nextKeyBtn.setImage(UIImage(systemName: "globe"), for: .normal)
        nextKeyBtn.translatesAutoresizingMaskIntoConstraints = false
        nextKeyBtn.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        view.addSubview(nextKeyBtn)
        NSLayoutConstraint.activate([
            nextKeyBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            nextKeyBtn.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
            nextKeyBtn.widthAnchor.constraint(equalToConstant: 30),
            nextKeyBtn.heightAnchor.constraint(equalToConstant: 30),
        ])

        applyTheme()
    }

    // MARK: - Button Factory

    private func makeButton(key: Key, tag: Int) -> UIButton {
        let btn = UIButton(type: .custom)
        btn.tag = tag
        btn.layer.cornerRadius = 10
        btn.layer.masksToBounds = false
        btn.layer.shadowColor   = UIColor.black.cgColor
        btn.layer.shadowOffset  = CGSize(width: 0, height: 1)
        btn.layer.shadowOpacity = 0.3
        btn.layer.shadowRadius  = 1

        switch key.type {
        case .letter(let chars):
            // Primary char large; secondary (or ك hint for ل) small below
            let hint: String? = chars.count > 1 ? chars[1] : (chars[0] == "ل" ? "ك" : nil)
            addFace(to: btn, top: chars[0], topSize: 26, bottom: hint, bottomAlpha: 0.55)
            btn.addTarget(self, action: #selector(letterTapped(_:)), for: .touchUpInside)

        case .modifier:
            // ◌ with small ء hint — signals both dot and hamza capability
            addFace(to: btn, top: "◌", topSize: 24, bottom: "ء", bottomAlpha: 0.55)
            btn.addTarget(self, action: #selector(modifierTapped), for: .touchUpInside)

        case .punct:
            addFace(to: btn, top: "،", topSize: 22, bottom: ".؟!", bottomAlpha: 0.45)
            btn.addTarget(self, action: #selector(punctTapped), for: .touchUpInside)

        case .space:
            addFace(to: btn, top: "مسافة", topSize: 13)
            btn.addTarget(self, action: #selector(spaceTapped), for: .touchUpInside)

        case .delete:
            addFace(to: btn, top: "⌫", topSize: 20)
            btn.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
            let lp = UILongPressGestureRecognizer(target: self, action: #selector(deleteLongPress(_:)))
            lp.minimumPressDuration = 0.35
            btn.addGestureRecognizer(lp)
        }

        return btn
    }

    // MARK: - Face Layout

    private func addFace(to btn: UIButton,
                         top: String, topSize: CGFloat,
                         bottom: String? = nil, bottomAlpha: CGFloat = 1) {
        let topLbl = label(top, size: topSize)
        btn.addSubview(topLbl)

        if let bottom {
            NSLayoutConstraint.activate([
                topLbl.centerXAnchor.constraint(equalTo: btn.centerXAnchor),
                topLbl.centerYAnchor.constraint(equalTo: btn.centerYAnchor, constant: -7),
            ])
            let botLbl = label(bottom, size: 12)
            botLbl.alpha = bottomAlpha
            btn.addSubview(botLbl)
            NSLayoutConstraint.activate([
                botLbl.centerXAnchor.constraint(equalTo: btn.centerXAnchor),
                botLbl.bottomAnchor.constraint(equalTo: btn.bottomAnchor, constant: -5),
            ])
        } else {
            NSLayoutConstraint.activate([
                topLbl.centerXAnchor.constraint(equalTo: btn.centerXAnchor),
                topLbl.centerYAnchor.constraint(equalTo: btn.centerYAnchor),
            ])
        }
    }

    // MARK: - Actions

    @objc private func letterTapped(_ sender: UIButton) {
        let tag = sender.tag
        guard case .letter(let chars) = keyGrid[tag / 3][tag % 3].type else { return }

        let now = Date()
        if tag == lastTag && now.timeIntervalSince(lastTap) < timeout {
            textDocumentProxy.deleteBackward()
            cycleIdx = (cycleIdx + 1) % chars.count
        } else {
            cycleIdx = 0
        }

        textDocumentProxy.insertText(chars[cycleIdx])
        lastTag = tag
        lastTap = now
        pulse(sender)
    }

    @objc private func modifierTapped() {
        guard let last = lastChar() else { return }

        if let family = modifierFamilies[last] {
            let next = family[(family.firstIndex(of: last)! + 1) % family.count]
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(next)
        }
        // If last char has no modifier family, do nothing
        lastTag = -1
    }

    @objc private func punctTapped() {
        guard let last = lastChar(), let pi = punctChars.firstIndex(of: last) else {
            textDocumentProxy.insertText(punctChars[0])
            lastTag = -1
            return
        }
        textDocumentProxy.deleteBackward()
        textDocumentProxy.insertText(punctChars[(pi + 1) % punctChars.count])
        lastTag = -1
    }

    @objc private func spaceTapped() {
        textDocumentProxy.insertText(" ")
        lastTag = -1
    }

    @objc private func deleteTapped() {
        textDocumentProxy.deleteBackward()
        lastTag = -1
    }

    @objc private func deleteLongPress(_ gr: UILongPressGestureRecognizer) {
        switch gr.state {
        case .began:
            textDocumentProxy.deleteBackward()
            deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                self?.textDocumentProxy.deleteBackward()
            }
        case .ended, .cancelled, .failed:
            deleteTimer?.invalidate()
            deleteTimer = nil
        default: break
        }
    }

    // MARK: - Theme

    private func applyTheme() {
        let dark      = textDocumentProxy.keyboardAppearance == .dark
        let bg        = dark ? UIColor(white: 0.15, alpha: 1) : UIColor(red: 0.82, green: 0.84, blue: 0.88, alpha: 1)
        let keyBg     = dark ? UIColor(white: 0.26, alpha: 1) : .white
        let specBg    = dark ? UIColor(white: 0.20, alpha: 1) : UIColor(red: 0.68, green: 0.71, blue: 0.76, alpha: 1)
        let fg: UIColor = dark ? .white : .black

        view.backgroundColor = bg
        nextKeyBtn?.tintColor = fg.withAlphaComponent(0.5)

        for (tag, btn) in buttons {
            let isSpec: Bool
            switch keyGrid[tag / 3][tag % 3].type {
            case .modifier, .punct, .space, .delete: isSpec = true
            default: isSpec = false
            }
            btn.backgroundColor = isSpec ? specBg : keyBg
            btn.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }
        }
    }

    // MARK: - Helpers

    private func lastChar() -> String? {
        textDocumentProxy.documentContextBeforeInput?.last.map(String.init)
    }

    private func makeStack(_ axis: NSLayoutConstraint.Axis, spacing: CGFloat) -> UIStackView {
        let s = UIStackView()
        s.axis = axis
        s.distribution = .fillEqually
        s.spacing = spacing
        return s
    }

    private func label(_ text: String, size: CGFloat) -> UILabel {
        let l = UILabel()
        l.text = text
        l.font = .systemFont(ofSize: size, weight: .regular)
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }

    private func pulse(_ btn: UIButton) {
        UIView.animate(withDuration: 0.06, animations: {
            btn.transform = CGAffineTransform(scaleX: 1.1, y: 1.1)
        }) { _ in
            UIView.animate(withDuration: 0.06) { btn.transform = .identity }
        }
    }
}
