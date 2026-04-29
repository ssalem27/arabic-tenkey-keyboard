//
//  KeyboardViewController.swift
//  arabic-tenkey
//
//  Created by Safi Salem on 7/20/24.
//

import UIKit

// MARK: - Modifier Families

private let modifierFamilies: [String: [String]] = [
    "ب": ["ب","ت","ث","ن"], "ت": ["ب","ت","ث","ن"],
    "ث": ["ب","ت","ث","ن"], "ن": ["ب","ت","ث","ن"],
    "ح": ["ح","ج","خ"], "ج": ["ح","ج","خ"], "خ": ["ح","ج","خ"],
    "د": ["د","ذ"], "ذ": ["د","ذ"],
    "ر": ["ر","ز"], "ز": ["ر","ز"],
    "س": ["س","ش"], "ش": ["س","ش"],
    "ص": ["ص","ض"], "ض": ["ص","ض"],
    "ط": ["ط","ظ"], "ظ": ["ط","ظ"],
    "ع": ["ع","غ"], "غ": ["ع","غ"],
    "ف": ["ف","ق"], "ق": ["ف","ق"],
    "ه": ["ه","ة"], "ة": ["ه","ة"],
    "ل": ["ل","ك"], "ك": ["ل","ك"],
    "ا": ["ا","أ","إ","آ","ء"], "أ": ["ا","أ","إ","آ","ء"],
    "إ": ["ا","أ","إ","آ","ء"], "آ": ["ا","أ","إ","آ","ء"],
    "ء": ["ا","أ","إ","آ","ء"],
    "و": ["و","ؤ"], "ؤ": ["و","ؤ"],
    "ي": ["ي","ئ"], "ئ": ["ي","ئ"],
]

// MARK: - Layout
//
//  5 columns, 3 key-rows + 1 bottom row:
//
//  [١٢٣]  [ا/ب]  [ح/د]  [ر/س]  [⌫]
//  [◌]    [ص/ط]  [ع/ف]  [ه/م]  │ ↵ (spans rows 1-2)
//  [😊]   [ل(ك)] [و/ي]  [◌]    │
//  [→]    [         مسافة       ]

private enum KeyKind {
    case letter([String])
    case modifier
    case numbers
    case emoji
    case delete
    case returnPlaceholder
}

private let keyGrid: [[KeyKind]] = [
    [.numbers,  .letter(["ا","ب"]), .letter(["ح","د"]), .letter(["ر","س"]), .delete],
    [.modifier, .letter(["ص","ط"]), .letter(["ع","ف"]), .letter(["ه","م"]), .returnPlaceholder],
    [.emoji,    .letter(["ل"]),     .letter(["و","ي"]), .modifier,          .returnPlaceholder],
]

// MARK: - Controller

class KeyboardViewController: UIInputViewController {

    private var lastTag:  Int  = -1
    private var cycleIdx: Int  = 0
    private var lastTap:  Date = .distantPast
    private let timeout: TimeInterval = 1.0

    private var deleteTimer: Timer?

    private var buttons: [Int: UIButton] = [:]
    private var returnBtn: UIButton!
    private var spaceBtn:  UIButton!
    private var nextBtn:   UIButton!

