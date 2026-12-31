# RFC 4: Ring 4 `haft-view`, Swiss Grid Visuals, Construct-Close Streaming, Look-Plates (`FrameAuditor` + `VtLineSim`) & `/dev/tty` Handoffs

- **Status:** Accepted
- **Date:** 2026-12-31
- **Owner:** Tarek Nawara
- **Axioms:** `M1`, `M2`, `H1`, `H2`, `H6`, `H7`
- **Basis Tasks:** `T01`, `T03`, `T04`, `T09`, `T12`, `T17`, `T18`, `T21–T23`

---

## 1. Zero-`Scene` Pure View Projection (`crates/haft-view`, `~4,700` Prod SLOC)

In legacy `writfold`, `writfold-harness-view` (`44.8k` `src/` LOC) maintained a mutable 38-field `Scene` struct synchronized via a 42-variant `View` event bus, while `Present` (`70` fields) layered 11 `Option<Modal>` fields on top.

In **`haft-view`** (`effects = []`, `#![forbid(unsafe_code)]`, never naming `haft-host`), rendering is **one pure total projection function**:

```rust
pub fn render(
    session: &SessionState,
    ui: &UiState,
    theme: ThemeSpec,
    size: TermSize,
    now_mono_ms: u64,
) -> LaidFrame
```

- **Closed block memoization without state duplication:** Because closed `TurnNode` blocks are immutable (`Axiom H1`), an internal pure layout cache keyed by `(NodeId, width, CapabilityFlags)` memoizes closed block `LaidBlock` slices in $O(1)$ across frames without duplicating a single field of domain state!
- **One closed `Overlay` sum type:** `ui.viewport.overlay` has type `Overlay` (`None | SlashMenu | PathPicker | Pager | AgentInspector | ModelEffort | TreeRewind | Usage | Login`). Impossible multi-modal states cannot be represented.
- **Urgent consent preemption:** Whenever `session.consent` holds an active `OperatorBox` and `ui.viewport.overlay` is a full-screen informational view (`Usage`, `Login`, `Pager`), `step` closes or suspends the view so an operator decision is **never** hidden behind an overlay ([`docs/design/language.md`](../design/language.md)).

---

## 2. Text-Span `LaidRow`, Logical `Place` & Gutter-Free Copy (`Axioms H1, H6`)

A dumb 2D `Vec<Vec<Cell>>` canonical buffer forgets where words wrapped, which columns are decorative gutters, and where the user scrolled when the terminal resizes. `haft-view` represents every laid transcript block as **logical text spans with typed row joins**:

```rust
pub struct Place {
    pub block: BlockId,
    pub part: BlockPart,     // Prompt | Prose | CodeFence | Diff | Output | Receipt | Chrome
    pub byte_offset: u32,
}

pub enum RowJoin {
    Newline,                 // Original hard '\n' in source/prose
    Cut,                     // Soft cell wrap inside a long code/command line ('┆' gutter)
    Space,                   // Word-wrap break at an ASCII space
}

pub struct LaidRow {
    pub origin: Option<Place>,
    pub join_to_next: RowJoin,
    pub gutter_cells: u8,    // Non-copied left chrome ('│ ', '┆ ', '▎ ', line numbers, 'child │ ')
    pub text: CompactStr,    // Sanitized UTF-8 body text
    pub spans: SmallVec<[StyleSpan; 4]>, // (byte_range, Tone, Fill, Attrs)
    pub tab_map: SmallVec<[u16; 2]>,     // 4-space-expanded tab origins for exact copy recovery
}
```

### Guaranteed Properties (`T01`, `T21`)
1. **Width-invariant scroll & selection (`place_survives_the_width`):** `ViewportState` stores `Anchor::At(Place)` and `Selection(Place, Place)`. Resizing terminal width $W_1 \to W_2$ re-lays visible blocks at $W_2$ and resolves `Place` back to its exact new `(row, col)` without losing reading position or selection endpoints.
2. **Gutter-free logical copy (`Selection::text`, `cut_joins`):** Extracting text between `(p_start, p_end)` skips `BlockPart::Chrome` rows (`… 39 more lines · Ctrl+O`, sticky header rows `0..2`, rules), strips `gutter_cells` (`│ `, `┆ `, `▎ `, diff line numbers, `reviewer │ ` prefixes), joins `RowJoin::Cut` with `""`, `RowJoin::Space` with `" "`, and `RowJoin::Newline` with `"\n"`, and restores 4-space-expanded tabs via `tab_map`.
3. **Truthful clipboard feedback:** When an external clipboard helper (`wl-copy` / `xclip` / WSL `clip.exe`) accepts bytes via `ClipboardPort`, statusline news displays `✓ copied N lines` (`Tone::Good`); when only terminal `OSC 52` write-only sequence is emitted, it displays `✓ sent N lines` (*never claiming confirmation the terminal cannot give*).

