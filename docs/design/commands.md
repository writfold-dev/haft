# Composer commands & Construct-Close Markdown

Slash menus under the prompt (`/help`, `/status`, `/model`, `/resume`, `/tree`, `/compact`), start-of-session instruction receipts, and Construct-Close streaming Markdown across widths and `NO_COLOR`/ASCII ([RFC 4](../rfcs/2026-12-31-surface-visuals-and-look-plates.md)). Generated deterministically by [`render.py`](render.py) from [`src/commands.txt`](src/commands.txt); do not edit SVGs by hand.

| Screen | Spec Status |
|---|---|
| [The command list](#list) | target (1.0) |
| [/status](#status) | target (1.0) |
| [/model](#model) | target (1.0) |
| [/model: a model for subagents](#modelsubagents) | target (1.0) |
| [/model: what subagents may use](#modelallowed) | target (1.0) |
| [/resume](#resume) | target (1.0) |
| [/resume at sixty columns](#resume60) | target (1.0) |
| [/tree](#tree) | target (1.0) |
| [/compact](#compact) | target (1.0) |
| [Instructions at start](#instructions) | target (1.0) |
| [An answer with markdown, at eighty columns](#markdown) | target (1.0) |
| [The same answer at sixty columns](#markdown60) | target (1.0) |
| [The same answer without colour, in ASCII](#markdownascii) | target (1.0) |
| [An answer that is still arriving](#markdownstream) | target (1.0) |

<a id="list"></a>
## The command list

**Target (1.0).** One list under the prompt for every command that lists something: #847.

Typing / opens the list. More text filters it, ↑ ↓ move, Enter runs, Esc closes and keeps the text. The commands that only show something come first, so Enter on a list nobody read changes nothing.

![The command list](commands/list.svg)

<a id="status"></a>
## /status

**Target (1.0).** One block for where the session stands: #850.

Each row is a fact the harness holds. A fact it does not hold is left out. No key or part of one is ever printed.

![/status](commands/status.svg)

<a id="model"></a>
## /model

**Target (1.0).** The models this sign-in offers, and the effort: #848.

On a ChatGPT plan the rows are the account's own catalogue, read once when the list opens. Under the list stands the effort slider of the model in focus ([/effort](effort.md#modelone)): ← → moves it and Enter takes the model and the level together. A name the plan's catalogue lacks, or an effort the model does not take, is answered at once and not set; `--force` sets it anyway. A choice made while a turn runs is used by the turn's next request; a child that is running keeps its model. The status box names the effort when it is not the model's own.

![/model](commands/model.svg)

<a id="modelsubagents"></a>
## /model: a model for subagents

**Target (1.0).** Allow a model for subagents without editing a file: #1010.

Ctrl+S allows or disallows the model under the cursor for subagents and marks it. The session's own model is always allowed. A model a project's list removes says so. The first time, the key asks what it means and names the file; after that it only changes it. Only `[model] children` in the operator's own file is edited.

![/model: a model for subagents](commands/modelsubagents.svg)

<a id="modelallowed"></a>
## /model: what subagents may use

**Target (1.0).** The marks: #1010.

The mark is the right column. What a project removed stays in the list, unmarked, and says why.

![/model: what subagents may use](commands/modelallowed.svg)

<a id="resume"></a>
## /resume

**Target (1.0).** The sessions of this work tree: #849. What the model remembers of one: #470.

The list is the journal directory, read when it opens. A session that cannot be opened is an off row with its reason. Dates are the journal's last write, never "2 h ago". A session only programs sat at says `(by a program)`; opening it takes it from them (#1072).

![/resume](commands/resume.svg)

<a id="resume60"></a>
## /resume at sixty columns

**Target (1.0).** The list's narrow rule: #847. Drawn at 60 columns.

The right cell goes first, then the middle is cut. The label stays and no row wraps.

![/resume at sixty columns](commands/resume60.svg)

<a id="tree"></a>
## /tree

**Target (1.0).** The session's prompts as the tree they are: #855.

Esc Esc and /tree open the same list. A rewind leaves a branch, and Enter continues from before any prompt, on this branch or one that was left. The work tree is not rewound, and the model is told which files changed since.

![/tree](commands/tree.svg)

<a id="compact"></a>
## /compact

**Target (1.0).** A cut on request, a keep by size and a summary: #854.

A cut is a report: what was dropped and kept, the summary's size, the rows put back. The summary is the model's and is marked as derived; nothing read before the cut is credit after it.

![/compact](commands/compact.svg)

<a id="instructions"></a>
## Instructions at start

**Target (1.0).** AGENTS.md and CLAUDE.md, given to the model as the project's words: #846.

The files are one host block with a receipt, so you see what the model was given. A file is loaded whole or not at all, and one that was not loaded is named.

![Instructions at start](commands/instructions.svg)

<a id="markdown"></a>
## An answer with markdown, at eighty columns

**Target (1.0).** Headings, bold, fences and lists: #910. Code in its own tone, quotes, links, three levels of heading and a table with a grid: #948. Drawn at 80 columns.

A first-level heading has a rule under it, a second is bold, a third is bold and dim. Inline code is in the code tone and loses its ticks. A quote stands behind a bar, a link shows its address dim, and a table has a faint grid, numbers at the right and cells that wrap inside their column.

![An answer with markdown, at eighty columns](commands/markdown.svg)

<a id="markdown60"></a>
## The same answer at sixty columns

**Target (1.0).** The narrow rule: #948. Drawn at 60 columns.

Prose wraps by word under its own start. A table gives each column a share of the width and wraps a cell inside it; when a cell wrapped, a faint rule parts the rows. A code row that does not fit goes on behind `┆`.

![The same answer at sixty columns](commands/markdown60.svg)

<a id="markdownascii"></a>
## The same answer without colour, in ASCII

**Target (1.0).** With no attribute to write, the marks stay as the model wrote them: #948. Drawn at 80 columns.

`NO_COLOR` or a dumb terminal writes no escape sequence, so no tone, bold or slant can be drawn: `#`, `**`, `*` and the backticks are kept. The layout is the same: the grid is `|` and `+`, the quote stands behind `>`.

![The same answer without colour, in ASCII](commands/markdownascii.svg)

<a id="markdownstream"></a>
## An answer that is still arriving

**Target (1.0).** Three moments of one answer. A construct is laid out when its end has arrived; until then it is shown as written: #910, #948. Drawn at 80 columns.

Only the open block is painted again, and a row that was laid out does not change when more text arrives after it. A quote and a fence are laid out row by row: neither needs an end. A table waits for its last row, because its widths depend on every row.

![An answer that is still arriving](commands/markdownstream.svg)
