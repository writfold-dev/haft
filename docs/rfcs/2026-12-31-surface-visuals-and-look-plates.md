# RFC 4: Ring 4 `haft-view`, Swiss Grid Visuals, `CC-MD` Streaming, Look-Plates (`FrameAuditor` `40..=300` + `VtLineSim`) & `/dev/tty` Handoffs

- **Status:** Accepted (Clean-Slate 1.0 Baseline — Pre-M1 Bootstrap)
- **Date:** 2026-12-31
- **Owner:** Tarek Nawara
- **Axioms:** `M1`, `M2`, `H1`, `H2`, `H6`, `H7`
- **Basis Tasks:** `T01`, `T03`, `T04`, `T09`, `T12`, `T17`, `T18`, `T21–T26`

---

## 1. Zero-`Scene` Pure View Projection (`crates/haft-view`, `~6.0k–8.5k` Prod SLOC Advisory Band)

In legacy `writfold`, `writfold-harness-view` (`44,826` `src/` LOC) maintained a mutable 38-field `Scene` struct synchronized via a 42-variant `View` event bus, while `Present` (`70` fields) layered 11 `Option<Modal>` fields on top.

In **`haft-view`** (`effects = []`, `#![forbid(unsafe_code)]`, never naming `haft-host`), rendering is **one pure total projection function** (with an advisory `~6.0k–8.5k` prod SLOC scale band accommodating the 16-language lexical `syntax` scanner, `CC-MD` Construct-Close Markdown, 8 `Overlay` views + `OperatorBox`, Swiss Grid chrome/composer, and 10 CLI subcommand handlers):

```rust
pub fn render(
    session: &SessionState,
    ui: &UiState,
    theme: ThemeSpec,
    size: TermSize,
    now_mono_ms: MonoMs,
) -> LaidFrame
```

- **Closed block memoization without state duplication:** Because closed `TurnNode` blocks are immutable (`Axiom H1`), an internal pure layout cache keyed strictly by `(NodeId, width, CapabilityFlags)` (never `now_mono_ms`, which affects only the single non-transcript working line!) memoizes closed `LaidBlock` slices in $O(1)$ across frames without duplicating a single field of domain state.
- **One closed `Overlay` sum type:** `ui.viewport.overlay` has type `Overlay` (`None | SlashMenu | PathPicker | Pager | AgentInspector(AgentId) | ModelEffort | TreeRewind | Usage | Login`). Impossible multi-modal states cannot be represented.
- **Urgent consent preemption:** Whenever `session.consent` holds an active `OperatorBox` and `ui.viewport.overlay` is a full-screen informational view (`Usage`, `Login`, `Pager`), `step` closes or suspends the view so an operator decision is **never** hidden behind an overlay ([`docs/design/language.md`](../design/language.md)).

---

## 2. Immutable `Block.source` UTF-8 Bytes, `Place` Round-Trip & Direct Slice Copy (`Axioms H1, H6`)

A dumb 2D `Vec<Vec<Cell>>` buffer forgets where words wrapped and which columns are decorative gutters—and reconstructing copied strings by joining visual rows (`tab_map` + `RowJoin`) breaks on escaped control bytes or mixed indentation. `haft-view` eliminates visual copy reconstruction completely:

```rust
pub struct Place {
    pub block: BlockId,
    pub part: BlockPart,     // Prompt | Prose | CodeFence | Diff | Output | Receipt | Chrome
    pub byte_offset: u32,    // Valid UTF-8 char-boundary index directly into Block.source(part)
}

pub struct LaidRow {
    pub block: BlockId,
    pub part: BlockPart,
    pub source_span: Option<Range<u32>>, // Monotonic UTF-8 byte range in Block.source(part)
    pub gutter_cells: u8,                // Non-copied left chrome ('│ ', '┆ ', '▎ ', line nos, 'child │ ')
    pub text: CompactStr,                // Allowlist-sanitized, 4-space-tab-expanded display UTF-8
    pub spans: SmallVec<[StyleSpan; 4]>, // (display_byte_range, Tone, Fill, Attrs)
}
```

### Guaranteed Mathematical Properties (`T01`, `T21`, `proofs/Layout/Place.lean`)
1. **Immutable logical source (`Block.source`):** Every non-chrome block part stores its original logical UTF-8 bytes in `Block.source(part)` (with raw `\t` tabs, raw `\n` newlines, and unescaped text intact).
2. **Exact `Place` round-trip (`place_roundtrip`):** `ViewportState` stores `Anchor::At(Place)` and `Selection(Place, Place)`. For every width $W \in [40, 300]$ and every valid UTF-8 char-boundary `Place` $p$ (`part != BlockPart::Chrome`), mapping $p$ to visual cells and back satisfies:
   $$\mathsf{resolve}_W(\mathsf{laid}_W,\ \mathsf{locate}_W(\mathsf{laid}_W, p)) == \text{Some}(p)$$
