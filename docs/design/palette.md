# Closed Swiss Grid Semantic Palette

`haft` paints exclusively through **thirty semantic `Tone` roles** and **eleven `Fill` roles** (`SemanticTokens` in `crates/haft-view/src/palette.rs`):
- **10 core meaning tones**
- **3 Markdown prose tones** (`Code`, `Subhead`, `Slant`)
- **3 sequential activity-calendar heat tones** (`Heat1`, `Heat2`, `Heat3`, topped by `Amber`)
- **8 lexical code syntax tones** (`SynText`, `SynComment`, `SynKeyword`, `SynFunction`, `SynVariable`, `SynString`, `SynNumber`, `SynType` — detailed in [syntax.md](syntax.md))
- **4 row fills** (`Band`, `Focus`, `Added`, `Removed`), **5 consent-box tab fills** (`TabOpen`, `TabDanger`, `TabWait`, `TabYes`, `TabNo`), and **1 unsandboxed mode fill** (`ModeOpen`)

Zero raw `#rrggbb` literals may appear outside `palette.rs` (`INV-GRID`). Adding or changing a tone requires owner sign-off and an RFC amendment (Iron Law 1).

---

## 1. Core Tones (`Obsidian Graphite` Dark & `Cotton Paper` Light)

Dark hex values target the **Obsidian Graphite** (`#131417`) canvas; light hex values target the **Cotton Paper** (`#FAFAFB`) canvas where **every non-chrome word tone achieves $\ge 5.6:1$ WCAG contrast on white** (and $\ge 4.5:1$ across `Fill::Band` and `Fill::Focus`, verified mechanically by `FrameAuditor` `INV-CONTRAST`).

| `Tone` | Semantic Meaning | Obsidian Graphite (`#131417`) | Cotton Paper (`#FAFAFB`) | Contrast on White | ANSI-16 Fallback (Dark / Light) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Plain` | Body text, live keycaps, numeric shares | Terminal fg (`#E5E7EC` in SVG) | Terminal fg (`#16181D` in SVG) | $\ge 15.0:1$ | Default fg |
| `Strong` | Tool names, main agent, model id, folder basename | Terminal fg + bold (`#F5F6F9`) | Terminal fg + bold (`#16181D`) | $\ge 15.0:1$ | Default fg + bold |
| `Dim` | Secondary text: tool output, key verbs, status labels | `#858B98` | `#5C6370` | `6.1:1` | Bright Black / Black |
| `Faint` | Structural chrome only: gutters (`│`), rules (`─`), box borders, unlit `▫` | `#505562` | `#979EAB` | `2.7:1` *(decorative)* | Bright Black / Black |
| `Accent` | `haft`'s own voice & active focus: `❯`, `▸`, `/commands`, high effort (`xhigh`/`max`) | `#F05D3B` | `#BD3212` *(256-step `130`)* | `5.8:1` | Yellow / Red |
| `Good` | Completed call (`●`/`✓`), `complete`, `AUTO` mode, `✓ copied` | `#4EC07A` | `#18713E` | `6.1:1` | Green |
| `Bad` | Failed/refused call (`✗`), non-zero exit, `< 5%` quota left, danger rail | `#F4586A` | `#CA2036` | `5.6:1` | Bright Red / Red |
| `Warn` | `next:`, `Uncertain` crash calls, `< 20%` quota left, `PRE-CUT` / `REWOUND` | `#EAB642` | `#865A00` | `6.0:1` | Bright Yellow / Yellow |
| `Host` | Harness-authored blocks (`◆`), picked `@paths`, `CONFIRM` mode, `waiting` | `#7E9EF0` | `#3557C7` | `6.3:1` | Bright Blue / Blue |
| `Amber` | Running call (`●`), active subagent, `partial`, `working`, lit `▪` meter cells | `#D4A366` | `#925510` | `5.9:1` | Yellow |

---

## 2. Markdown Prose & Activity Heat Tones

