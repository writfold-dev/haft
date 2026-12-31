# Sticky prompt bar

While scrolling a long multi-turn transcript in full-screen mode or the `Ctrl+O` output pager, a 2-row sticky header pins the active turn's prompt to screen rows `0..2` once its prompt block has scrolled strictly above the viewport ([RFC](../rfcs/2026-12-31-surface-visuals-and-look-plates.md), #1907, #1908). Zero new tones or fills: `Fill::Band`, `Tone::Accent` `❯`, `Tone::Strong` / `Tone::Dim` text, `Tone::Host` `@paths`, `Tone::Warn` state badges, and a full-width `Tone::Faint` hairline rule. Fixed-coordinate projection keeps every transcript row `r` at screen row `r - top` with zero scroll jitter; all-or-nothing 2-row clearance yields whenever the next prompt arrives within `[top, top + 2)`.

Generated deterministically by [`render.py`](render.py) from [`src/sticky.txt`](src/sticky.txt); do not edit SVGs by hand.

| Screen | Spec Status |
|---|---|
| [Active turn pinned at 100 columns](#pinned-100) | target (1.0) |
| [Multi-line prompt with right-edge truncation](#multiline-trunc) | target (1.0) |
| [Compaction (`PRE-CUT`) and rewind (`REWOUND`) states](#pre-cut-and-rewound) | target (1.0) |
| [All-or-nothing 2-row clearance when next prompt arrives](#arrival-clearance) | target (1.0) |
| [Deterministic badge width tiers (80, 60, and 48 columns)](#width-tiers) | target (1.0) |
| [Output pager (`Ctrl+O`) and ASCII / `NO_COLOR` fallback](#pager-and-ascii) | target (1.0) |

<a id="pinned-100"></a>
## Active turn pinned at 100 columns

**Target (1.0).** Sticky prompt bar in full screen: #1908.

The pinned turn's first line sits on `Fill::Band` with an accent `❯` lead (distinguishing pinned chrome from an in-flow sent prompt's dim `❯`), preserving `@path` highlights in `Tone::Host`, a right-aligned Swiss micro-badge (`TURN N · K above`) with a 1-cell right margin, and a full-width faint `─` hairline rule on row 1. Clicking row 0 jumps to `span.start` and reveals the full prompt unpinned.

![Active turn pinned at 100 columns](sticky/pinned-100.svg)

<a id="multiline-trunc"></a>
## Multi-line prompt with right-edge truncation

**Target (1.0).** Multi-line indicator and `cut::keep` ellipsis: #1908.

Multi-line prompts show only their first line, truncated on the right with `…` via `writfold_cells::cut::keep`, and add `{N}L` to the wide badge (`width >= 100`).

![Multi-line prompt with right-edge truncation](sticky/multiline-trunc.svg)

<a id="pre-cut-and-rewound"></a>
## Compaction (`PRE-CUT`) and rewind (`REWOUND`) states

**Target (1.0).** Compaction and rewind badges: #1908.

Prompts ending at or before the latest `/compact` cut show `PRE-CUT` (`CUT` below 100 cols) in `Tone::Warn`. Prompts rolled back by `esc esc` rewind dim their lead and text to `Tone::Dim` and show `REWOUND` (`RWD` at 60–79 cols) in `Tone::Warn`.

![Compaction (`PRE-CUT`) and rewind (`REWOUND`) states](sticky/pre-cut-and-rewound.svg)

<a id="arrival-clearance"></a>
## All-or-nothing 2-row clearance when next prompt arrives

**Target (1.0).** Zero-jitter arrival clearance: #1907, #1908.

Whenever the next prompt begins within `[top, top + 2)`, `sticky::resolve` yields (`sticky_rows = 0`) so two `Fill::Band` rows never touch and no arriving prompt is ever occluded. Every visible body row stays at its fixed coordinate `r - top`.

![All-or-nothing 2-row clearance when next prompt arrives](sticky/arrival-clearance.svg)

<a id="width-tiers"></a>
## Deterministic badge width tiers (80, 60, and 48 columns)

**Target (1.0).** Width-tier badges: #1908.

Below 100 columns the badge steps down deterministically (`T3 · 42 above` at 80–99 cols, `T3 · +42` or `T3 · CUT` / `T3 · RWD` at 60–79 cols, `T3` or `T3!` below 60 cols) so the prompt text keeps room and no row ever wraps.

![Deterministic badge width tiers (80, 60, and 48 columns)](sticky/width-tiers.svg)

<a id="pager-and-ascii"></a>
## Output pager (`Ctrl+O`) and ASCII / `NO_COLOR` fallback

**Target (1.0).** Pager integration and ASCII fallback: #1908.

The `Ctrl+O` output pager shares the exact 2-row sticky header and adds `[` / `]` (plus `Alt+↑↓`) prompt-jump shortcuts. Using `K above` rather than standalone `↑K` keeps `HAFT_ASCII=1` clean (`> ... TURN 3 - 42 above` over a `---` rule).

![Output pager (`Ctrl+O`) and ASCII / `NO_COLOR` fallback](sticky/pager-and-ascii.svg)
