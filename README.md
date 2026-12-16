# Palette ⌘K — a command palette for SwiftUI, with a real fuzzy matcher

[![CI](https://github.com/monsefknk/Palette/actions/workflows/ci.yml/badge.svg)](https://github.com/monsefknk/Palette/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![macOS 14](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)
![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

<p align="center"><img src="screenshots/palette.png" width="620" alt="Palette filtering commands with the query gp"></p>

Two small libraries:

- **Fuzzy**: fzf-style fuzzy matching with no dependencies. It returns a score *and* the matched character positions.
- **Palette**: a drop-in `⌘K` palette for SwiftUI apps: highlighted matches, arrow keys, Return, Escape.

```swift
import Palette

ContentView()
    .commandPalette(isPresented: $showPalette, commands: [
        Command("New File", group: "File", symbol: "doc.badge.plus", shortcut: "⌘N") { newFile() },
        Command("Toggle Terminal", group: "View", symbol: "terminal") { toggleTerminal() },
    ])
```

## How the matching works

Every query character must appear in order. Among all the ways to place them, `Fuzzy` picks the
**best-scoring alignment with dynamic programming**, not the first greedy one:

| Rule | Example |
|---|---|
| Word starts (after space, `-`, `_`, `/`, `.`, `:`) score high | `gp` → **G**it: **P**ush |
| camelCase humps count as word starts | `fb` → **f**oo**B**ar beats fa**b**ric |
| Consecutive runs score high | `term` → Toggle **Term**inal |
| Gaps cost a little, more the longer they are | `ct` → **c**at-**t**oy, not **c**a**t**-toy |
| Smart case: a capital in the query makes it case-sensitive | `READ` ≠ `readme` |
| Diacritics are folded | `creme` → Café **Crème** |
| Shorter candidates win ties | `open` → **Open** before **Open** Recent |

A test enumerates *every* alignment for 400 random small inputs and checks the DP always finds the optimum.

```bash
swift test
swift run PaletteDemo            # a tiny macOS app: press ⌘K
```

## License

MIT — see [LICENSE](LICENSE).
