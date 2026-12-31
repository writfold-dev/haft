# Surface, Swiss Grid & Mechanical Visual Laws

`haft-view` (`crates/haft-view`, `~6.0k–8.5k` prod SLOC advisory scale band, `effects = []`) enforces visual craft mechanically through pure functional projection, integer layout calculi, immutable `Block.source` byte slicing, closed Swiss Grid semantic palettes, and exhaustive `FrameAuditor` Look-Plates ([RFC 4](../rfcs/2026-12-31-surface-visuals-and-look-plates.md), [`docs/design/`](../design/README.md)).

---

## 1. Pure Zero-`Scene` Projection & Closed `Overlay` Sum

Rendering is a pure total function:
$$\mathsf{render} : \Sigma_{\text{session}} \times \Sigma_{\text{ui}} \times \mathsf{ThemeSpec} \times \mathsf{TermSize} \times \mathsf{MonoMs} \longrightarrow \mathsf{LaidFrame}$$

- **Zero duplicated `Scene` state:** Closed `TurnNode` layouts memoize purely by `(NodeId, width, CapabilityFlags)` (independent of `now_mono_ms`, which feeds only the non-transcript working line).
- **One closed `Overlay` sum type:** `None | SlashMenu | PathPicker | Pager | AgentInspector(AgentId) | ModelEffort | TreeRewind | Usage | Login`—eliminating 11 flat `Option` fields and impossible multi-overlay states.
- **Prefix-free `KeyCanon` (`Alt+T` `/tree`):** `Key::Esc` is strictly a 1-key (`len == 1`) binding in every posture with zero timeout disambiguation; the `/tree` rewind/branch picker binds to **`Alt+T`** (and `/tree`).
- **Decision preemption:** Any active `OperatorBox` preempts informational overlays (`/usage`, `/login`, `Pager`) so an operator decision is never hidden.

---

## 2. Formal `CC-MD` Streaming, Sticky Headers & `Block.source` `Place` Round-Trip

1. **Construct-Close Markdown (`CC-MD`, `H1`):** Closed blocks never change. Inside the single open block, `CC-MD` **explicitly excludes retroactive CommonMark constructs** (setext `===`/`---` heading underlines, `[label]: url` reference link definitions, HTML block closures, and lazy quote continuations). ATX `#`..`###` headings, list lines, `> ` quotes (`▎ `), and `` ```lang `` code fences (`│ ` / `┆ `) commit row by row on `\n`, while unclosed inline spans (`**`, `*`, `` ` ``, `[text](url`) and pipe tables render literal delimiters until closed—guaranteeing **zero upward committed-row reflow** and **`stream_equals_batch_on_close`** (`finish(fold_chunks(chunks)) == layout_closed(concat(chunks))`).
2. **2-Row Sticky Prompt Bar (`Cells.Sticky`, `S1–S11`):** Pins the scrolled-past prompt's first line on `Fill::Band` (`❯ ` in `Accent`, right-aligned `TURN N · K above` / `PRE-CUT` / `REWOUND` badge) over a `─` hairline on row 1, keeping every body row $r$ at fixed coordinate $r - \text{top}$ and yielding 2-row arrival clearance whenever the next prompt enters `[top, top + 2)`.
3. **Immutable `Block.source` `Place = (BlockId, Part, ByteOffset)` & Direct Slice Copy (`H1, H6`):**
   - `Place.byte_offset` indexes immutable UTF-8 source bytes of `Block.source(part)` directly (`resolve_W(locate_W(p)) == Some(p)` across all widths $W \in [40, 300]$).
   - `Selection::text` slices `Block.source(part)` directly (`copy_W1(p1, p2) == copy_W2(p1, p2)`), retiring brittle `tab_map`/`RowJoin` string reconstruction and structurally excluding `BlockPart::Chrome` rows, left gutters (`│ `, `┆ `, `▎ `, diff line numbers, `child │ `), soft wraps, 4-space tab expansion, and `\xHH` display escapes.
4. **3-Row × 3-Column Swiss Grid Statusline & Monotonic Fleet Table (`Cells.Row`):**
   - Left (*folder/branch/`NΔ`*), Middle (*`CONFIRM`/`AUTO`/`FLOW`/`OPEN` + model/effort*), Right (*`WK`/`5H` remaining share + `CTX` share before cut with `▪▫` integer meters*), Row 3 (*live prefix-free keycap rail with `ESC` first + news slot*), stepping down cleanly from `200` down to `40` columns.
   - Fleet column widths satisfy $w_t \le w_{t+1}$ throughout an active turn and reset only between turns or on resize.

---

## 3. Closed Swiss Grid Palettes & Exhaustive `FrameAuditor` (`4 Palettes × Widths 40..=300`)

Every screen resolves colors exclusively through the 30 `Tone` and 11 `Fill` semantic roles in [`docs/design/palette.md`](../design/palette.md) and [`docs/design/syntax.md`](../design/syntax.md) across:
- **Obsidian Graphite** dark (`#131417`)
- **Cotton Paper** light (`#FAFAFB`, every word tone $\ge 5.6:1$ on white, $\ge 4.5:1$ on `Band`/`Focus`)
- **ANSI-16**
- **`NO_COLOR` + 1:1 `HAFT_ASCII=1` glyph mapping**

One semantic-token `.plate` golden per screen is swept across **4 palettes × all 261 integer widths `40..=300` (`1,044` configurations per screen)** by `FrameAuditor`:

| Invariant | Mechanical Rule Checked on All 1,044 Configurations per Screen |
| :--- | :--- |
| **`INV-GRID`** | Valid cell widths (`AH4`); positive Unicode allowlist (zero C0/C1/ESC/DEL/tab, zero `LRM`/`RLM`/bidi, zero Tag `U+E0000..=U+E007F`); cursor in bounds; zero raw `!#rrggbb`. |
| **`INV-KEYCAP`** | Key rails contain only whole `KEY verb` pairs; zero mid-word clipping; 1-key `ESC` retained at all widths `40..=300`. |
| **`INV-ALIGN`** | Right-aligned numeric columns in fleet & `/usage` tables share exact right edges with `>= 2`-cell gutters. |
| **`INV-CONTRAST`** | Integer WCAG contrast `>= 4.5:1` (`>= 3.0:1` decorative) against the **actual painted cell background**. |
| **`INV-ACCENT`** | `TabOpen` / `Accent` background fills appear strictly on active focus tabs/chips; `SynType != Accent`. |
| **`INV-NO-COLOR`** | Zero SGR color sequences under `NoColor`; paired semantic states differ by character grid alone. |

Finally, `VtLineSim` + `proptest` verifies that `DECSTBM` region-scroll + `DECSET 2026` incremental ANSI diffs (`~42 B/word`) match full-frame repaints cell-for-cell with zero ghost glyphs.