---

## 3. Construct-Close Streaming Markdown & Pure Lexical Syntax (`Axiom H1`)

### 3.1 Construct-Close Streaming Law ([`docs/design/commands.md`](../design/commands.md))
While an assistant `Text` item is open and streaming deltas:
- **Line-streaming constructs (zero lookahead needed):** Blockquotes (`> ` $\to$ faint `▎ `) and fenced code blocks (`` ```lang `` $\to$ faint `│ ` / `┆ ` gutter + incremental `syntax` spans) lay out row by row as soon as each `\n` arrives.
- **Close-gated constructs (preventing upward reflow):**
  - Unclosed inline marks (`**bold`, `*slant`, `` `code ``, `[link](url`) render their literal ASCII characters on the active incomplete tail until their closing delimiter arrives on that logical paragraph.
  - Pipe tables (`| A | B |`) stream as raw literal lines behind the prose indent until the table closes (blank line or non-table block), at which point column widths solve once and lay out the `│` / `─┼─` Swiss grid.
- **Result:** Rows strictly above the current incomplete line **never change height or re-wrap upward** during streaming (`T01`).

### 3.2 Pure 8-Class Lexical Syntax Highlighter (`crates/haft-view/src/syntax.rs`)
- Zero-dependency `#![forbid(unsafe_code)]` table scanner (`~1,200` SLOC) emitting `(byte_start..byte_end, SynTone)` across 16 languages ([`docs/design/syntax.md`](../design/syntax.md)).
- Runs over whole target file context (`<= 1 MiB`) for `Patch` diff receipts so hunks inside multiline comments or raw strings highlight accurately, while mutating zero text bytes or cell widths.

---

## 4. Curated Swiss Grid Surfaces & Key Canon ([`docs/design/`](../design/README.md))

Every visual surface in `crates/haft-view` implements the curated specifications in [`docs/design/`](../design/README.md):
1. **2-Row Sticky Prompt Header ([`sticky.md`](../design/sticky.md)):** Governed by `haft_kernel::cell_layout::sticky::resolve` (`S1–S11`), width-tier badges (`TURN N · K above`, `PRE-CUT`, `REWOUND`), and 2-row arrival clearance in both full-screen and `Ctrl+O` pager.
2. **Frameless 3-Row × 3-Column Swiss Grid Statusline ([`statusline.md`](../design/statusline.md)):** Left (*folder/branch/`NΔ`*), Middle (*`CONFIRM`/`AUTO`/`FLOW`/`OPEN` mode + model/effort + `working`/`waiting`/`asking`/`idle` posture*), Right (*`WK`/`5H` remaining plan share + `CTX` share before cut with `▪▫` meters*), Row 3 (*live prefix-free keycap rail with `ESC` first + priority news slot*), stepping down cleanly across `200..40` columns and `< 14` rows.
3. **Monotonic Fleet & Background Task Strip ([`agents.md`](../design/agents.md), [`waiting.md`](../design/waiting.md)):** Governed by `haft_kernel::cell_layout::row::place` with active-turn monotonic column widths (`TurnWidths`), `✉ N · ` mail prefix, immediate retirement of ended children, `x` then `y` identity-pinned stop confirmation, and `Enter` in-place `AgentInspector`.
4. **Folded `PasteChip` & `@path` / Picture Composer ([`pastes.md`](../design/pastes.md), [`paths.md`](../design/paths.md), [`picture-input.md`](../design/picture-input.md)):** Multi-line pastes fold into inline `paste N · kind · K lines` chips (`TabWait` / `TabOpen` with cursor preview card and `Tab` inline unfold); `@` opens the non-blocking dirty-first path/line-slice/image picker (`T03`, `T04`).
5. **Square-Corner Filled-Tab Consent Boxes ([`approval.md`](../design/approval.md), [`modes.md`](../design/modes.md)):** Governed by `haft_kernel::surface::owner` (`T12`), opening on `[2] NO`, `TabDanger` + `Bad` crimson rail for `OUTSIDE`/`PUBLISH`, multi-tab `REVIEW`, and `ctrl+g` empty-prompt protection.
6. **Multi-Provider Overlays ([`providers.md`](../design/providers.md), [`login.md`](../design/login.md), [`effort.md`](../design/effort.md), [`usage.md`](../design/usage.md)):** Unified `/model` list + `←/→` `/effort` track slider, `/login` OAuth PKCE & masked key verifier, `/tree` (`Esc Esc`) DAG branch picker, and 3-tab `/usage` screen.

---

## 5. `/dev/tty` Synchronized ANSI Writer & Zero-Retyping `LendTty` Handoffs (`Axioms H2, H7`)