| `Tone` | Semantic Meaning | Obsidian Graphite (`#131417`) | Cotton Paper (`#FAFAFB`) | ANSI-16 / `NO_COLOR` Rule |
| :--- | :--- | :--- | :--- | :--- |
| `Code` | Inline `` `code` `` spans in assistant prose (never tool args or paths) | `#66C5DB` | `#1A6D82` (`5.9:1`) | Cyan; under `NO_COLOR` backticks remain visible |
| `Subhead` | Level-3+ headings (`###`) | `#858B98` + bold | `#5C6370` + bold | Dim + bold; under `NO_COLOR` `###` stays visible |
| `Slant` | `*emphasis*` in assistant prose | Terminal fg + SGR 3 | Terminal fg + SGR 3 | Italic; under `NO_COLOR` `*` stays visible |
| `Heat1` | `/usage` day cell: Q1 of peak day (`▪`) | `#5A392E` | `#E8C4B8` | ANSI-16: `▁`; ASCII: `1` |
| `Heat2` | `/usage` day cell: Q2 of peak day (`▪`) | `#9C4E38` | `#DC8A72` | ANSI-16: `▃`; ASCII: `2` |
| `Heat3` | `/usage` day cell: Q3 of peak day (`■`) | `#D96848` | `#CE5432` | ANSI-16: `▅`; ASCII: `3` *(Q4 = `Amber` `■` / `▇` / `4`)* |

*(Note: On Cotton Paper light, the heat ramp inverts lightness so the busiest day is the darkest ink, while cell shape `▪ ▪ ■ ■` / `▁ ▃ ▅ ▇` / `1 2 3 4` encodes the quarter independently of color.)*

---

## 3. Row Fills, Consent-Box Tab Fills & `ModeOpen`

Row fills paint full-width lines; tab fills stand behind micro-labels with 2-cell horizontal padding (`  ! OUTSIDE  `). Every tab and fill carries an explicit glyph or bracket fallback (`!`, `?`, `✓`, `✗`, `[FLOW]`, `[OPEN]`) so `INV-NO-COLOR` holds everywhere.

| `Fill` | Semantic Meaning | Obsidian Graphite (`bg` / `fg`) | Cotton Paper (`bg` / `fg`) | `NO_COLOR` / ANSI-16 Fallback |
| :--- | :--- | :--- | :--- | :--- |
| `Band` | Sent operator prompts, sticky prompt row 0, danger command block | `#1B1D22` / `#E5E7EC` | `#EFF1F5` / `#16181D` | `❯ ` / `> ` prompt prefix + rule |
| `Focus` | Focused row in `/model`, `/resume`, `/tree`, fleet list, or box choice | `#23262E` / `#E5E7EC` | `#E4E8F0` / `#16181D` | `▸ ` / `> ` focus chevron |
| `Added` | `Patch` / diff added line (`+`) | `#163022` / `#C3F0D4` | `#E4F4EB` / `#134B2B` | Explicit `+` sign + green fg in 16c |
| `Removed` | `Patch` / diff removed line (`-`) | `#3D1C22` / `#FFCFD5` | `#FCE6E9` / `#821525` | Explicit `-` sign + red fg in 16c |
| `TabOpen` | Active focused consent-box tab or focused `PasteChip` | `#F05D3B` / `#131417` bold | `#BD3212` / `#FFFFFF` bold | `[label]` / `>paste ...<`; black on yellow in 16c |
| `TabDanger` | Active `OUTSIDE` or `PUBLISH` consent tab (paired with `Bad` rail) | `#F4586A` / `#131417` bold | `#CA2036` / `#FFFFFF` bold | `[! OUTSIDE]`; white on red in 16c |
| `TabWait` | Unanswered tab, `REVIEW` tab, `FLOW` mode badge, folded `PasteChip` | `#24272F` / `#D5D8E0` | `#E6E9F0` / `#16181D` | `[paste ...]` / `[FLOW]` |
| `TabYes` | Kept `YES` or answered question tab | `#163022` / `#C3F0D4` | `#DCF1E5` / `#134B2B` | `✓` prefix |
| `TabNo` | Kept `NO` tab | `#3D1C22` / `#FFCFD5` | `#FCE6E9` / `#821525` | `✗` prefix |
| `ModeOpen` | Unsandboxed `OPEN` mode badge (never dimmed) | `#EAB642` / `#131417` bold | `#EAB642` / `#16181D` bold | `[OPEN]`; black on bright yellow in 16c |

---

## 4. Theme Selection & `FrameAuditor` Enforcement

- `HAFT_THEME=dark|light` (or `[screen] theme = "dark" | "light"` in `~/.config/haft/config.toml`) selects `Obsidian Graphite` (default) or `Cotton Paper`; `NO_COLOR` disables all SGR colors; `HAFT_ASCII=1` (or non-UTF-8 `LC_CTYPE`) activates the 1:1 ASCII glyph table.
- `INV-ACCENT` enforces that `TabOpen` / `Accent` background fills appear **only** on active focus chips (never across data rows or `SynType`).
- `render.py` (`PAL`, `PAPER`, `FILL`, `PAPER_FILL`, `TAB`, `PAPER_TAB`) uses the exact hex constants above so every SVG in `docs/design/` is byte-identical in palette to `crates/haft-view`.
