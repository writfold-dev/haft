# Core harness screens

Target interactive screens for **`haft`**, governed by [RFC 4 (`2026-12-31-surface-visuals-and-look-plates.md`)](../rfcs/2026-12-31-surface-visuals-and-look-plates.md), [`language.md`](language.md), and [`palette.md`](palette.md). Generated deterministically by [`render.py`](render.py) from [`src/screens.txt`](src/screens.txt); do not edit SVGs by hand.

| Screen | Spec Status |
|---|---|
| 01 [Launch](#launch) | target (1.0) |
| 02 [A session opens](#opening) | target (1.0) |
| 03 [Streaming](#stream) | target (1.0) |
| 04 [Results](#result) | target (1.0) |
| 05 [An edit](#edit) | target (1.0) |
| 06 [A long command](#heads) | target (1.0) |
| 07 [A long command in the pager](#headpager) | target (1.0) |
| 08 [A refusal](#refusal) | target (1.0) |
| 09 [A rule's deny](#deny) | target (1.0) |
| 10 [The agent asks](#ask) | target (1.0) |
| 11 [Permission: the network](#network) | target (1.0) |
| 12 [Permission: a folder](#folder) | target (1.0) |
| 13 [Permission: outside the sandbox](#outside) | target (1.0) |
| 14 [The whole request](#request) | target (1.0) |
| 15 [After your answer](#answers) | target (1.0) |
| 16 [Rewind](#rewind) | target (1.0) |
| 17 [Prompt history](#recall) | target (1.0) |
| 18 [Subagents](#agents) | target (1.0) |
| 19 [The agent list](#picker) | target (1.0) |
| 20 [An agent, opened](#opened) | target (1.0) |
| 21 [A limit nearly used](#limit) | target (1.0) |
| 22 [Mail](#mail) | target (1.0) |
| 23 [A child asks](#child) | target (1.0) |
| 24 [Stopping a child](#stop) | target (1.0) |
| 25 [A stop's receipt](#stopped) | target (1.0) |
| 26 [The pager](#pager) | target (1.0) |
| 27 [Resume](#resume) | target (1.0) |
| 28 [Sixty columns](#narrow) | target (1.0) |
| 29 [No colour, ASCII](#ascii) | target (1.0) |

<a id="launch"></a>
## 01. Launch

**Target (1.0).** The screen is built under a script. An interactive session with a model: #453, #454.

Core answers at session start, before any prompt. What it injects is a host block (◆) with a receipt, so you see what the model was given.

![Launch](screens/launch.svg)

<a id="opening"></a>
## 02. A session opens

**Target (1.0).** The rows are built (#913).

The first rows of a new session: its name and version, the model, how you are signed in, the folder and the branch, and two hints. A resumed session names itself here, and `/new` names the one it left. `[screen] tips = false` leaves the hints out.

![A session opens](screens/opening.svg)

<a id="stream"></a>
## 03. Streaming

**Target (1.0).** The screen is built. Live keys only: #560.

A session has the whole screen (the frames show its rows without the empty ones). Finished blocks never change. Only the open block, the prompt and the status box are repainted. A running call shows its last four rows. The working line over the prompt says how long the turn has taken.

![Streaming](screens/stream.svg)

<a id="result"></a>
## 04. Results

**Target (1.0).** Trailers are built. The receipt line: #559.

A result ends in one receipt line: what happened (an exit, an edit), or for a read or a search its coverage: complete, partial or unknown. The line is computed from the trailer the model got; Ctrl+O shows the trailer itself.

![Results](screens/result.svg)

<a id="edit"></a>
## 05. An edit

**Target (1.0).** Edit and its fills are built. The not-applied row is not in the demo yet.

One exact replacement, shown as whole red and green rows with the line number.

![An edit](screens/edit.svg)

<a id="heads"></a>
## 06. A long command

**Target (1.0).** Built (#1310).

A command of many lines is its first line and a count, whether it runs, returned, was refused or is a child's. Ctrl+O shows it whole.

![A long command](screens/heads.svg)

<a id="headpager"></a>
## 07. A long command in the pager

**Target (1.0).** Built (#1310).

The pager holds every line of the command. A row that only goes on from the one above has ┆.

![A long command in the pager](screens/headpager.svg)

<a id="refusal"></a>
## 08. A refusal

**Target (1.0).** The screen is built. Asking you after two refusals: #551.

The call never ran. Under its head: the site and rule, what is owed, the rule's file, and one next: line. A pass prints nothing.

![A refusal](screens/refusal.svg)

<a id="deny"></a>
## 09. A rule's deny

**Target (1.0).** The rule's deny is built. The look: #558.

A rule's own deny gets the same answer every time. It never becomes a question, and no approval changes it.

![A rule's deny](screens/deny.svg)

<a id="ask"></a>
## 10. The agent asks

**Target (1.0).** The ask tool and its box are built.

A question is a call to the ask tool. The box takes the prompt's place; your draft comes back after. The answer is the call's result, recorded as yours.

![The agent asks](screens/ask.svg)

<a id="network"></a>
## 11. Permission: the network

**Target (1.0).** Open work: #547, #551.

The first rung adds the network and nothing else.

![Permission: the network](screens/network.svg)

<a id="folder"></a>
## 12. Permission: a folder

**Target (1.0).** Open work: #547, #551.

Folders outside the work tree, to read or write. The box starts on No.

![Permission: a folder](screens/folder.svg)

<a id="outside"></a>
## 13. Permission: outside the sandbox

**Target (1.0).** Open work: #546, #547, #551.

The last rung shows the exact command and starts on No. Auto never answers it.

![Permission: outside the sandbox](screens/outside.svg)

<a id="request"></a>
## 14. The whole request

**Target (1.0).** The box: #551.

Ctrl+O while a request waits shows it whole. Nothing there answers it.

![The whole request](screens/request.svg)

<a id="answers"></a>
## 15. After your answer

**Target (1.0).** Open work: #546, #547.

The box closes and the call is one block. Its receipt says how it was approved. A run outside the sandbox is never complete: what it changed elsewhere was not observed.

![After your answer](screens/answers.svg)

<a id="rewind"></a>
## 16. Rewind

**Target (1.0).** The screen is built.

Esc twice lists your prompts. Enter rewinds to before one.

![Rewind](screens/rewind.svg)

<a id="recall"></a>
## 17. Prompt history

**Target (1.0).** The screen is built.

Up recalls earlier prompts, across sessions.

![Prompt history](screens/recall.svg)

<a id="agents"></a>
## 18. Subagents

**Target (1.0).** Rows are built. Spawn with grants and request counts: #478.

A child is another turn in the same engine, one row under the status line. The prompt says who it is addressed to.

![Subagents](screens/agents.svg)

<a id="picker"></a>
## 19. The agent list

**Target (1.0).** Keys, the addressed prompt, m, x then y, and click are built.

↓ from the draft's last row, or a click, moves the keys to the list. The draft stays.

![The agent list](screens/picker.svg)

<a id="opened"></a>
## 20. An agent, opened

**Target (1.0).** The filtered view with the chrome fixed is built. Grants in the breadcrumb: #478.

Enter swaps only the transcript. The prompt, status box and rows stay put, and the draft is still to main.

![An agent, opened](screens/opened.svg)

<a id="limit"></a>
## 21. A limit nearly used

**Target (1.0).** The status box's field: #885.

A window the newest response puts at 90% or more stands in yellow on the status box's second line, until a later response states less or the window resets.

![A limit nearly used](screens/limit.svg)

<a id="mail"></a>
## 22. Mail

**Target (1.0).** The mail prompt, host block and row flag are built.

m readdresses the prompt for a child: Enter sends, alt+enter adds a line, Esc brings the draft back. Mail rides the recipient's next request, so a host block and a row flag show where it waits.

![Mail](screens/mail.svg)

<a id="child"></a>
## 23. A child asks

**Target (1.0).** Open work: #552, #551.

A child's question goes to you, not to its waiting parent. The box names the agent. One box at a time, in the order raised; the rows say who waits.

![A child asks](screens/child.svg)

<a id="stop"></a>
## 24. Stopping a child

**Target (1.0).** x then y is built. Ending the child's process: #529.

x names the child and what it is running. Only y stops it. The target is the agent, not the row.

![Stopping a child](screens/stop.svg)

<a id="stopped"></a>
## 25. A stop's receipt

**Target (1.0).** The stopped row is built. The receipt line and the uncertain-call count: #529, #527.

y stops the reviewer: its row turns to a cross and says interrupted, and its transcript ends where it was.

![A stop's receipt](screens/stopped.svg)

<a id="pager"></a>
## 26. The pager

**Target (1.0).** The screen is built.

Ctrl+O opens the whole transcript on the alternate screen: nothing folded, each trailer as the model got it under its receipt line.

![The pager](screens/pager.svg)

<a id="resume"></a>
## 27. Resume

**Target (1.0).** The journal is built. The look: #560.

A call's intent is journaled before it runs. After a crash, an intent with no outcome is uncertain: shown, never run again by the harness, never reported as not run.

![Resume](screens/resume.svg)

<a id="narrow"></a>
## 28. Sixty columns

**Target (1.0).** Cut, never wrapped: built. What is dropped first: #560. Drawn at 60 columns.

No chrome row wraps: the rules, the status box and the agent rows are cut to the width. A long receipt wraps under its gutter.

![Sixty columns](screens/narrow.svg)

<a id="ascii"></a>
## 29. No colour, ASCII

**Target (1.0).** The glyph map and NO_COLOR are built.

Without the glyphs, the same rows in ASCII. Colour never speaks alone: a refusal has its x, a diff its signs, the focus its >.

![No colour, ASCII](screens/ascii.svg)
