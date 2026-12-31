# Haft Visual Design Language

The operational and visual laws every `haft` terminal frame obeys, paired with the physical reason behind each rule. The formal mathematical contracts live in [RFC 1 (`2026-12-31-model-and-completeness-basis.md`)](../rfcs/2026-12-31-model-and-completeness-basis.md) and [RFC 4 (`2026-12-31-surface-visuals-and-look-plates.md`)](../rfcs/2026-12-31-surface-visuals-and-look-plates.md); where prose here and an RFC differ, the RFC wins.

Priorities, in strict order:
1. **The screen is deterministic, truthful, and jitter-free (`H1`, `H2`, `H4`).**
2. **Every glyph, column, and tone obeys the Crisp Swiss Grid (`H6`).**
3. **Keystroke-to-paint executes in `< 1 ms` median (`p99 < 2 ms`) with `0` wakeups/sec at idle (`H2`).**

---

## 1. Say Only What the Harness Actually Knows (`H1`, `H4`)

- **One line moves, and it is not in the transcript.** While a turn runs, a single working line stands directly above the prompt: `✢ Thinking… (1m 20s · ↓ 30.6k tokens)`. Token counts are **strictly provider-reported**, never local BPE estimates. Nothing inside the transcript ever ticks; durations on closed tool receipts (`3.4 s`) come solely from recorded completion outcomes.
- **What the operator typed is always in sight.** Mid-turn steering messages parked while the model streams stand dimmed directly above the prompt until consumed by the next provider request—and return losslessly to the prompt editor on `TakeBack` if unsent (`H5`).
- **Live footer hints only (`KeyCanon`).** The keycap rail on row 3 of the statusline is derived directly from the active posture's live binding table: a key hint is shown iff pressing that key acts right now.
- **Unknown is omitted, never `0` or `n/a`.** Any token count, cache share, or rate-limit window not reported by the provider is omitted cleanly.

---

## 2. The Frame & Monotonic Streaming (`H1`)