    private var placeholder1: UIView!
    private var placeholder2: UIView!

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        let h = view.heightAnchor.constraint(equalToConstant: 260)
        h.priority = UILayoutPriority(999)
        h.isActive = true
        buildKeyboard()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        applyTheme()
    }

    // MARK: - Build

    private func buildKeyboard() {
        let outer = vstack(spacing: 6)
        outer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(outer)
        NSLayoutConstraint.activate([
            outer.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            outer.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
            outer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            outer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
        ])

        // Rows 0–2
        for (r, row) in keyGrid.enumerated() {
            let rowStack = hstack(spacing: 6)
            for (c, kind) in row.enumerated() {
                let tag = r * 5 + c
                if case .returnPlaceholder = kind {
                    let ph = UIView()
                    ph.backgroundColor = .clear
                    ph.isUserInteractionEnabled = false
                    rowStack.addArrangedSubview(ph)
                    if r == 1 { placeholder1 = ph } else { placeholder2 = ph }
                } else {
                    let btn = makeButton(kind: kind, tag: tag)
                    buttons[tag] = btn
                    rowStack.addArrangedSubview(btn)
                }
            }
            outer.addArrangedSubview(rowStack)
        }

        // Return button — anchored to placeholders
        returnBtn = UIButton(type: .custom)
        returnBtn.translatesAutoresizingMaskIntoConstraints = false
        styleKey(returnBtn)
        addFace(to: returnBtn, top: "↵", topSize: 20)
        returnBtn.addTarget(self, action: #selector(returnTapped), for: .touchDown)
        view.addSubview(returnBtn)
        NSLayoutConstraint.activate([
            returnBtn.topAnchor.constraint(equalTo: placeholder1.topAnchor),
            returnBtn.bottomAnchor.constraint(equalTo: placeholder2.bottomAnchor),
            returnBtn.leadingAnchor.constraint(equalTo: placeholder1.leadingAnchor),
            returnBtn.trailingAnchor.constraint(equalTo: placeholder1.trailingAnchor),
        ])

        // Bottom row: [→] [مسافة (fills)]
        buildBottomRow(outer: outer)

        applyTheme()
    }

    private func buildBottomRow(outer: UIStackView) {
        let row = UIStackView()
        row.axis = .horizontal
        row.distribution = .fill
        row.spacing = 6
        outer.addArrangedSubview(row)

        // Next-letter separator (left side)
        nextBtn = UIButton(type: .custom)
        styleKey(nextBtn)
        addFace(to: nextBtn, top: "→", topSize: 20)
        nextBtn.addTarget(self, action: #selector(nextLetterTapped), for: .touchDown)
        row.addArrangedSubview(nextBtn)

        // Space bar (fills remaining width)
        spaceBtn = UIButton(type: .custom)
        styleKey(spaceBtn)
        addFace(to: spaceBtn, top: "مسافة", topSize: 13)
        spaceBtn.addTarget(self, action: #selector(spaceTapped), for: .touchDown)
        spaceBtn.setContentHuggingPriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(spaceBtn)

        // Pin arrow to one key-column width
        if let ref = buttons.values.first {
            nextBtn.widthAnchor.constraint(equalTo: ref.widthAnchor).isActive = true
        }
    }

    // MARK: - Button Factory

    private func makeButton(kind: KeyKind, tag: Int) -> UIButton {
        let btn = UIButton(type: .custom)
        btn.tag = tag
        styleKey(btn)

        switch kind {
        case .letter(let chars):
            let hint = chars.count > 1 ? chars[1] : (chars[0] == "ل" ? "ك" : nil)
            addFace(to: btn, top: chars[0], topSize: 24, bottom: hint)
            btn.addTarget(self, action: #selector(letterTapped(_:)), for: .touchDown)

        case .modifier:
            addFace(to: btn, top: "◌", topSize: 22)
            btn.addTarget(self, action: #selector(modifierTapped), for: .touchDown)

        case .numbers:
            addFace(to: btn, top: "١٢٣", topSize: 13)

        case .emoji:
            btn.setImage(UIImage(systemName: "face.smiling"), for: .normal)
            btn.addTarget(self, action: #selector(emojiTapped), for: .touchDown)

        case .delete:
            addFace(to: btn, top: "⌫", topSize: 20)
            btn.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
            let lp = UILongPressGestureRecognizer(target: self, action: #selector(deleteLongPress(_:)))
            lp.minimumPressDuration = 0.35
            btn.addGestureRecognizer(lp)

        case .returnPlaceholder:
            break
        }

        return btn
    }

    private func styleKey(_ btn: UIButton) {
        btn.layer.cornerRadius = 10
        btn.layer.shadowColor   = UIColor.black.cgColor
        btn.layer.shadowOffset  = CGSize(width: 0, height: 1)
        btn.layer.shadowOpacity = 0.3
        btn.layer.shadowRadius  = 1
    }

    // MARK: - Face Layout

    private func addFace(to btn: UIButton, top: String, topSize: CGFloat, bottom: String? = nil) {
        let topLbl = lbl(top, size: topSize)
        btn.addSubview(topLbl)
        if let bottom {
            NSLayoutConstraint.activate([
                topLbl.centerXAnchor.constraint(equalTo: btn.centerXAnchor),
                topLbl.centerYAnchor.constraint(equalTo: btn.centerYAnchor, constant: -7),
            ])
            let botLbl = lbl(bottom, size: 11)
            botLbl.alpha = 0.55
            btn.addSubview(botLbl)
            NSLayoutConstraint.activate([
                botLbl.centerXAnchor.constraint(equalTo: btn.centerXAnchor),
                botLbl.bottomAnchor.constraint(equalTo: btn.bottomAnchor, constant: -4),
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
        let r = tag / 5, c = tag % 5
        guard case .letter(let chars) = keyGrid[r][c] else { return }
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
        guard let last = lastChar(), let family = modifierFamilies[last] else { return }
        let next = family[(family.firstIndex(of: last)! + 1) % family.count]
        textDocumentProxy.deleteBackward()
        textDocumentProxy.insertText(next)
        lastTag = -1
    }

    @objc private func returnTapped() {
        textDocumentProxy.insertText("\n")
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

    @objc private func emojiTapped() {
        advanceToNextInputMode()
    }

    @objc private func nextLetterTapped() {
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
        let dark   = textDocumentProxy.keyboardAppearance == .dark
        let bg     = dark ? UIColor(white: 0.15, alpha: 1) : UIColor(red: 0.82, green: 0.84, blue: 0.88, alpha: 1)
        let keyBg  = dark ? UIColor(white: 0.26, alpha: 1) : .white
        let specBg = dark ? UIColor(white: 0.20, alpha: 1) : UIColor(red: 0.68, green: 0.71, blue: 0.76, alpha: 1)
        let retBg  = dark ? UIColor(white: 0.30, alpha: 1) : UIColor(red: 0.58, green: 0.62, blue: 0.67, alpha: 1)
        let fg: UIColor = dark ? .white : .black

        view.backgroundColor = bg

        spaceBtn.backgroundColor = keyBg
        spaceBtn.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }

        nextBtn.backgroundColor = specBg
        nextBtn.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }

        returnBtn.backgroundColor = retBg
        returnBtn.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }

        for (tag, btn) in buttons {
            let r = tag / 5, c = tag % 5
            switch keyGrid[r][c] {
            case .letter:
                btn.backgroundColor = keyBg
            case .modifier, .numbers, .emoji, .delete:
                btn.backgroundColor = specBg
            case .returnPlaceholder:
                break
            }
            btn.tintColor = fg
            btn.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }
        }
    }

    // MARK: - Helpers

    private func lastChar() -> String? {
        textDocumentProxy.documentContextBeforeInput?.last.map(String.init)
    }

    private func vstack(spacing: CGFloat) -> UIStackView {
        let s = UIStackView()
        s.axis = .vertical
        s.distribution = .fillEqually
        s.spacing = spacing
        return s
    }

    private func hstack(spacing: CGFloat) -> UIStackView {
        let s = UIStackView()
        s.axis = .horizontal
        s.distribution = .fillEqually
        s.spacing = spacing
        return s
    }

    private func lbl(_ text: String, size: CGFloat) -> UILabel {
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