3. **Width-independent direct source-slice copy (`Selection::text`, `copy_width_independent`):** Extracting text between `(p_start, p_end)` orders the endpoints and **slices `Block.source(part)` directly** (`&source[lo..hi]`, joining distinct blocks/parts with `"\n"` and skipping `BlockPart::Chrome`). Therefore:
   $$\mathsf{copy}_{W_1}(p_1, p_2) == \mathsf{copy}_{W_2}(p_1, p_2)$$
   for all widths $W_1, W_2 \in [40, 300]$—structurally excluding `│ `, `┆ `, `▎ `, diff line numbers, `reviewer │ ` prefixes, `… 39 more lines · Ctrl+O` fold rows, soft-wrap newlines, 4-space tab expansion, and `\xHH` visual escapes!
4. **Truthful clipboard feedback:** External clipboard helper acceptance (`wl-copy` / `xclip` / WSL `clip.exe`) displays `✓ copied N lines` (`Tone::Good`); write-only `OSC 52` emission displays `✓ sent N lines`.

---

## 3. Formal Construct-Close Markdown Dialect (`CC-MD`) & Pure Lexical Syntax (`Axiom H1`)

### 3.1 Formal `CC-MD` Dialect & Stream-Equals-Batch Law ([`docs/design/commands.md`](../design/commands.md))
Unrestricted CommonMark contains **retroactive constructs** (setext `===`/`---` heading underlines and `[label]: url` reference link definitions) that rewrite earlier paragraphs dozens of lines after they were laid out. `haft` defines **Construct-Close Markdown (`CC-MD`)** with an explicit non-retroactive grammar:
- **Permanently excluded retroactive constructs:**
  - **No setext heading underlines:** `===` or `---` below a paragraph line never promotes the previous line into a heading (only ATX prefix headings `# `, `## `, `### ` closed by `\n` are headings; standalone `---` after a blank line is a horizontal rule).
  - **No reference-style link definitions:** `[label]: https://...` lines render literally and never retroactively rewrite earlier `[text][label]` spans (only inline `[text](url)` links exist).
  - **No retroactive HTML block closures or lazy blockquote continuations:** Every blockquote row begins explicitly with `>`.
- **Line-streaming constructs (commit immediately on `\n`):** ATX `#`..`###` headings, bullet/numbered list lines, explicit `> ` blockquotes (`▎ `), and `` ```lang `` fenced code blocks (`│ ` / `┆ ` + incremental `syntax` spans).
- **Close-gated constructs (zero upward reflow above construct start):**
  - Inline spans (`**bold**`, `*slant*`, `` `code` ``, `[text](url)`) are scoped strictly to one logical paragraph line and render literal ASCII delimiters on the active incomplete tail until closed.
  - Pipe tables (`| A | B |`) buffer as literal indented lines inside the open table construct (up to a 64-row cap) until terminated by a blank or non-table line, solving column widths once on close without mutating any committed row above the table!
- **Stream-Equals-Batch Layout Law (`stream_equals_batch_on_close`):** For every UTF-8 string $M$, width $W \in [40, 300]$, capabilities $C$, and arbitrary chunk split $M = c_1 \mathbin{+\!\!+} \dots \mathbin{+\!\!+} c_k$:
  $$\mathsf{finish}(\mathsf{fold\_chunks}(\mathsf{Layouter}::\text{new}(W, C),\ [c_1, \dots, c_k])) == \mathsf{layout\_closed}(M, W, C)$$
  guaranteeing live streamed turns and resumed sessions lay out identically cell-for-cell!

### 3.2 Pure 8-Class Lexical Syntax Highlighter (`crates/haft-view/src/syntax.rs`)
- Zero-dependency `#![forbid(unsafe_code)]` table scanner (`~1,200` SLOC) emitting `(byte_start..byte_end, SynTone)` across 16 languages ([`docs/design/syntax.md`](../design/syntax.md)) over whole-file diff context (`<= 1 MiB`), mutating zero text bytes, cell widths, or `Block.source` offsets.

---

## 4. Curated Swiss Grid Surfaces & Prefix-Free `KeyCanon` ([`docs/design/`](../design/README.md))

