# Arabic Tenkey Keyboard

A custom iOS keyboard extension for typing Arabic using a compact 10-key layout.

## Background

Arabic-English speakers tend to type Arabic phonetically using numbers — a workaround that's been around since SMS days, where numbers substitute for letters that share a visual resemblance (e.g. 3 and 7). That numbering pattern maps naturally onto a phone keypad, which got me thinking about compact keyboard designs.

After looking into how other languages handle small-form input, I came across the Korean tenkey keyboard. Korean groups consonants by visual similarity across 10 keys, using a modifier to cycle through variants. Arabic has the same underlying structure — most letters are just a base shape with dots added — so the model translates well.

## How It Works

The keyboard uses a 4-row, 3-column grid:

```
[ا/ب]  [ح/د]  [ر/س]
[ص/ط]  [ع/ف]  [ه/م]
[ل(ك)] [و/ي]  [ ⌫ ]
[ ، ]  [مسافة]  [ ◌ ]
```

**Letter keys (rows 1–3):** Each key holds two base characters. Tapping cycles between them.

**◌ (modifier key):** Applies the appropriate diacritic variant to the last typed character.
- Dot families: ب → ت → ث → ن, ح → ج → خ, and so on
- Hamza families: ا → أ → إ → آ → ء, و → ؤ, ي → ئ
- Lam/Kaf: ل → ك (visually similar, treated as one family)

**، (punctuation key):** Cycles through ، . ؟ ! ؛ on repeated taps.

**⌫:** Tap to delete, hold for continuous delete.

## Setup

1. Build and run the app on a physical iPhone (keyboard extensions don't work in Simulator)
2. Go to **Settings → General → Keyboard → Keyboards → Add New Keyboard**
3. Select **Arabic Tenkey**
4. In any text field, tap the 🌐 globe key to switch to it

## Requirements

- iOS 16.4+
- Xcode 14+
- Physical iPhone for testing
