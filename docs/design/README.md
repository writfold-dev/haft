# Haft Visual Design & Look-Plate Reference

This directory specifies **what `haft` looks like on `/dev/tty`**, cell for cell, tone for tone, across dark (**Obsidian Graphite** `#131417`), light (**Cotton Paper** `#FAFAFB`), ANSI-16, and `NO_COLOR` / ASCII (`HAFT_ASCII=1`) terminals.

Every screen in this directory was curated directly from the highest-craft surfaces of `writfold-agent`—**stripped 100% clean** of legacy KB, `/show-plan`, `/goal`, `/reports`, in-process `Commit`, and rejected layout drafts—so implementation agents building `crates/haft-view` match the exact Swiss Grid visual bar while keeping Ring 4 compact (`~6.0k–8.5k` prod SLOC advisory scale band).

## Governing Rules Before Touching Any Row, Glyph, Tone, or Key

1. **Read the authoritative contract first:** [RFC 4 (`2026-12-31-surface-visuals-and-look-plates.md`)](../rfcs/2026-12-31-surface-visuals-and-look-plates.md) fixes the formal projection signature `render(&SessionState, &UiState, ThemeSpec, TermSize, MonoMs) -> LaidFrame`, the prefix-free `Alt+T` `/tree` binding (superseding historical `esc esc rewind` hints captured in legacy Writfold `src/*.txt` frames so `Key::Esc` stays strictly 1-key prefix-free!), the semantic `.plate` golden format, and the 6 `FrameAuditor` invariants (`INV-GRID`, `INV-KEYCAP`, `INV-ALIGN`, `INV-CONTRAST >= 4.5:1`, `INV-ACCENT`, `INV-NO-COLOR`).
2. **Closed semantic palette:** Check every change against [language.md](language.md) and use **only** semantic roles from [palette.md](palette.md) and [syntax.md](syntax.md). Zero raw `#rrggbb` literals outside the palette table; adding a new tone requires owner sign-off and an RFC amendment (Iron Law 1).
3. **Deterministic SVG regeneration:** Every frame in `screens/`, `commands/`, `statusline/`, `sticky/`, `agents/`, `approval/`, `modes/`, `pastes/`, `paths/`, `picture-input/`, `providers/`, `login/`, `effort/`, `usage/`, `waiting/`, and `select/` is generated deterministically from `src/*.txt` using Python's standard library alone:
   ```sh
   python3 docs/design/render.py          # regenerate all SVGs and Markdown galleries
   python3 docs/design/render.py --check  # CI gate: exit 1 on any drift or width overflow
   ```
4. **Executable Look-Plates (`.plate`) in M4:** During M4 (`crates/haft-view/tests/look_plates.rs`), each reference screen below becomes a single semantic-token `.plate` golden (2D character grid + semantic token RLE, never duplicated per theme) swept automatically across **4 palettes × all 261 integer widths (`40..=300`)** by `FrameAuditor`.

---

## Curated Visual Specification Index