Every visual surface in `crates/haft-view` implements the curated specifications in [`docs/design/`](../design/README.md):
1. **2-Row Sticky Prompt Header ([`sticky.md`](../design/sticky.md)):** Governed by `haft_kernel::cell_layout::sticky::resolve` (`S1–S11`), width-tier badges (`TURN N · K above`, `PRE-CUT`, `REWOUND`), and 2-row arrival clearance.
2. **Frameless 3-Row × 3-Column Swiss Grid Statusline ([`statusline.md`](../design/statusline.md)):** Left (*folder/branch/`NΔ`*), Middle (*`CONFIRM`/`AUTO`/`FLOW`/`OPEN` mode + model/effort*), Right (*`WK`/`5H` remaining plan share + `CTX` share before cut with `▪▫` meters*), Row 3 (*live prefix-free keycap rail with `ESC` first + priority news slot*), stepping down deterministically across `200..40` columns and `< 14` rows.
3. **Monotonic Fleet & Background Task Strip ([`agents.md`](../design/agents.md), [`waiting.md`](../design/waiting.md)):** Governed by `haft_kernel::cell_layout::row::place` with active-turn monotonic column widths (`TurnWidths`), `✉ N · ` mail prefix, immediate retirement of ended children, `x` then `y` identity-pinned stop confirmation, and `Enter` in-place `AgentInspector`.
4. **Folded `PasteChip` & `@path` / Picture Composer ([`pastes.md`](../design/pastes.md), [`paths.md`](../design/paths.md), [`picture-input.md`](../design/picture-input.md)):** Multi-line pastes fold into `paste N · kind · K lines` chips (`TabWait` / `TabOpen` with cursor preview card and `Tab` inline unfold); `@` opens the non-blocking dirty-first path/line-slice/image picker (`T03`, `T04`).
5. **Square-Corner Filled-Tab Consent Boxes ([`approval.md`](../design/approval.md), [`modes.md`](../design/modes.md)):** Governed by `haft_kernel::surface::owner` (`T12`), opening on `[2] NO`, `TabDanger` + `Bad` crimson rail for `OUTSIDE`/`PUBLISH`, multi-tab `REVIEW`, and `ctrl+g` non-empty draft protection.
6. **Multi-Provider Overlays & Prefix-Free `Alt+T` `/tree` ([`providers.md`](../design/providers.md), [`login.md`](../design/login.md), [`effort.md`](../design/effort.md), [`usage.md`](../design/usage.md)):** Unified `/model` list + `←/→` `/effort` track slider, `/login` OAuth PKCE & masked key verifier, 3-tab `/usage` screen, and **`Alt+T` / `/tree`** DAG branch/rewind picker.
   - **`KeyCanon` Resolution Note (`T23: keycanon_prefix_free`):** Earlier Writfold visual mockups (`docs/design/src/*.txt`) displayed `esc esc rewind`. Because `[Esc]` is a prefix of `[Esc, Esc]`, a double-`Esc` chord either violates prefix-freeness or forces a timeout lag on every `Esc` interrupt. In `haft` 1.0, **`Key::Esc` is strictly a 1-key (`len == 1`) binding in every posture with zero timeout**, and the `/tree` rewind/branch switcher binds to **`Alt+T`** (and `/tree` in the slash menu).

---

## 5. `/dev/tty` Causal `t_last_empty` Reader, Synchronized Writer & `LendTty` Handoffs (`Axioms H2, H7`)

### 5.1 Explicit `/dev/tty` Binding, Causal Lower-Bound `t_last_empty` & `AH6` Display Bound
- `haft-host::tty` opens `/dev/tty` directly so `reel out -1 | haft --stdin-attachment` (`T05`) and `haft ... | stride pick` never collide with interactive rendering or keystroke reading.
- **Sound Lower-Bound Timestamp `t_last_empty` (Fixing Post-Wake Upper-Bound Bias):**
  - Stamping a keystroke when `poll` *returns readable* records an upper bound (which could exceed `t_gave` if the reader woke late after an earlier key press!). Instead, `haft-host::tty` maintains **`t_last_empty: MonoMs`**:
  - Immediately **before** each non-blocking `poll(tty_fd, 0)` probe, the reader samples `t_probe = clock.mono_ms()`. Whenever `poll(tty_fd, 0) == 0` (the kernel TTY input queue was provably empty at an instant $\ge t_{\text{probe}}$, `AH1`), it sets `t_last_empty := t_probe`.
  - When the writer thread finishes flushing a frame focusing a new `OperatorBox(b)` (`t_gave = clock.mono_ms()`), an immediate `poll(tty_fd, 0)` probe ensures any bytes already sitting in the kernel queue retain the pre-flush `t_last_empty < t_gave`, while subsequent keys arriving after an empty check carry `t_last_empty <= t_phys`.
  - Combining `Owner`'s proved bidirectional law **`consent_accept_iff`** (`t_last_empty >= t_gave + δ(b)` where `δ(b) = δ_disp + δ_settle(b)`, `δ_disp = 50 ms`) with Host Assumption **`AH6`** (`t_glass <= t_gave + δ_disp`) guarantees `t_glass + δ_settle(b) <= t_phys` (`ScreenStamp.tla`).