### 5.1 Explicit `/dev/tty` Binding & `42 B/word` Region Scroll
- `haft-host::tty` opens `/dev/tty` directly so `reel out -1 | haft --stdin-attachment` (`T05`) and `haft ... | stride pick` never collide with interactive rendering or keystroke reading.
- Before reading keystrokes, the `/dev/tty` reader records `t_before = clock.mono_ms()` when `poll(tty_fd, 0)` transitions from empty to readable, stamping every `KeyEvent` with a conservative lower-bound arrival timestamp `came` for `Owner` (`ScreenStamp.tla`).
- The dedicated non-blocking writer thread wraps frame updates in `DECSET 2026` synchronized-output brackets and uses `DECSTBM` scroll margins when streaming new rows at `Anchor::FollowEnd`, painting only changed rows (`~42 B/streamed word`) and reporting `Event::FrameFlushed(frame_id, t_gave)` back to the owner loop.

### 5.2 `LendTty` Zero-Retyping Handoffs to `strop` & `seam` (`T17`, `T18`)
When the operator triggers an external interactive handoff (e.g. pressing `e` on a receipt/citation to open **`strop`** at `Loc = (path, line, col)`, or running `/seam` to inspect/stage candidate hunks in **`seam`**):
1. `step` emits `Effect::LendTty(HandoffCmd)` and acquires a `#[tauten::must_finish] TtyLease`.
2. `TtyLease` leaves alternate screen, restores cooked termios & cursor visibility, spawns `strop` or `seam` inheriting `/dev/tty`, and awaits child exit.
3. `TtyLease::finish` re-enters raw alternate screen, forces a full-frame invalidate + git dirty-count refresh, and posts **`Event::Back(t_returned)`** so `Owner` resets `shown_at`/`gave_at` and activates `post_box_guard_until`—guaranteeing no keystroke pressed while leaving `strop`/`seam` can ever answer a waiting `haft` consent box!

---

## 6. Mechanical Visual Verification: Look-Plates, `FrameAuditor` & `VtLineSim` (`Axiom H6`)

### 6.1 Semantic-Token `.plate` Goldens (Zero Per-Theme Duplication)
Each canonical screen in `crates/haft-view/tests/plates/*.plate` stores **one** human-diffable semantic snapshot:
1. Exact 2D `|...|`-framed character grid.
2. Run-length encoded `Tone` / `Fill` / `Attrs` style rows (`len:tone/fill[+b+i+r]`). Any raw unmapped RGB prints `!#rrggbb` and fails immediately.

### 6.2 Universal `FrameAuditor` (6 Invariants × 4 Palettes × 6 Widths)
Every registered screen/fixture is rendered across **4 palettes** (`ObsidianGraphite`, `CottonPaper`, `Ansi16`, `NoColor`+`ASCII`) × **6 responsive widths** (`48, 60, 80, 100, 120, 140` — 24 audited frames per screen) and checked against all six mechanical invariants:
- **`INV-GRID`:** Well-formed cell widths; zero C0/C1/ESC/DEL/tab/bidi codepoints; cursor inside `(0..cols, 0..rows)`; zero `!#rrggbb`.
- **`INV-KEYCAP`:** Statusline and box key rails contain only whole `KEY verb` pairs; zero mid-word right-edge clips; `ESC` always retained down to 40 cols.
- **`INV-ALIGN`:** Right-aligned numeric columns in fleet rows and `/usage` tables share exact right-edge coordinates with `>= 2`-cell blank gutters.
- **`INV-CONTRAST`:** Integer WCAG contrast `wcag_x100(fg, actual_cell_bg) >= 450` ($\ge 4.5:1$) for every non-blank, non-`Faint` cell across both `ObsidianGraphite` and `CottonPaper` (including text over `Band`, `Focus`, `Added`, `Removed`, and `Tab*` fills!).
- **`INV-ACCENT`:** `TabOpen` / `Accent` background fills appear strictly on focused tabs/chips; `SynType` never aliases `Accent`.
- **`INV-NO-COLOR`:** Under `NoColor`, zero SGR color codes (`30..37`, `38;`, `40..47`, `48;`, `90..107`) are emitted, and paired semantic states (`▸` focused vs unfocused, `✓` vs `✗` vs `!` tabs, `+` vs `-` diff rows, `PRE-CUT` vs normal sticky bar) differ by character grid alone.

### 6.3 `VtLineSim` Incremental ANSI Equivalence
`crates/haft-host/src/ansi_diff` (`host_pure`, `effects = []`) is tested via `proptest` against an in-memory VT/ANSI state simulator (`VtLineSim` supporting `DECSTBM`, `DECSET 2026`, `CSI K/H/A/B/S/T`, SGR): for random sequences of streaming tokens, scroll jumps, overlay toggles, and resizes, incremental ANSI diff bytes applied to `VtLineSim` must equal a fresh full-frame paint **cell-for-cell and attribute-for-attribute** with zero stale ghost glyphs.
