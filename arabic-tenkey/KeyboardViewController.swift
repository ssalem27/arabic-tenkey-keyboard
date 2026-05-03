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

// MARK: - Letter Layout
//
//  [١٢٣] [ا/ب] [ح/د] [ر/س] [⌫]
//  [◌]   [ص/ط] [ع/ف] [ه/م] │ ↵
//  [😊]  [ل(ك)] [و/ي] [◌]  │
//  [→]   [      مسافة      ]
//
// Numbers Layout (classic phone numpad):
//
//  [اب]  [١]  [٢]  [٣]  [⌫]
//  [😊]  [٤]  [٥]  [٦]  │ ↵
//  [sp]  [٧]  [٨]  [٩]  │
//  [              ٠            ]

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
    private var numbersMode = false

    // Letter mode views
    private var letterOuter: UIStackView!
    private var letterReturn: UIButton!
    private var lph1: UIView!
    private var lph2: UIView!
    private var spaceBtn: UIButton!
    private var nextBtn:  UIButton!
    private var letterButtons: [Int: UIButton] = [:]

    // Numbers mode views
    private var numOuter: UIStackView!
    private var numReturn: UIButton!
    private var nph1: UIView!
    private var nph2: UIView!
    private var numDigitBtns:   [UIButton] = []
    private var numSpecialBtns: [UIButton] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        let h = view.heightAnchor.constraint(equalToConstant: 260)
        h.priority = UILayoutPriority(999)
        h.isActive = true
        buildLetterKeyboard()
        buildNumpad()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        applyTheme()
    }

    // MARK: - Shared Constraints Helper

    private func pinToKeyboardArea(_ stack: UIStackView) {
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
        ])
    }

    // MARK: - Letter Keyboard

    private func buildLetterKeyboard() {
        letterOuter = vstack(spacing: 6)
        letterOuter.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(letterOuter)
        pinToKeyboardArea(letterOuter)

        for (r, row) in keyGrid.enumerated() {
            let rowStack = hstack(spacing: 6)
            for (c, kind) in row.enumerated() {
                let tag = r * 5 + c
                if case .returnPlaceholder = kind {
                    let ph = UIView()
                    ph.backgroundColor = .clear
                    ph.isUserInteractionEnabled = false
                    rowStack.addArrangedSubview(ph)
                    if r == 1 { lph1 = ph } else { lph2 = ph }
                } else {
                    let btn = makeLetterButton(kind: kind, tag: tag)
                    letterButtons[tag] = btn
                    rowStack.addArrangedSubview(btn)
                }
            }
            letterOuter.addArrangedSubview(rowStack)
        }

        // Return button overlaid on the two placeholders
        letterReturn = UIButton(type: .custom)
        letterReturn.translatesAutoresizingMaskIntoConstraints = false
        styleKey(letterReturn)
        addFace(to: letterReturn, top: "↵", topSize: 20)
        letterReturn.addTarget(self, action: #selector(returnTapped), for: .touchDown)
        view.addSubview(letterReturn)
        NSLayoutConstraint.activate([
            letterReturn.topAnchor.constraint(equalTo: lph1.topAnchor),
            letterReturn.bottomAnchor.constraint(equalTo: lph2.bottomAnchor),
            letterReturn.leadingAnchor.constraint(equalTo: lph1.leadingAnchor),
            letterReturn.trailingAnchor.constraint(equalTo: lph1.trailingAnchor),
        ])

        // Bottom row: [→] [مسافة]
        let bottomRow = UIStackView()
        bottomRow.axis = .horizontal
        bottomRow.distribution = .fill
        bottomRow.spacing = 6
        letterOuter.addArrangedSubview(bottomRow)

        nextBtn = UIButton(type: .custom)
        styleKey(nextBtn)
        addFace(to: nextBtn, top: "→", topSize: 20)
        nextBtn.addTarget(self, action: #selector(nextLetterTapped), for: .touchDown)
        bottomRow.addArrangedSubview(nextBtn)

        spaceBtn = UIButton(type: .custom)
        styleKey(spaceBtn)
        addFace(to: spaceBtn, top: "مسافة", topSize: 13)
        spaceBtn.addTarget(self, action: #selector(spaceTapped), for: .touchDown)
        spaceBtn.setContentHuggingPriority(.defaultLow, for: .horizontal)
        bottomRow.addArrangedSubview(spaceBtn)

        if let ref = letterButtons.values.first {
            nextBtn.widthAnchor.constraint(equalTo: ref.widthAnchor).isActive = true
        }
    }

    private func makeLetterButton(kind: KeyKind, tag: Int) -> UIButton {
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
            btn.addTarget(self, action: #selector(numbersTapped), for: .touchDown)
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

    // MARK: - Numpad

    private func buildNumpad() {
        numOuter = vstack(spacing: 6)
        numOuter.translatesAutoresizingMaskIntoConstraints = false
        numOuter.isHidden = true
        view.addSubview(numOuter)
        pinToKeyboardArea(numOuter)

        let digitRows = [["١","٢","٣"], ["٤","٥","٦"], ["٧","٨","٩"]]

        for (r, digits) in digitRows.enumerated() {
            let rowStack = hstack(spacing: 6)

            // Left key per row
            let leftBtn = UIButton(type: .custom)
            styleKey(leftBtn)
            switch r {
            case 0:
                addFace(to: leftBtn, top: "اب", topSize: 13)
                leftBtn.addTarget(self, action: #selector(numbersTapped), for: .touchDown)
            case 1:
                leftBtn.setImage(UIImage(systemName: "face.smiling"), for: .normal)
                leftBtn.addTarget(self, action: #selector(emojiTapped), for: .touchDown)
            default:
                addFace(to: leftBtn, top: "مسافة", topSize: 11)
                leftBtn.addTarget(self, action: #selector(spaceTapped), for: .touchDown)
            }
            rowStack.addArrangedSubview(leftBtn)
            numSpecialBtns.append(leftBtn)

            // Three digit keys
            for digit in digits {
                let btn = UIButton(type: .custom)
                styleKey(btn)
                addFace(to: btn, top: digit, topSize: 26)
                btn.addTarget(self, action: #selector(digitTapped(_:)), for: .touchDown)
                rowStack.addArrangedSubview(btn)
                numDigitBtns.append(btn)
            }

            // Right key: delete (row 0) or placeholder (rows 1-2) for spanning return
            if r == 0 {
                let delBtn = UIButton(type: .custom)
                styleKey(delBtn)
                addFace(to: delBtn, top: "⌫", topSize: 20)
                delBtn.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
                let lp = UILongPressGestureRecognizer(target: self, action: #selector(deleteLongPress(_:)))
                lp.minimumPressDuration = 0.35
                delBtn.addGestureRecognizer(lp)
                rowStack.addArrangedSubview(delBtn)
                numSpecialBtns.append(delBtn)
            } else {
                let ph = UIView()
                ph.backgroundColor = .clear
                ph.isUserInteractionEnabled = false
                rowStack.addArrangedSubview(ph)
                if r == 1 { nph1 = ph } else { nph2 = ph }
            }

            numOuter.addArrangedSubview(rowStack)
        }

        // Return button spanning rows 1-2
        numReturn = UIButton(type: .custom)
        numReturn.translatesAutoresizingMaskIntoConstraints = false
        styleKey(numReturn)
        addFace(to: numReturn, top: "↵", topSize: 20)
        numReturn.addTarget(self, action: #selector(returnTapped), for: .touchDown)
        numReturn.isHidden = true
        view.addSubview(numReturn)
        NSLayoutConstraint.activate([
            numReturn.topAnchor.constraint(equalTo: nph1.topAnchor),
            numReturn.bottomAnchor.constraint(equalTo: nph2.bottomAnchor),
            numReturn.leadingAnchor.constraint(equalTo: nph1.leadingAnchor),
            numReturn.trailingAnchor.constraint(equalTo: nph1.trailingAnchor),
        ])

        // Bottom row: full-width ٠
        let zeroBtn = UIButton(type: .custom)
        styleKey(zeroBtn)
        addFace(to: zeroBtn, top: "٠", topSize: 26)
        zeroBtn.addTarget(self, action: #selector(digitTapped(_:)), for: .touchDown)
        numDigitBtns.append(zeroBtn)
        numOuter.addArrangedSubview(zeroBtn)
    }

    // MARK: - Face Layout

    private func styleKey(_ btn: UIButton) {
        btn.layer.cornerRadius = 10
        btn.layer.shadowColor   = UIColor.black.cgColor
        btn.layer.shadowOffset  = CGSize(width: 0, height: 1)
        btn.layer.shadowOpacity = 0.3
        btn.layer.shadowRadius  = 1
    }

    private func addFace(to btn: UIButton, top: String, topSize: CGFloat, bottom: String? = nil) {
        btn.viewWithTag(100)?.removeFromSuperview()
        btn.viewWithTag(101)?.removeFromSuperview()

        let topLbl = lbl(top, size: topSize)
        topLbl.tag = 100
        btn.addSubview(topLbl)

        if let bottom {
            NSLayoutConstraint.activate([
                topLbl.centerXAnchor.constraint(equalTo: btn.centerXAnchor),
                topLbl.centerYAnchor.constraint(equalTo: btn.centerYAnchor, constant: -7),
            ])
            let botLbl = lbl(bottom, size: 11)
            botLbl.tag = 101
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

    @objc private func numbersTapped() {
        numbersMode.toggle()
        lastTag = -1
        letterOuter.isHidden  = numbersMode
        letterReturn.isHidden = numbersMode
        numOuter.isHidden     = !numbersMode
        numReturn.isHidden    = !numbersMode
        applyTheme()
    }

    @objc private func digitTapped(_ sender: UIButton) {
        guard let label = (sender.viewWithTag(100) as? UILabel)?.text else { return }
        textDocumentProxy.insertText(label)
        lastTag = -1
    }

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

        // Letter mode
        spaceBtn.backgroundColor = keyBg
        nextBtn.backgroundColor  = specBg
        [spaceBtn, nextBtn].forEach { btn in
            btn?.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }
        }
        letterReturn.backgroundColor = retBg
        letterReturn.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }

        for (tag, btn) in letterButtons {
            let r = tag / 5, c = tag % 5
            switch keyGrid[r][c] {
            case .letter:   btn.backgroundColor = keyBg
            default:        btn.backgroundColor = specBg
            }
            btn.tintColor = fg
            btn.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }
        }

        // Numbers mode
        numDigitBtns.forEach {
            $0.backgroundColor = keyBg
            $0.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }
        }
        numSpecialBtns.forEach {
            $0.backgroundColor = specBg
            $0.tintColor = fg
            $0.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }
        }
        numReturn.backgroundColor = retBg
        numReturn.subviews.compactMap { $0 as? UILabel }.forEach { $0.textColor = fg }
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