- **Synchronized `~42 B/word` Region Scroll:** The writer thread wraps updates in `DECSET 2026` brackets and uses `DECSTBM` scroll margins at `Anchor::FollowEnd`, posting `Event::FrameWrote { frame_id, t_gave }` back to the owner loop.

### 5.2 `LendTty` Zero-Retyping Handoffs to `strop` & `seam` (`T17`, `T18`)
1. `step` emits `Effect::LendTty(HandoffCmd)` and acquires `#[tauten::must_finish] TtyLease`.
2. `TtyLease` leaves alternate screen, restores cooked termios & cursor visibility, spawns `strop` (at `collet.loc.v1` `(path, line, col)`) or `seam` (on `UnifiedPatch`) inheriting `/dev/tty`, and awaits child exit.
3. `TtyLease::finish` re-enters raw alternate screen, probes `poll(tty_fd, 0)` after draining stray return bytes, refreshes git dirty counts, and posts **`Event::TtyReturned { t_returned, dirty_count }`**—resetting `shown_at`/`gave_at` and arming `post_box_guard_until` (`T21`) so no key pressed while exiting `strop`/`seam` can ever answer a waiting `haft` consent box.

---

## 6. Mechanical Visual Verification: Look-Plates, `FrameAuditor` (`40..=300`) & `VtLineSim` (`Axiom H6`)

### 6.1 Semantic-Token `.plate` Goldens (Zero Per-Theme Duplication)
Each canonical screen in `crates/haft-view/tests/plates/*.plate` stores **one** human-diffable semantic snapshot (2D `|...|` character grid + RLE `len:tone/fill[+b+i+r]` rows; any unmapped RGB prints `!#rrggbb` and fails immediately).

### 6.2 Exhaustive `FrameAuditor` (6 Invariants × 4 Palettes × All 261 Widths `40..=300`)
Because pure `haft_view::render` executes in sub-millisecond time, `FrameAuditor` sweeps every registered screen across **4 palettes** (`ObsidianGraphite`, `CottonPaper`, `Ansi16`, `NoColor`+`ASCII`) × **every integer width `40..=300`** (`4 × 261 = 1,044` audited frames per screen, catching every tier-boundary column such as `40`, `47`, `59`, `60`, `79`, `80`, `95`, `96`, `116`, `117`, `199`, `200`, `300`!):
- **`INV-GRID`:** Valid cell widths (`AH4`); zero C0/C1/ESC/DEL/tab/bidi/Tag codepoints (allowlist verified); cursor in `(0..cols, 0..rows)`; zero `!#rrggbb`.
- **`INV-KEYCAP`:** Statusline and box key rails contain only whole `KEY verb` pairs; zero mid-word right-edge clips; 1-key `ESC` always retained down to 40 cols.
- **`INV-ALIGN`:** Right-aligned numeric columns in fleet rows and `/usage` tables share exact right-edge coordinates with `>= 2`-cell blank gutters.
- **`INV-CONTRAST`:** Integer WCAG contrast `wcag_x100(fg, actual_cell_bg) >= 450` ($\ge 4.5:1$) for every non-blank, non-`Faint` cell across both `ObsidianGraphite` and `CottonPaper` (including text over `Band`, `Focus`, `Added`, `Removed`, and `Tab*` fills).
- **`INV-ACCENT`:** `TabOpen` / `Accent` background fills appear strictly on focused tabs/chips; `SynType` never aliases `Accent`.
- **`INV-NO-COLOR`:** Zero SGR color codes under `NoColor`; paired semantic states (`▸` focus, `✓`/`✗`/`!` tabs, `+`/`-` diff rows, `PRE-CUT` vs normal sticky bar) differ by character grid alone.

### 6.3 `VtLineSim` Incremental ANSI Equivalence
`crates/haft-host/src/ansi_diff` (`host_pure`, `effects = []`) is tested via 10,000 `proptest` sequences against `VtLineSim` (`DECSTBM`, `DECSET 2026`, `CSI K/H/A/B/S/T`, SGR): incremental ANSI diff bytes must equal a fresh full-frame paint **cell-for-cell and attribute-for-attribute** with zero ghost glyphs.
