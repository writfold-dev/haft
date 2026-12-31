# Surface, Swiss Grid & Mechanical Visual Laws

`haft-view` (`crates/haft-view`, `~4,700` prod SLOC, `effects = []`) enforces visual craft mechanically through pure functional projection, integer layout calculi, closed Swiss Grid semantic palettes, and universal `FrameAuditor` Look-Plates ([RFC 4](../rfcs/2026-12-31-surface-visuals-and-look-plates.md), [`docs/design/`](../design/README.md)).

---

## 1. Pure Zero-`Scene` Projection & Closed `Overlay` Sum

Rendering is a pure total function:
$$\mathsf{render} : \Sigma_{\text{session}} \times \Sigma_{\text{ui}} \times \mathsf{ThemeSpec} \times \mathsf{TermSize} \times \mathsf{MonoMs} \longrightarrow \mathsf{LaidFrame}$$

- **Zero duplicated `Scene` state:** Closed `TurnNode` layouts memoize purely by `(NodeId, width, CapabilityFlags)`.
- **One closed `Overlay` sum type:** `None | SlashMenu | PathPicker | Pager | AgentInspector | ModelEffort | TreeRewind | Usage | Login`—eliminating 11 flat `Option` fields and impossible multi-overlay states.
- **Decision preemption:** Any active `OperatorBox` preempts informational overlays (`/usage`, `/login`, `Pager`) so an operator decision is never hidden.

---

## 2. Monotonic Streaming, Sticky Headers & Logical `Place`

1. **Construct-Close Markdown (`H1`):** Closed blocks never change. Inside the single open block, blockquotes (`▎`) and fenced code (`│` / `┆`) stream line by line, while unclosed inline spans (`**`, `*`, `` ` ``) and pipe tables render literal delimiters until closed—guaranteeing **zero upward row reflow**.
2. **2-Row Sticky Prompt Bar (`Cells.Sticky`, `S1–S11`):** Pins the scrolled-past prompt's first line on `Fill::Band` (`❯ ` in `Accent`, right-aligned `TURN N · K above` / `PRE-CUT` / `REWOUND` badge) over a `─` hairline on row 1, keeping every body row $r$ at fixed coordinate $r - \text{top}$ and yielding 2-row arrival clearance whenever the next prompt enters `[top, top + 2)`.
3. **Logical `Place = (BlockId, Part, ByteOffset)` & Gutter-Free Copy (`H1, H6`):**
   - Scroll anchor and selection endpoints survive width resizes (`place_survives_the_width`).
   - `Selection::text` (`cut_joins`) omits `BlockPart::Chrome` rows and left gutters (`│ `, `┆ `, `▎ `, diff line numbers, `child │ `), fuses soft wraps (`RowJoin::Cut`), and restores 4-space-expanded tabs in code/output.
4. **3-Row × 3-Column Swiss Grid Statusline & Monotonic Fleet Table (`Cells.Row`):**
   - Left (*folder/branch/`NΔ`*), Middle (*`CONFIRM`/`AUTO`/`FLOW`/`OPEN` + model/effort + `working`/`waiting`/`asking`/`idle`*), Right (*`WK`/`5H` remaining share + `CTX` share before cut with `▪▫` integer meters*), Row 3 (*live prefix-free keycap rail with `ESC` first + news slot*), stepping down cleanly from `200` down to `40` columns.
   - Fleet column widths satisfy $w_t \le w_{t+1}$ throughout an active turn and reset only between turns or on resize.

---

## 3. Closed Swiss Grid Palettes & `FrameAuditor` (`4 Palettes × 6 Widths`)

Every screen resolves colors exclusively through the 30 `Tone` and 11 `Fill` semantic roles in [`docs/design/palette.md`](../design/palette.md) and [`docs/design/syntax.md`](../design/syntax.md) across:
- **Obsidian Graphite** dark (`#131417`)
- **Cotton Paper** light (`#FAFAFB`, every word tone $\ge 5.6:1$ on white, $\ge 4.5:1$ on `Band`/`Focus`)
- **ANSI-16**
- **`NO_COLOR` + 1:1 `HAFT_ASCII=1` glyph mapping**

One semantic-token `.plate` golden per screen is swept across **4 palettes × 6 widths (`48, 60, 80, 100, 120, 140`)** by `FrameAuditor`:

| Invariant | Mechanical Rule Checked on All 24 Configurations per Screen |
| :--- | :--- |
| **`INV-GRID`** | Valid cell widths; zero C0/C1/ESC/DEL/tab/bidi codepoints; cursor in bounds; zero raw `!#rrggbb`. |
| **`INV-KEYCAP`** | Key rails contain only whole `KEY verb` pairs; zero mid-word clipping; `ESC` retained at all widths. |
| **`INV-ALIGN`** | Right-aligned numeric columns in fleet & `/usage` tables share exact right edges with `>= 2`-cell gutters. |
| **`INV-CONTRAST`** | Integer WCAG contrast `>= 4.5:1` (`>= 3.0:1` decorative) against the **actual painted cell background**. |
| **`INV-ACCENT`** | `TabOpen` / `Accent` background fills appear strictly on active focus tabs/chips; `SynType != Accent`. |
| **`INV-NO-COLOR`** | Zero SGR color sequences under `NoColor`; paired semantic states differ by character grid alone. |

Finally, `VtLineSim` + `proptest` verifies that `DECSTBM` region-scroll + `DECSET 2026` incremental ANSI diffs (`~42 B/word`) match full-frame repaints cell-for-cell with zero ghost glyphs.