| Specification | Exact Surface Owned in `haft-view` | Axioms & Basis Tasks |
| :--- | :--- | :--- |
| **[language.md](language.md)** | Master visual laws: layout order, *"closed blocks never change; one line moves"*, Construct-Close Markdown, 4-row running call tail, receipts, refusals, square-corner filled-tab consent boxes, width degradation (`200..40` cols), prefix-free Key Canon | `H1`, `H2`, `H5`, `H6` |
| **[palette.md](palette.md)** | Closed Swiss Grid semantic `Tone` (30 tones) & `Fill` (11 row/tab fills) tables across **Obsidian Graphite** (`#131417`), **Cotton Paper** (`#FAFAFB`, $\ge 4.5:1$ WCAG on white), ANSI-16, and `NO_COLOR`/ASCII | `H6` (`INV-CONTRAST`, `INV-ACCENT`, `INV-NO-COLOR`) |
| **[syntax.md](syntax.md)** | Pure zero-dependency 8-class lexical code highlighter (`SynComment`, `SynKeyword`, `SynFunction`, `SynVariable`, `SynString`, `SynNumber`, `SynType`, `SynText`) across Dark, ANSI-16, and Cotton Paper Light | `H1`, `H6` |
| **[screens.md](screens.md)** | Core session lifecycle: clean opening, streaming turn, 4-primitive tool calls (`read`/`patch`/`exec`/`agent`), external `tally hook` pre-tool refusal, permission & ask boxes, rewind, prompt recall, fleet subagents, mail, child stop, `Ctrl+O` pager, `Uncertain` crash recovery, 60-col, `NO_COLOR`/ASCII | `H1–H6`, `T01`, `T02`, `T08`, `T11`, `T12`, `T15` |
| **[commands.md](commands.md)** | Slash menu under prompt (`/help`, `/status`, `/model`, `/resume`, `/tree`, `/compact`), `AGENTS.md` start receipt, compaction `Cut(κ)` summary, and **Construct-Close streaming Markdown** at 80/60 cols & `NO_COLOR`/ASCII | `H1`, `H3`, `T01`, `T08`, `T10` |
| **[statusline.md](statusline.md)** | Frameless 3-row × 3-column Swiss Grid footer (*where I am · how it runs · what is left*), `WK`/`CTX` `▪▫` meters, responsive column give-way (`200..40` cols & `< 14` rows), live keycap rail (`ESC` first), and Cotton Paper light plates ([`statusline/overview.svg`](statusline/overview.svg)) | `H1`, `H4`, `H6` (`INV-KEYCAP`, `INV-ALIGN`), `T06`, `T07` |
| **[sticky.md](sticky.md)** | 2-row pinned prompt header (`bodyStart = top + stickyRows`) in full-screen & `Ctrl+O` pager, 2-row arrival clearance (`S1–S11`), width-tier badges (`TURN N · K above`), `PRE-CUT` / `REWOUND` badges, and ASCII fallback | `H1`, `H3`, `T01`, `T08`, `T10` |
| **[agents.md](agents.md)** | Monotonic subagent fleet rows below the statusline: right-aligned `(reqs, time, tokens)` columns (`widths only grow during a turn`), immediate retirement of ended children, folded summary row, 60-col, ASCII, opened agent breadcrumb, and spawn receipt | `H1`, `H5`, `H6`, `T11` |
| **[approval.md](approval.md)** | Square-corner Swiss Grid operator consent boxes: filled tabs (`TabOpen`, `TabDanger`, `TabWait`, `TabYes`, `TabNo`), default-on-`No`, 1,000 ms / 300 ms frame-stamped anti-typeahead wait (`ctrl+g`), multi-request `Review` tab, paged long commands, 60-col, `NO_COLOR`/ASCII | `H2`, `H5`, `H6`, `T12` |
| **[modes.md](modes.md)** | Approval posture modes (`CONFIRM`, `AUTO`, `FLOW`, `OPEN`) on the statusline, `Shift+Tab` cycling, `/mode` attribution, work folders, and `ModeOpen` warning ground across 120/80/60 cols & light terminal ([`modes/overview.svg`](modes/overview.svg)) | `H2`, `H5`, `H6`, `T12` |
| **[pastes.md](pastes.md)** | Folded inline paste chips (`paste 1 · log · 180 lines` on `TabWait` / `TabOpen`), cursor preview card, `Tab` inline unfold & edit, multi-paste, control/bidi sanitization, size refusal, 60/40 cols & ASCII ([`pastes/onepage.svg`](pastes/onepage.svg)) | `H1`, `H6`, `T03` |
| **[paths.md](paths.md)** | `@path:L1-L2` file & folder picker under prompt, dirty-first ranking, narrowing without disk blocking, `◆ Attached(...)` host receipt, queued mid-turn steer, 60/80/120 cols & ASCII ([`paths/onepage.svg`](paths/onepage.svg)) | `H1`, `H2`, `H5`, `T04`, `T17` |
| **[picture-input.md](picture-input.md)** | Multimodal `@shot.png` image attachment receipts (`picture · PNG 1280×800 · 212 KiB · sha256`), digest updates on re-read, stripped-on-unsupported-model notice, dark & Cotton Paper light ([`picture-input/overview.svg`](picture-input/overview.svg)) | `H4`, `H6`, `T04` |
| **[providers.md](providers.md)** | Multi-provider UX across OpenAI/Astra, Anthropic, Gemini, and OpenAI-compatible endpoints: `/login`, unified `/model` + effort row, `/usage` remaining-window meters, multi-provider subagent table, 80/60 cols & ASCII ([`providers/story.svg`](providers/story.svg)) | `H4`, `H6`, `T06`, `T07`, `T11` |
| **[login.md](login.md)** | Full-screen `/login` & `/logout` overlay: OAuth PKCE browser sign-in, masked API-key paste, zero-cost model-list verification, `401`/`403`/timeout outcomes, `0600` credential store, 80/60 cols & ASCII | `M2`, `H4`, `H6`, `T06` |
| **[effort.md](effort.md)** | `/effort` track slider (`●` active vs `▼` cursor, `default` left of divider), integrated `/model` + `←/→` effort selection, 3-to-7 stop scaling down to 60 cols & ASCII ([`effort/overview.svg`](effort/overview.svg)) | `H4`, `H6`, `T06` |
| **[usage.md](usage.md)** | Full-screen `/usage` (`Overview`, `Session`, `Models` tabs): provider-reported remaining quota meters (`38% left`), 4-step amber/bar/digit activity calendar, per-agent & per-model token/cache tables, `< 96`-col single-column reflow & ASCII | `H4`, `H6`, `T07`, `T23` |
| **[waiting.md](waiting.md)** | Turn/background posture word (`working`, `waiting`, `asking`, `idle`) + unified subagent & background-task table under the statusline across 80/60/40 cols & ASCII ([`waiting/onepage.svg`](waiting/onepage.svg)) | `H1`, `H2`, `H5`, `T11` |
| **[select.md](select.md)** | Reversed-attribute drag selection, logical `Selection::text` (`cut_joins`) gutter-free copy across soft wraps, `✓ copied` (program) vs `✓ sent` (OSC-52) feedback, `Ctrl+O` pager selection & `NO_COLOR` | `H1`, `H6`, `T21` |

---

## Explicitly Excluded Legacy Mockups

To prevent architectural relapse into the 273k-LOC `writfold` monolith, the following legacy Writfold pages are **permanently excluded** from `haft`:

- **`show-plan` & `goal`:** Run governance, step plans, and obligation gates belong to **[`tally`](https://github.com/writfold-dev/tally)** (`tally run`, `tally packet`, `tally gate`, `tally seal`).
- **`Commit(...)` & `/diff` built-in viewers:** Interactive diff inspection and hunk staging hand off `/dev/tty` directly to **`seam`** (`LendTty`), and verified commit promotion runs via **`tally seal`** or `git`.
- **`/reports` & `install` & `history`:** In-harness bug-report trackers, bespoke TUI installers, and superseded 2025 layout drafts are permanently retired.
