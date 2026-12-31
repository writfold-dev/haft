# Pure Lexical Code Syntax Highlighting (`haft_view::syntax`)

Code inside fenced Markdown blocks (with a declared language tag) and inside `Patch` diff rows is colored using **eight semantic syntax tones** (`Syn*`) produced by a zero-dependency, pure table-driven lexical scanner in `crates/haft-view/src/syntax.rs`.

## 1. The Eight Syntax Tones

Every Cotton Paper light tone meets $\ge 4.5:1$ WCAG contrast on white (`#FAFAFB`), `Fill::Band` (`#EFF1F5`), `Fill::Added` (`#E4F4EB`), and `Fill::Removed` (`#FCE6E9`), verified mechanically by `FrameAuditor` (`INV-CONTRAST`) and `INV-ACCENT` (`SynType` never aliases `Accent` `#F05D3B` / `#BD3212`).

| `Tone` | Lexical Construct | Obsidian Graphite (`#131417`) | ANSI-16 | Cotton Paper (`#FAFAFB`) |
| :--- | :--- | :--- | :--- | :--- |
| `SynComment` | Line & block comments | `#6E7483` (`#8E94A3` on diff fills) | Bright Black | `#5C6370` |
| `SynKeyword` | Keywords, operators, tags, YAML keys | `#E37080` | Magenta | `#B8224A` |
| `SynFunction` | Function/method names, attributes | `#6ED995` | Green | `#165732` *(256-step `22`)* |
| `SynVariable` | Parameters, `self` | `#D4A366` | Yellow | `#9A5B14` |
| `SynString` | Quoted, raw, and multiline strings | `#89C98E` | Bright Yellow | `#256E3E` |
| `SynNumber` | Numeric literals, constants, CSS hex | `#B39BF0` | Bright Magenta | `#5D38BD` |
| `SynType` | Type, trait, module, and constructor names | `#6AC4D8` | Cyan | `#186A7E` |
| `SynText` | Punctuation & ordinary identifiers | Terminal fg (`#E5E7EC` on dark diff) | Default fg | Terminal fg (`#16181D` on light diff) |

---

## 2. Hard Invariants

- **Zero geometry or copy mutation:** Syntax coloring is a pure byte-span style overlay over laid rows (`effects = []`). It never alters text bytes, cell widths, wrap points, `Place` coordinates, `Selection::text` clipboard output, or journal records.
- **Whole-file diff context:** When coloring a `Patch` receipt, the lexer scans the full target buffer (capped at `1 MiB`; files `> 1 MiB` or unknown languages render cleanly in `SynText`) so a diff hunk inside a multi-line comment or raw string colors accurately.
- **Zero C / regex / tree-sitter dependencies:** One compact `#![forbid(unsafe_code)]` table scanner (`~1,200` SLOC) covering Rust, Python, TypeScript, JavaScript, Go, C, C++, Java, Shell, JSON, TOML, YAML, HTML, CSS, SQL, and Lean 4 (`90–99%` token-class agreement with tree-sitter across benchmarked repositories, with zero FFI or static-musl bloat).
- **Graceful capability fallback:** `NO_COLOR` emits zero SGR sequences; in 16-color mode, diff rows retain their red/green foreground polarity without per-token syntax overrides so `+`/`-` polarity stays unmistakable.
