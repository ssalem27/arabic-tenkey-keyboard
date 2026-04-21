//
//  ContentView.swift
//  arabic-tenkey-keyboard
//
//  Created by Safi Salem on 7/20/24.
//

import SwiftUI

private let keyLayoutReference: [(String, String)] = [
    ("1", "ا أ إ آ ء"),
    ("2", "ب ت ث ة"),
    ("3", "ج ح خ"),
    ("4", "د ذ ر ز"),
    ("5", "س ش"),
    ("6", "ص ض ط ظ"),
    ("7", "ع غ ف ق"),
    ("8", "ك ل م"),
    ("9", "ن ه و ي"),
    ("0", "، . ؟ ! ؛"),
]

struct ContentView: View {
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Arabic Tenkey")
                            .font(.largeTitle.bold())
                        Text("T9-style Arabic keyboard for iPhone")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    Divider()

                    // Setup steps
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Setup")
                            .font(.headline)

                        StepView(number: 1, text: "Open Settings → General → Keyboard → Keyboards")
                        StepView(number: 2, text: "Tap 'Add New Keyboard…'")
                        StepView(number: 3, text: "Select 'Arabic Tenkey' from the list")
                        StepView(number: 4, text: "Tap 'Arabic Tenkey' → enable 'Allow Full Access' if needed")
                        StepView(number: 5, text: "In any text field, tap the globe (🌐) to switch keyboards")
                    }

                    Divider()

                    // How to type
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How to Type")
                            .font(.headline)

                        InfoRow(icon: "hand.tap", text: "Tap a key once for its first letter")
                        InfoRow(icon: "hand.tap.fill", text: "Tap the same key again to cycle to the next letter")
                        InfoRow(icon: "timer", text: "Wait ~0.8 seconds to confirm a letter and move on")
                        InfoRow(icon: "delete.left", text: "Tap ⌫ to cancel pending or delete last character")
                        InfoRow(icon: "hand.point.down.left", text: "Hold ⌫ to delete several characters at once")
                    }

                    Divider()

                    // Key layout reference
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Key Layout")
                            .font(.headline)

                        ForEach(keyLayoutReference, id: \.0) { key, chars in
                            HStack {
                                Text(key)
                                    .font(.system(.body, design: .monospaced).bold())
                                    .frame(width: 24)
                                Text(chars)
                                    .font(.body)
                                    .environment(\.layoutDirection, .rightToLeft)
                                Spacer()
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationBarHidden(true)
        }
    }
}

private struct StepView: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundColor(.white)
                .frame(width: 22, height: 22)
                .background(Color.accentColor)
                .clipShape(Circle())
            Text(text)
                .font(.body)
            Spacer()
        }
    }
}

private struct InfoRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 22)
            Text(text)
                .font(.body)
            Spacer()
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