Top to bottom:
1. Optional **2-row sticky prompt header** (when scrolled below an active turn's prompt at `viewport >= 8`).
2. **Closed transcript blocks** (immutable once `open: true -> false`).
3. **The single open block** (streaming prose/code or a running tool batch's 4-row tail).
4. **The prompt composer** between two full-width hairline rules (replaced in place by an `OperatorBox` when consent is focused).
5. **Frameless 3-row × 3-column Swiss Grid statusline** (*where I am · how it runs · what is left*).
6. **Monotonic fleet & background task table** (present only while child agents or tasks are active—never a lone `main` row).

### Core Frame Invariants
- **Closed blocks never change.** Only the open block, working line, composer, statusline, and active fleet rows repaint. In inline mode (`[screen] mode = "inline"`), closed blocks flush to terminal scrollback once.
- **Zero vertical shift below the pointer.** Nothing below the prompt changes height for passing notices; news multiplexes into the dedicated right-hand news slot on statusline row 3.
- **2-row sticky prompt bar (`Cells.Sticky`, `S1–S11`, [sticky.md](sticky.md)):** In full-screen mode and the `Ctrl+O` pager, once a prompt block scrolls strictly above `top`, row 0 pins its first line on `Fill::Band` behind `Tone::Accent` `❯ ` with a right-aligned width-tier badge (`TURN N · K above` at `>= 100`, `TN · K above` at `80–99`, `TN · +K` at `60–79`, `TN` below `60`; `PRE-CUT` / `REWOUND` in `Tone::Warn`), and row 1 draws a faint `─` hairline. Fixed-coordinate projection keeps every body row `r` at screen row `r - top` with **zero row jitter**, and 2-row arrival clearance yields (`sticky_rows = 0`) whenever the next prompt begins within `[top, top + 2)`.
- **Logical `Place` across resizes & gutter-free `Block.source` copy ([select.md](select.md)):** Scroll anchors and active selections are stored as `Place = (BlockId, Part, ByteOffset)` indexing immutable UTF-8 source bytes of `Block.source(part)`. Resizing terminal width re-wraps rows while preserving `resolve_W(locate_W(p)) == Some(p)`. Drag-selection renders reversed (`SGR 7`) so it reads on every fill and under `NO_COLOR`, and `Selection::text` slices `Block.source` directly (`copy_W1 == copy_W2`)—copying exact logical source lines and raw `\t` tabs without `│`/`┆` gutters, line numbers, child prefixes, or soft-wrap breaks.

---

## 3. Monotonic Fleet & Background Task Table (`Cells.Row`, [agents.md](agents.md), [waiting.md](waiting.md))

- **Left-to-right column alignment:** `glyph · name · [model] · state/call · [reqs] · time · tokens`. Numbers right-align in dedicated columns down every row (`INV-ALIGN`).
- **Widths only grow during an active turn (`w_t <= w_{t+1}`).** Column widths are computed monotonically across all agents seen in the current turn so rows never jump horizontally as children spawn, stream, or retire; widths reset only when `main`'s turn ends or the terminal resizes.
- **Active-only strip:** Ended or stopped children retire from the live strip immediately, leaving their durable `Agent(...)` cost receipt in the transcript and their full history inspectable via `/agents` or `AgentInspector`.
- **Mail flag precedes words:** Queued operator/parent mail renders as `✉ 1 · ` *before* the activity phrase so right-edge truncation never clips pending mail indicators.

---

## 4. Tool Calls, Running Tails, Receipts & External Hook Refusals (`H5`, `H6`)

- **4-primitive heads (`● Read(...)`, `● Patch(...)`, `● Exec(...)`, `● Agent(...)`):** Tool name in `Strong`, arguments plain, trailing context `Dim`. Glyph states: `Amber` running, `Good` returned, `Bad` failed or refused, `Host` (`◆`) for harness-originated actions (`Instructions`, `Attached`, `Packet`, `Journal`).
- **Fixed head height:** Commands show at most 2 rows of their first line; multi-line commands add one non-copied dim fold row (`… 39 more lines · Ctrl+O`) whether running, finished, or refused.
- **Sanitized untrusted text (`INV-GRID`):** Every external string from model streams, files, argv, or child pipes passes through `haft_kernel::surface::sanitize_display` (positive printable Unicode allowlist) before width measurement or layout—escaping C0/C1/ESC/DEL, all bidi marks/isolates (`LRM`, `RLM`, `\u{202e}`), and invisible Tag characters (`U+E0000..=U+E007F`) as visible `\xHH` / `\u{HHHH}` while keeping raw bytes intact in `Block.source` and journal blobs.
- **4-row running output tail:** Running `Exec` calls display at most their latest 4 lines behind a quiet faint `│` rail (`│ … N earlier lines` above), eliminating `⎿` gutter stutter and bounding open-block height.
- **Truthful single-line closing receipt:** Leads with what happened (`exit 0 · 1.8 s`, `exit 101` in `Bad`, `patched · L43-L44`, `complete · L1-L120`, `partial · L90-L95 · 178 lines left`, `picture · PNG 1280×800 · 212 KiB`, `stopped by you`).
- **Diff rows:** `Patch` receipts show changed lines on `Fill::Removed` (`-`) and `Fill::Added` (`+`) with line numbers and explicit `+`/`-` signs—never color alone.
- **Silence on pass; structured 4-part refusal on external `tally hook` deny:** Passing pre-tool checks print nothing. When an external `tally hook` refuses a call, the call never runs and renders four unfolded parts in fixed order: (1) `✗` what was refused & rule ID (`Bad`), (2) owed obligation / reason (`Plain`), (3) rule source (`Dim`), (4) actionable `next:` line (`Warn`).

---

## 5. Frame-Stamped Operator Consent Boxes (`Owner.lean`, [approval.md](approval.md))

When an agent requires permission (`OUTSIDE`, `NETWORK`, `FOLDER`) or asks an explicit question, an `OperatorBox` replaces the prompt in place (preserving `Draft` untouched):

- **Square Swiss corners, open on the right:** `┌─ [filled tabs]`, `│  rows`, `├────`, `└─ live keys`. High-blast-radius requests (`OUTSIDE`, `PUBLISH`) paint their active tab in `TabDanger` and their upper-left rail in `Bad` crimson.
- **Default-safe focus:** Every permission box opens focused on `[2] NO`. Pressing `Enter` blindly never widens authority. Wider session/folder grants are separate unchecked `[ ]` checkboxes sent only alongside `YES`.
- **Proved anti-typeahead & bounce immunity (`H2`):**
  - If the operator was typing in a non-empty prompt draft, the box **waits** (`ctrl+g to answer`) and never steals keystrokes.
  - Even over an empty prompt, `Owner` rejects any keystroke unless `t_last_empty >= t_gave + δ(b)`—where `t_last_empty` is sampled *before* the last empty `poll(tty_fd, 0) == 0` check and `δ(b) = δ_disp + δ_settle(b)` accounts for display presentation lag (`AH6`) plus a 1,000 ms empty-prompt settle (300 ms on manual tab switch)—and drops accidental post-box `Enter` bounces while letting letters reach the restored prompt immediately (`consent_accept_iff`, `post_box_enter_dropped_chars_pass`).

---

## 6. Construct-Close Streaming Markdown & Pure Lexical Syntax (`H1`, [commands.md](commands.md), [syntax.md](syntax.md))

- **Construct-Close (`CC-MD`) rule:** `CC-MD` explicitly excludes retroactive CommonMark constructs (setext `===`/`---` heading underlines and `[label]: url` reference link definitions). While an assistant turn streams, inline spans (`**bold**`, `*slant*`, `` `code` ``, `[text](url)`) and pipe tables render their literal ASCII marks until closed; ATX `#`..`###` headings, list lines, `> ` quotes (`▎ `), and fenced code blocks (`│ ` / `┆ `) commit row by row on `\n`. Committed rows strictly above the active open construct **never mutate or re-wrap vertically**, and closing an open streamed block matches batch layout identically (`stream_equals_batch_on_close`).
- **Pure lexical syntax highlighting ([syntax.md](syntax.md)):** Fenced code blocks with a known language and `Patch` diff rows run through a zero-dependency pure table lexer assigning 8 `Syn*` semantic tokens—changing **zero** characters, widths, wraps, or copied bytes.
- **`NO_COLOR` honesty:** When SGR attributes/colors are disabled (`NO_COLOR` or dumb TERM), literal Markdown marks (`##`, `**`, `*`, `` ` ``) remain visible so emphasis and headings are never silently erased.

---

## 7. Responsive Widths (`200..40` cols) & `HAFT_ASCII=1` (`H6`)

- **Transcript wraps; chrome never wraps.** Statusline columns step down deterministically by terminal width alone (`>= 117` full 3-col + `▪▫` meters; `96–116` 3-col without meters; `80–95` compact mode column; `60–79` 2-col; `40–59` 1-col + news slot; `< 14` rows single-line chrome). Full table in [statusline.md](statusline.md).
- **Whole-keycap degradation (`INV-KEYCAP`):** Key hints drop whole chord+verb pairs from lowest priority up—never clipping a keycap or verb mid-word, and never dropping `ESC`.
- **1:1 ASCII glyph map (`HAFT_ASCII=1` or non-UTF-8 locale):** Every multi-byte glyph maps 1-cell-for-1-cell to printable ASCII (`●` $\to$ `*`, `○` $\to$ `o`, `✗` $\to$ `x`, `✓` $\to$ `v`, `❯`/`▸` $\to$ `>`, `⎿` $\to$ `|`, `│`/`┆` $\to$ `|`/`:`, `┌└├─┼` $\to$ `++-`, `▪▫` $\to$ `#.`, `▎` $\to$ `>`), preserving exact column coordinates.
