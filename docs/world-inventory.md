# World inventory: haft

Read at:        haft `main` `6793c7b`, 2026-12-31, and issues #1 to #25 (all open; no pull request, no release)
Binary used:    none. The project has no code; this is an inventory of the design
Same as code?   no code to compare with
Ran:            nothing
Not looked at:  the SVG frames (their text sources were read); `models/relational/` and the results claimed for it, except as section J records
Written by:     a survey agent; sampled, corrected and re-cut by the charter writer, 2027-01-01
Evidence only. Chooses nothing, proposes nothing.

**Everything here is intended.** No crate, binary, test or CI run exists. `[read]` means "read in the
document cited"; it never means "the tool does this". `[inferred]` is a conclusion from cited text.

**Citations.** `RFC1` model-and-completeness-basis, `RFC2` kernel-and-verification-boundaries, `RFC3`
providers-transcript-and-runtime, `RFC4` surface-visuals-and-look-plates, all
`docs/rfcs/2026-12-31-*.md`. `d/` is `docs/design/`, `m/` is `docs/model/`. A number after `:` is a
line. `#n` is an issue of this repository. `tally:` and `writfold:` name documents or issues of those
projects. Ledger rows are in tally `docs/family/seam-ledger.md`.

**Two layers of prose.** The RFCs and `m/` were written for haft. Most of `d/` was carried over from
writfold: its sources say "built" meaning built in writfold (`d/src/screens.txt`), and every page now
says `target (1.0)`. `d/language.md:3` gives the RFCs precedence. Section C3 records differences
without applying that rule.

**Names.** Model providers are not named here; the documents name them (RFC3:72-77).

## A. Entities

"Code type" is none for every row. "Named type" is a name the prose uses.

| id | Entity | Definition (one line) | Code type | Prose | Named type | In | Mark |
|---|---|---|---|---|---|---|---|
| N1 | Session | One conversation in one work tree, with its settings and history. The settings include `sandbox_kind`, with no values given (RFC1:147) | none | RFC1:146-150 | `SessionState`, `SessionId` | prose only | [read] |
| N2 | Session journal | Append-only framed JSONL file, one per session | none | RFC3:22-23 | `FileJournal` | prose only | [read] |
| N3 | Journal record | One checked line: sequence, length, CRC, agent, node, entry (11 kinds) | none | RFC3:28-56 | `JournalRecord`, `JournalEntry` | prose only | [read] |
| N4 | Session lock | `flock` file giving one writer per session | none | RFC1:103, RFC3:24 | `SessionFlock` | prose only | [read] |
| N5 | Transcript graph | Nodes, parents, heads, active head and branch, cuts, children | none | RFC1:118-120 | `TranscriptDag` | prose only | [read] |
| N6 | Turn node | Immutable node: host note, prompt, model step, tool batch, subagent merge, cut | none | RFC1:122-123 | `TurnNode` | prose only | [read] |
| N7 | Branch head | A name (given or `detached/<id>`) pointing at a node | none | RFC1:130-132 | `heads` | prose only | [read] |
| N8 | Active head | Where the next prompt is appended | none | RFC1:120, 131 | `active_head` | prose only | [read] |
| N9 | Turn boundary | A node that is not a model step with open calls | none | RFC1:129 | `is_turn_boundary` | prose only | [read] |
| N10 | Cut | A summary node that replaces older context in requests, not in the journal | none | RFC1:133-135 | `Cut(κ)`, `CutMeta` | prose only | [read] |
| N11 | Projected context | What one request sends: nodes after the newest cut, filtered for the target | none | RFC1:135-136 | `project_ctx` | prose only | [read] |
| N12 | Model item | Thought, text, call or refusal from a model | none | RFC1:126 | `ModelItem` | prose only | [read] |
| N13 | Provider signature | Opaque replay token valid only for its provider and wire | none | RFC1:128, RFC3:80 | `ProviderSig` | prose only | [read] |
| N14 | Provider target | Provider, wire (4 dialects), model, effort | none | RFC3:70-77 | `ProviderTarget`, `ModelSpec` | prose only | [read] |
| N15 | Tool call and batch | A model's request to run a primitive, closed by a batch of results | none | RFC2:60-66, 74 | `SlotState`, `ToolBatch` | prose only | [read] |
| N16 | Intent / outcome / uncertain | Records written before and after a call; uncertain = intent without outcome. The intent carries a `consult: ConsultReceipt`, whose fields are not given; no entry records a question that is still waiting | none | RFC3:45-56 | `ToolIntent`, `ToolOutcome`, `ToolUncertain` | prose only | [read] |
| N17 | Blob | Content-addressed file for outputs over 4 KiB, large pastes, pictures | none | RFC3:25 | `Sha256` | prose only | [read] |
| N18 | Block and its source | A displayed part of a node and its original UTF-8 bytes | none | RFC4:54-55 | `Block.source` | prose only | [read] |
| N19 | Place | Block, part and byte offset; survives a resize | none | RFC4:38-42 | `Place` | prose only | [read] |
| N20 | Subagent | A child session with its own stream, merged back as one result | none | RFC1:138 | `ChildDag`, `AgentId` | prose only | [read] |
| N21 | Fuel budget | Requests an agent may still make; reserved at spawn, refunded at settle | none | RFC2:76 | `FuelBudget` | prose only | [read] |
| N22 | Mail | A message to a child, delivered at its next turn boundary | none | RFC3:113 | `MailMsg` | prose only | [read] |
| N23 | Steer draft | Operator text parked while a turn runs | none | RFC1:149, RFC2:75 | `SteerQueue` | prose only | [read] |
| N24 | Background task | An `exec` that outlives its call and may wake the agent | none | RFC3:109, `d/waiting.md:62-68` | `BgTaskState` | prose only | [read] |
| N25 | Credential | Key or OAuth token per provider, `0600` | none | RFC3:26 | none named | prose only | [read] |
| N26 | Usage ledger | Provider-reported tokens, cache and quota, `Reported` or `Unknown` | none | RFC1:193 | `UsageLedger` | prose only | [read] |
| N27 | Cooldown | Back-off state per provider | none | RFC3:87 | `CooldownState` | prose only | [read] |
| N28 | Permission mode | `Confirm`, `Auto`, `Flow`, `Open` | none | RFC2:96-100 | `PermissionMode` | prose only | [read] |
| N29 | Classified call | A call with its effect class and risk tag | none | RFC2:96-99 | `ClassifiedCall`, `RiskTag` | prose only | [read] |
| N30 | Agent capability | `Standard` or `ReadOnly` | none | RFC2:98, RFC3:112 | `AgentCap` | prose only | [read] |
| N31 | Operator box and queue | A question to the operator, with times shown and focused | none | RFC2:106-111 | `OperatorBoxSpec`, `OwnerState` | prose only | [read] |
| N32 | Keystroke | A key with a lower-bound time `t_last_empty` | none | RFC4:103-107 | `Event::Key` | prose only | [read] |
| N33 | Prompt draft | Text, folded pastes, attached paths and pictures, undo | none | RFC1:152 | `PromptComposer` | prose only | [read] |
| N34 | View state | Scroll place, selection, one overlay | none | RFC1:153-154 | `ViewportState`, `Overlay` | prose only | [read] |
| N35 | Work tree / candidate diff | The user's files, and the patch handed to a viewer | none | RFC4:112, `m/architecture.md` §2 | `UnifiedPatch` | prose only | [read] |
| N36 | Location | Path, line, column | none | RFC1:239 | `ColletLoc` | prose only | [read] |
| N37 | Machine record | One JSON object per line on the `--jsonl` plane | none | RFC1:203 | `StreamRec<T>` | prose only | [read] |
| N38 | Diagnostic | Closed failure with a permanent code; three codes named: `E0301`, `E0302`, `E0308` | none | `AGENTS.md:120`, #19 | `Diagnostic` | prose only | [read] |
| N39 | Tally packet, hook verdict | Text given, when present, at start or cut; allow or deny before a call | none | RFC3:128-131 | DTOs | prose only | [read] |
| N40 | Instructions | `AGENTS.md` and its equivalents, given to the model at start | none | RFC3:46, `d/commands.md` §Instructions | `HostNote` | prose only | [read] |
| N41 | Config file | `$XDG_CONFIG_HOME/haft/config.toml`; keys appear only in `d/` (`[screen] theme, mode, tips`, `[model] children`, `[mode] open_in_cycle`) | none | `m/architecture.md` §2 | none | prose only | [read] |
| N42 | Standing grant / work folder | Permission wider than one call: network, host, folder, branch push, exact command | none | `d/modes.md:5`, `d/approval.md:88-93` | none; **absent from the RFCs** | prose only | [read] |

42 entities, all in prose only.

## B. Outside actors

| id | Actor | What it can change, and when | What the design says about it | Mark |
|---|---|---|---|---|
| A1 | Model provider | Stream split anywhere; stops; 400, 401, 403, 429, 503, 529; quota; model list; validity of a signature | RFC1:77, 89, 93; RFC3:87; `d/login.md` §outcomes | [read] |
| A2 | The model (an untrusted author) | Asks for any call; text with escape, bidi or tag characters | RFC1:95; `d/language.md` §4 | [read] |
| A3 | Operator's hands | Keys typed before a box is visible; `Esc` mid-stream; resize; paste | RFC1:90-91 | [read] |
| A4 | Terminal and compositor | Display lag up to an assumed 50 ms; width disagreement; clipboard that cannot confirm | RFC1:110-112; RFC4:61 | [read] |
| A5 | Child processes | Any file `exec` can reach; grandchildren that call `setsid` and escape the group kill | RFC1:107-108 | [read] |
| A6 | Crash, `SIGKILL`, power loss | Torn last line; intent without outcome; leftover temp blobs | RFC1:92, 102-105 | [read] |
| A7 | A second Haft process | Tries to open the same session, or runs `gc` | RFC1:92; RFC3:24-25 | [read] |
| A8 | The user, an editor, Git | Work-tree files between turns; "the model is told which files changed" | `d/commands.md` §/tree; RFC4:113 | [read] |
| A9 | `tally`, when present | Packet contents; denies; absence or slowness | RFC3:128-131 | [read] |
| A10 | `strop`, `seam` while the terminal is lent | Work tree, staging area, stray keys on return | RFC4:110-113 | [read] |
| A11 | Project files | May lower the mode ceiling; may remove models for children | `d/modes.md` §ceiling; `d/commands.md` §/model | [read] |
| A12 | Environment | A provider key in a variable, which Haft cannot sign out | `d/login.md` §states | [read] |
| A13 | Anyone with the same uid | Edits journal, blobs, credentials; only `0600` is stated | RFC3:23-26; not discussed as an adversary | [read] |
| A14 | Clock | Wall clock untrusted; monotonic clock trusted within a boot | RFC1:109 | [read] |

The design's own list of adversaries is RFC1:85-96 (eight, numbered there `A1` to `A8`; those ids are
not the ids above). It names no repository content written to steer the agent, no planted symbolic
link, and no reader of stored sessions. A search of the RFCs and `m/` for "symlink", "symbolic" and
"canonical path" finds nothing `[read]`; one design page resolves a link for a work folder
(`d/modes.md:177`).

## C. Verbs

### C1. As designed

C changes, O observes, B both. `designed` = an RFC gives its behaviour; `mentioned` = named only, or
given only on a carried-over design page. Exit statuses are given for no verb.

**From the shell** (RFC1:232-242)

| id | Verb | Reads | Writes | Emits | Refuses when | C/O/B | Status | Mark |
|---|---|---|---|---|---|---|---|---|
| V1 | `haft [PROMPT]` (`--model --effort --mode --stdin-attachment`) | config, credentials, instructions, stdin, a packet when present | new session, journal | screen on `/dev/tty` | not stated | B | designed | [read] |
| V2 | `haft resume [ID \| --last \| --stdin-jsonl]`; also `/resume` list | journal, lock | trims torn tail, appends `ToolUncertain` | screen | `E0301` locked; `E0302` damaged mid-file (RFC3:24, 63) | B | designed | [read] |
| V3 | `haft run --prompt TEXT [--jsonl]` | as V1 | journal, work tree through tools | `StreamRec<TurnEvent>` | not stated; no rule for a call that needs consent (X2) | B | designed | [read] |
| V4 | `haft sessions [--tree] [--jsonl]` | journals, no lock | none | `StreamRec<SessionMeta>` | not stated | O | designed | [read] |
| V5 | `haft show ID [--node] [--agent] [--jsonl]` | journal, no lock | none | `StreamRec<TranscriptBlock>` | not stated | O | designed | [read] |
| V6 | `haft usage [--since] [--jsonl]` | ledger | none | `StreamRec<UsageLedger>` | not stated | O | designed | [read] |
| V7 | `haft locs ID` | journal | none | `StreamRec<ColletLoc>`, `collet.loc.v1` | not stated | O | designed | [read] |
| V8 | `haft login [PROVIDER]` (`--api-key-stdin`, OAuth PKCE); also `/login` | provider's model list | credential file | screen or text | key given in argv; 401 stores nothing; 403 asks; timeout stores "not checked" (#24; `d/login.md` §outcomes) | C | designed | [read] |
| V9 | `haft logout PROVIDER`; also `/logout` | credential | removes it | text | environment key cannot be removed (`d/login.md` §states) | C | designed | [read] |
| V10 | `haft gc [--older-than DAYS] [--dry-run] [--jsonl]` | blobs, all journals | deletes blobs and "expired closed sessions" | `StreamRec<GcReceipt>` | skips blobs in the grace window or still referenced (RFC3:25) | C | designed | [read] |
| V11 | `haft doctor [--jsonl]` | tty, auth permissions, locks, peers | none | `StreamRec<DoctorCheck>` | not stated | O | designed | [read] |

**Inside a session**

| id | Verb | What it does | Refuses when | C/O/B | Status, source | Mark |
|---|---|---|---|---|---|---|
| V12 | Send a prompt | Opens a provider stream; the work of a turn follows | `rem_reqs = 0`, empty prompt (RFC2:70) | B | designed | [read] |
| V13 | Steer | Parks a draft for the next request of the running turn | not stated | C | designed RFC2:75 | [read] |
| V14 | Take back | Returns the parked draft byte for byte | already consumed | C | designed RFC2:75 | [read] |
| V15 | Cancel (`Esc`) | Drops the stream or kills the batch; closes calls with tombstones | not described for four cases (section G, Controllability) | C | designed RFC1:128, RFC2:74, RFC3:108 | [read] |
| V16 | `/compact`, and automatic at 70% | Summary request, then a cut | `E0308` not smaller; not at a boundary (RFC3:89-93) | C | designed | [read] |
| V17 | Rewind (`Alt+T`, `/tree`) | Moves the active head; files are not rewound (`d/commands.md` §/tree) | target not a boundary (RFC2:86) | C | designed | [read] |
| V18 | Fork (same picker) | New named head at a node | not a boundary; name taken | C | designed; no screen shows entering a name | [read] |
| V19 | `/model` + `/effort` | Changes target for the next request | not in the plan's list, unless `--force` (`d/commands.md` §/model) | C | designed RFC4:94 | [read] |
| V20 | Change mode (`Shift+Tab`) | Changes what is asked | above the project ceiling (`d/modes.md` §ceiling) | C | designed as a field (RFC1:147); key and ceiling only in `d/` | [read] |
| V21 | Answer a box | Allows or denies one exact call; with ticks, more | too early, draft not empty, focus elsewhere (RFC2:108-109); Yes off until a long command is read (`d/approval.md:138`) | C | designed | [read] |
| V22 | `/seam` | Lends the terminal to `seam` with the candidate diff | not stated | B | designed RFC4:110-113 | [read] |
| V23 | Open a location in `strop` | Lends the terminal at path, line, column | not stated | B | designed RFC4:110-113 | [read] |
| V24 | Copy a selection | Source bytes to the clipboard | clipboard failure is shown | O | designed RFC4:58-61 | [read] |
| V25 | Paste (fold, unfold, edit, remove, undo) | Text into the draft as a chip | over the size limit; nothing is cut (`d/pastes.md:18`) | C (draft) | designed RFC4:92 | [read] |
| V26 | Attach `@path`, lines or folder | A read made when the prompt is sent | over 8 paths or 256 KiB gives part or name only; outside the tree asks (`d/paths.md` §Decided) | B | designed RFC4:92 | [read] |
| V27 | Attach a picture `@x.png` | Sends the image with digest receipt | over 5 MiB, wrong type, model without images (RFC3:102) | B | designed | [read] |
| V28 | Pager (`Ctrl+O`, `/` search, `[` `]`) | Whole transcript including before a cut | none | O | designed #15, RFC1:189 | [read] |
| V29 | Inspect an agent | Child's transcript in place | none | O | designed RFC4:91 | [read] |
| V30 | Mail a child | Queues a message | not stated | C | designed RFC3:113 | [read] |
| V31 | Stop a child or task (`x`, `y`) | Ends it | needs the second key | C | designed RFC4:91 | [read] |
| V32 | `/usage` overlay (3 tabs) | Quota, calendar, tables; `r` asks again | nothing stated: says so | O | designed RFC4:94 | [read] |
| V33 | Recall earlier prompts (`Up`) | Across sessions | none | O | designed as a cursor only (RFC1:152) | [read] |

**Called by the agent, not by the operator** (RFC3:97-113)

| id | Verb | What it does | C/O/B | Mark |
|---|---|---|---|---|
| V34 | `read { path, start_line?, end_line? }` | A slice of text, a folder listing, or a picture | O | [read] |
| V35 | `patch { path, edits }` | Exact-match replacement by temporary file, `fsync` and rename; refuses drifted context | C | [read] |
| V36 | `exec { command, cwd?, timeout_ms?, background?, wake? }` | Starts `/bin/bash -lc` in its own process group | C | [read] |
| V37 | `agent { action, ... }` with `spawn`, `mail`, `wait`, `stop` | Runs and steers a child session | C | [read] |

### C2. Mentioned and not designed

| id | Verb | Where | Mark |
|---|---|---|---|
| V38 | Shell `status` (as `writfold status`) | `d/login.md:3` | [read] |
| V39 | `/help` | `d/commands.md` §list; `d/README.md:28` | [read] |
| V40 | `/status` | same; uses "sandbox", "standing" grants | [read] |
| V41 | `/agents` | `d/agents.md:41`; `d/language.md` §3 | [read] |
| V42 | `/approvals` | `d/src/commands.txt:14` | [read] |
| V43 | `/new` | `d/screens.md:51`; `d/effort.md:22` | [read] |
| V44 | `/work` (list and drop work folders) | `d/modes.md` §/work | [read] |
| V45 | Make a new worktree from a box | `d/modes.md` §A new worktree | [read] |
| V46 | `/mode` full screen, `/mode OPEN` | `d/modes.md` §/mode | [read] |
| V47 | `--open` start flag | `d/modes.md` §An OPEN session starts | [read] |
| V48 | Grant the network, a host, a folder, a push or a command for the session | `d/modes.md`; `d/approval.md:93` | [read] |
| V49 | Answer a question from the agent's `ask` tool | `d/screens.md` §10 | [read] |
| V50 | Allow a model for children (`Ctrl+S`) | `d/commands.md` §/model | [read] |
| V51 | Insert a skill with `/` | `d/paths.md` §A skill in a prompt | [read] |
| V52 | Exit (`Ctrl+C` twice) | `d/statusline.md:67` | [read] |
| V53 | Update itself and restart | `d/statusline.md:74, 90` | [read] |
| V54 | List what ran unasked | `d/modes.md:19`, "Not in the behaviour design yet" | [read] |
| V55 | Paste a picture | `d/picture-input.md` §Later | [read] |

Calls named for the agent on design pages only: `ask` (`d/screens.md:123`) and `search`
(`d/paths.md:37`) [read].

Counts: 33 operator verbs designed (V1 to V33), 4 agent verbs designed (V34 to V37), 18 mentioned
(V38 to V55), 0 exist.

### C3. Where two documents disagree, or one is silent

With no code, both sides are prose. Unresolved here. None is filed as an issue yet.

| id | Question | One text | The other text, or the gap | Mark |
|---|---|---|---|---|
| X1 | Who contains a command, and how is its risk known? | Containment belongs "exclusively" to `tally box` (README:98); Haft only makes a process group (RFC3:106); policy needs `OutsideWorktree`, `NetworkAccess`, `Publish` on a `ClassifiedCall` (RFC2:96-99) | No document says how a shell string is classified. Design pages assume Haft runs commands in its own sandbox and asks to leave it (`d/modes.md:5, 201, 283`; `d/screens.md` §11-13; `d/src/commands.txt:28`) | [read] |
| X2 | What a headless run does when consent is needed | `run` executes `exec` in CI (README:69, `T22`) | A dangerous call returns `Ask` in every mode but `Open` (RFC2:99). `--mode` is listed for `haft`, not for `run` (RFC1:233-235). Only `d/providers.md` §childbox says No | [read] |
| X3 | Can a yes cover more than one call? | `T17`: a dangerous call is allowed without asking **iff** mode is `Open`; `evaluate` has no grant input (RFC2:96-99) | Session grants for network, host, folder, push and exact command; "later calls there are not asked" (`d/modes.md:177`; `d/approval.md:93`) | [read] |
| X4 | How tokens are counted before sending | The cut must compare `wire_tokens` of text not yet sent (RFC2:87, RFC3:92) | Counts are "never local BPE estimates" (`d/language.md` §1; RFC1:193); "The harness has no count of its own" (`d/pastes.md:43`) | [read] |
| X5 | What a crash does to a call that was waiting | `ToolUncertain` for each unclosed *intent* "so `replay` lands cleanly on a turn boundary" (RFC3:63) | A call awaiting consent has no intent yet (RFC3:99), and a batch closes only when all its calls do (RFC3:60) | [read] |
| X6 | The key for rewind | `Alt+T`; `Esc` always one key (RFC4:95, `d/README.md:9`) | "Esc Esc and /tree" (`d/commands.md` §/tree), "Esc twice" (`d/screens.md` §16), "`esc esc` rewind" (`d/sticky.md`) | [read] |
| X7 | What a cut keeps | Cut at the active head; nothing at or before it is sent (RFC1:135, RFC3:92) | "kept the newest items and your 9 earlier prompts, unchanged" (`d/src/commands.txt:131`); "a keep by size" (`d/commands.md` §/compact) | [read] |
| X8 | When a full context is cut | "at turn rest" (RFC3:90); "`cut at the turn's end`" (`d/statusline.md:232`) | "At 0% the next request cuts it" (`d/statusline.md:15`). A single turn that overflows: no answer | [read] |
| X9 | Can history be deleted? | "Append-only", nodes never lost (RFC1:187) | `gc` removes "expired closed sessions" (RFC1:241). "Closed" is undefined; no verb closes a session and no journal entry records it | [read] |
| X10 | Is the mode restored on resume? | Replay restores settings, including mode (RFC3:55, 60; RFC1:140) | "A resume without the flag never keeps the mode" OPEN (`d/modes.md` §resume120) | [read] |
| X11 | Four tools, or more? | "four orthogonal primitives" (RFC1:33); "Do not rebuild custom search walkers" (`AGENTS.md:22`) | An `ask` tool (`d/screens.md` §10) and a `search` call for folders (`d/paths.md:37`) | [read] |
| X12 | Which overlays exist? | One closed list of nine, including `None` (RFC1:154) | Full screens for `/mode` and `/work` (`d/modes.md`); `/resume`, `/status` and `/agents` have no variant | [read] |
| X13 | Worktrees | No worktree managers (`AGENTS.md:22`) | "Writfold makes it" from a box (`d/modes.md` §A new worktree) | [read] |
| X14 | A second process on a session | Fails fast, `E0301` (RFC3:24) | "A session only programs sat at … opening it takes it from them" (`d/commands.md:72`). Unclear whether this covers a session a program still holds | [read] |
| X15 | A slow or missing hook | `< 15 ms` target (RFC3:130) | No rule for a timeout or crash of the hook: allow, ask or deny. #9 names "consult timeouts" as something to model | [read] |
| X16 | When consent is accepted | **iff** shown, focused and old enough (`T19`, RFC2:108) | Yes is also off until a long command has been read (`d/approval.md:138`), and `y` only *moves* to Yes outside the sandbox (`:27`). `T19` says "valid" key without defining it | [read] |
| X17 | May a read-only child run commands? | Anything but `ReadInWorktree` is denied (RFC2:98) | Whether any `exec` can be `ReadInWorktree` is not stated; tests and searches depend on it | [read] |
| X18 | Which wakes count towards three | Ends of tasks wake the agent, at most three (RFC3:109) | "a wake for a wait started in a turn you began is not counted" (`d/waiting.md:64`) | [read] |
| X19 | Speed of cancel | `< 1 ms` socket drop (RFC1:197, RFC3:121) | `< 5 ms` (#12) | [read] |
| X20 | Meaning of the context meter | "the context meter shows what is used" (`d/providers.md:25`) | "Both shares say what is left" (`d/statusline.md:15`) | [read] |
| X21 | Adding known and unknown counts | `Reported(a) + Reported(b)` (RFC2:90) | `Reported + Unknown` is not defined, though totals need it | [read] |
| X22 | The set of wires and providers | Two others are first-class (RFC3:70-77) | `/login` lists three of the providers only (`d/login.md:3`) | [read] |
| X23 | What `gc` reads | `tools.toml:426-430` gives it the records of `doctor` as input | Its command line takes none (RFC1:241) | [read] |
| X24 | Do tally and kerf exist? | `status = "shipped"` (`docs/basis/tools.toml:74, 114, 471-546`) | Neither repository holds Rust code; kerf: README line 2 says none has shipped (ledger A21, B5) | [read] |
| X25 | Is there a model in the repository? | "No Rust crates, Lean 4 proofs, or TLA+ models (`models/`) have shipped yet" (README:2) | `models/relational/` exists; `m/README.md:2` words it otherwise | [read] |
| X26 | Counts in the model gate | Five inline mutants (README:89, `AGENTS.md:104`, #9) | 21 separate files, no inline ones (RFC2:138) | [read] |
| X27 | Can a branch be deleted? | Branches have "complete Construct / Observe / Restore / Delete" life cycles (RFC1:174) | No verb removes a head, and each append after a rewind adds a permanent one (RFC1:131) | [read] |
| X28 | Does haft know of a sandbox of its own? | `tally box` containment belongs "exclusively" to tally (README:98) | `sandbox_kind` (RFC1:147) and the failure class `SandboxDenied` (RFC3:51) are in the RFCs with no values or source given | [read] |
| X29 | Who owns scripting | "owned by `kerf` + `tally box`" (`docs/rfcs/README.md:11`) | kerf: no query language, never starts child tools (ledger B4) | [read] |
| X30 | What kerf edits | "multi-file concrete-syntax refactor" in general (T19, RFC1:33) | kerf: `toml`, `json`, `yaml`, `sh`, `md` (ledger B3) | [read] |
| X31 | The first argument of `tally hook` | An event name (RFC3:130) | tally: a harness name (ledger A3) | [read] |
| X32 | Where hook rules live | `.tally/hooks/<rule>.toml` (`d/src/screens.txt:100, 114`) | tally has no such folder (ledger A8) | [read] |
| X33 | The id after `--cite` | `record/arch/markdown` (README:51) | tally: no `record/` prefix, a hash at the end (ledger A17) | [read] |
| X34 | Where hunks are staged | In `seam`: "diff review & hunk staging" (RFC1:33, README:75) | Collet RFC-0015 section 5.1: strop owns what changes the repository; `seam` reads (ledger section 6) | [read] |

34 rows.

## D. Composition

"Specified" means both ends and a format are named.

| id | Producer to consumer | Format | Level | Documented at | Tried? | Mark |
|---|---|---|---|---|---|---|
| P1 | `sessions --tree --jsonl` -> `stride pick` -> `resume --stdin-jsonl` | `SessionMeta` | specified | README:57-59. Picked rows carry a `branch`; what `resume` does with it is not stated, though `T09` says "at its exact leaf" | not run | [read] |
| P2 | `show --jsonl` -> `stride pick` | `TranscriptBlock` | specified | README:62 | not run | [read] |
| P3 | `usage --jsonl` -> `duckdb` | `UsageLedger` | specified | README:65-66 (columns `provider, model, cache_read_tokens, output_tokens`) | not run | [read] |
| P4 | `reel out -1` -> `haft --stdin-attachment` | raw bytes | specified | README:54 | not run | [read] |
| P5 | `locs` or a receipt -> `strop` | `collet.loc.v1` | specified | RFC4:112 | not run | [read] |
| P6 | `/seam` -> `seam` -> `strop` | unified diff, then NUL-separated location | specified | #18. Collet documents `seam --locate=nul` (`collet/docs/terminal-basis.md:32`) | not run | [read] |
| P7 | `tally packet` -> session start, `/compact` | JSONL, 8192 bytes, 2 s | specified | RFC3:129 | not run | [read] |
| P8 | Tool intent -> `tally hook` -> verdict | JSONL | specified | RFC3:130 | not run | [read] |
| P9 | `tally box -- haft`, then `tally seal` | a contained work tree | specified | README:50-51 | not run | [read] |
| P10 | `exec` -> `grip run` | a command line | mentioned | `T20`; no format | not run | [read] |
| P11 | Haft -> `kerf` -> `seam` | `SpliceSpec`, diff | mentioned | `T19`. Operator `haft.plan_splice` has no command, key or screen | not run | [read] |
| P12 | `doctor --jsonl` -> `gc` | `DoctorCheck` | conflict | `tools.toml:426-430` makes it `gc`'s input; the command line of `gc` takes none (RFC1:241) | not run | [read] |
| P13 | `run --jsonl` -> CI or orchestrator | `TurnEvent` | specified at the source only | README:69 | not run | [read] |
| P14 | `gc --jsonl`, `run --jsonl` -> `stride`, `duckdb` | JSONL | merely possible |  | not run | [read] |

The field lists of `TurnEvent`, `SessionMeta`, `TranscriptBlock`, `DoctorCheck` and `GcReceipt` are
given nowhere. What each side says about the tally and kerf pairings is in the seam ledger, sections
1a, 1b and 1d, and is not repeated here.

## E. Refusing states

| id | State | How it is reached | Way out the design gives | Way out by hand | Issue | Mark |
|---|---|---|---|---|---|---|
| R1 | Session locked (`E0301`) | Another process holds it | Wait or close the other; read-only verbs still work (RFC3:24) | not stated | none filed | [read] |
| R2 | Journal damaged before its last line (`E0302`) | Disk fault, outside edit | **None stated.** `/resume` shows an off row (`d/src/commands.txt:88`) | not stated | none filed | [read] |
| R3 | Uncertain call | Crash between intent and outcome | Never re-run; the session goes on. **No verb marks it as settled**; the notice `! 2 uncertain calls` has no stated end (`d/statusline.md:70`) | not stated | none filed | [read] |
| R4 | Model step with calls that have no intent yet | Crash while a call waits for consent or a hook | **None stated.** The journal has no entry for a waiting question (RFC3:45-56). Reconciliation closes only "every unclosed `ToolIntent`" (RFC3:63); replay advances only when all calls close (RFC3:60); rewind, fork and cut need a boundary. A `ToolOutcome` with `OperatorDenied` or `Interrupted` exists as a form (RFC3:51); no text says that resume writes one here | not stated | none filed | [read] |
| R5 | Target is not a turn boundary | Choosing a calling step | Choose another (RFC2:86) | not stated | none filed | [read] |
| R6 | Fork name exists | Reuse of a name | Another name (RFC2:86) | not stated | none filed | [read] |
| R7 | Cut would not shrink (`E0308`) | Small session or long summary | Graph untouched (RFC3:92). Automatic case: not stated | not stated | none filed | [read] |
| R8 | Context full | Long turn, or a smaller model after a switch | Cut "at turn rest" (RFC3:90). Mid-turn, or if the summary request itself does not fit: not stated | not stated | none filed | [read] |
| R9 | Call waits for the operator | Mode and risk say ask | Answer, or `Esc` = No (`d/approval.md:32`) | not stated | none filed | [read] |
| R10 | Box will not take the key | Draft not empty; too early; long command not read | `ctrl+g`; wait; page down (RFC2:108-109; `d/approval.md:138`) | not stated | none filed | [read] |
| R11 | Hook denies | A tally rule | `next:` line; some rules say "none for an agent" (`d/src/screens.txt:115`). Operator override: "no approval changes it" (`d/screens.md` §09) | not stated | none filed | [read] |
| R12 | Read-only child asks to change something | `AgentCap::ReadOnly` | None for that child, by design (RFC2:98) | not stated | none filed | [read] |
| R13 | Spawn larger than the remaining budget | Too much fuel asked | Ask for less, or wait for a refund (RFC2:76) | not stated | none filed | [read] |
| R14 | Root fuel is zero | Budget used | **None stated.** A prompt needs `rem_reqs > 0` (RFC2:70); who sets or refills the root budget is not said | not stated | none filed | [read] |
| R15 | Patch conflict | The file changed | Model reads again (RFC3:104) | not stated | none filed | [read] |
| R16 | Provider cooling down | 429, 503, 529 | Back-off, `Retry-After` (RFC3:87) | not stated | none filed | [read] |
| R17 | Plan quota used up | Provider limit | Wait for the reset, or change model (`d/providers.md` §usagelow) | not stated | none filed | [read] |
| R18 | Not signed in, refused or expired | 401, logout, expiry | `/login`. 403 asks, starting on No (`d/login.md` §outcomes) | not stated | none filed | [read] |
| R19 | Model, effort or child model not allowed | Plan catalogue or project list | `--force`; `Ctrl+S`; the names that are allowed (`d/commands.md` §/model; `d/providers.md` §childrensaid) | not stated | none filed | [read] |
| R20 | Mode above the ceiling | Project file | Edit the project file (`d/modes.md` §ceiling) | not stated | none filed | [read] |
| R21 | Paste over the limit | Large clipboard | "one way on" is shown (`d/pastes.md` §Too large) | not stated | none filed | [read] |
| R22 | Attachment cannot go | Size, type, missing, outside | The prompt is sent anyway and both sides are told (`d/paths.md` §What could not go) | not stated | none filed | [read] |
| R23 | No more wakes | Three wakes since the last prompt | The next prompt resets it (`d/waiting.md:64, 68`) | not stated | none filed | [read] |
| R24 | Stream frame too long (`FrameOverflow`) | Provider or proxy | **None stated** (RFC2:125) | not stated | none filed | [read] |
| R25 | Headless run meets a call that must be asked | `haft run` without an operator | **Not stated** in general; for a child on a new provider "the answer is No" (`d/providers.md` §childbox) | not stated | none filed | [read] |
| R26 | Secret given in argv | User | Use stdin (#24) | not stated | none filed | [read] |

26 states. No way out is stated for five: R2, R4, R14, R24, R25. R3, R7 and R8 have one for some
cases only.

## F. Converging verbs

| id | Verb | Claims | Where claimed | Mark |
|---|---|---|---|---|
| C1 | `resume` / `replay` | The same journal gives the same state at each turn boundary; time stamps ignored | RFC1:138-140, RFC3:62 | [read] |
| C2 | Tail reconciliation | Implied that a second resume adds nothing; not stated | RFC3:63 | [read] |
| C3 | `render` | Same state, theme, size and time give the same frame | RFC1:35, RFC4:17-25 | [read] |
| C4 | Stream framing | The same bytes give the same events however split | RFC1:191, RFC2:120-124 | [read] |
| C5 | Markdown layout | Streamed equals laid out at once | RFC4:77-79 | [read] |
| C6 | Copy | The same text at every width | RFC4:58-60 | [read] |
| C7 | Blob store | The same content has one address | RFC3:25 | [read] |
| C8 | `policy::evaluate` | Pure function of mode, call and capability | RFC2:96 | [read] |
| C9 | A rule's deny | "the same answer every time" | `d/screens.md` §09 | [read] |
| C10 | `gc` | Repeating would remove nothing more; not stated | RFC1:241 | [read] |
| C11 | `compact` | A second run may refuse with `E0308`; not claimed idempotent | RFC3:92 | [read] |
| C12 | `haft run` | Called "deterministic" (RFC1:235, `T22`) although the model is "stochastic" (RFC1:77); what is fixed is not stated |  | [read] |

## G. Evidence for each menu entry

haft has no history of failures, having no code. "Predecessor" lists failures of the writfold
harness, whose designs haft takes over (RFC1:11-45). They are evidence that a move happens, not that
haft has the fault. All the issues named are closed in writfold; whether each fix holds was not
checked.

#### Safety
Ingredient present: yes (N15, N16, N28, N29, N31; A2, A3, A5, A6)
What the design gives:
  - No dispatch without a pass or a matched answer; the intent is on disk before the effect starts
    (RFC2:71-73). [read]
  - A key answers a box only if the box was shown, has focus and is old enough (RFC2:108). [read]
  - `read` and `patch` run inside haft's own process; `exec` starts a child (RFC3:99-109). [read]
  - No rule says how a command string gets its effect class or risk tag (X1). [read]
  - Mode OPEN asks nothing (RFC2:99). [read]
Predecessor:
  - writfold #970: a permission box that opened while the operator typed took those keys as its
    answer. Of 14 requests in one session, two were answered No by mistake (writfold: RFC
    `2026-12-24-session-friction`, table). [read]
  - writfold #1546: a boxed command went on running after its session was killed; the box watched the
    wrapper shell and not the session. Its guide now says a `run` command is killed with the session
    (writfold: `docs/guide/harness.md`, "Running a command"). [read]
  - writfold #905: a key typed after an answer could reach the next box. [read]
  - Most questions were "run this outside the sandbox", and "they are asked because the sandbox is
    smaller than the work"; 18 requests in three days, eight of them in the first six minutes of one
    session (writfold: RFC `2026-12-24-approval-modes`). A later count: 24 requests in 93 tool calls
    (RFC `2026-12-24-session-friction`). [read]
  - Its design, by the same guide: the harness runs outside and starts each command in a sandbox; the
    agent names the reach it wants; only what goes beyond the held reach is asked. With no operator "a
    question is a refusal". Its `flow` mode asks "to leave the sandbox", and a push every time. [read]
Evidence that exists: none

#### Controllability
Ingredient present: yes (R1 to R26)
What the design gives: a way out for 21 of 26 states, three of them in part (section E). [read]
Predecessor:
  - writfold #1596: a context cut could part a parallel call from its result. [read]
  - writfold #1309: a long command in the box was refused by the keys that approve a short one. [read]
Cancel (V15) is not described for a stream before its first byte, for a turn in `Consulting`, for the
summary request of `/compact`, or during a cooldown (RFC2:53-57, 74; RFC3:108, 121). [read]
Evidence that exists: none

#### Closure
Ingredient present: yes (P1 to P14; N37, N39)
What the design gives: machine records of one JSON object per line (RFC1:203); field lists for none of
them. [read]
Seams: 26 ledger rows have haft as consumer of tally or kerf (A1 to A21, B1 to B5): 9 agree, 8 the
provider is silent, 7 the provider contradicts, 2 take the provider as existing. Six more (D1 to D6)
have tally as consumer: 2 agree, 4 haft is silent. [read]
Predecessor:
  - writfold #1270 and #1344: a hook that timed out or crashed let the call pass. [read]
  - writfold #704: "A guard that did not run looked like a guard that passed." [read]
  - 104 of 960 guard decisions ended "not decided" under heavy load (writfold: RFC
    `2026-12-24-readers-do-not-write`). [read]
Evidence that exists: none

#### Faithfulness
Ingredient present: yes (N17, N26, N35; A8)
What the design gives: nodes before a cut stay visible, unknown counts are marked, uncertain calls are
shown (RFC1:189, 193; RFC3:63). Changes made by `exec` outside the work tree: "elsewhere: not
observed" (`d/src/screens.txt:238`). [read]
Predecessor: writfold #954 and #1311: a command was blamed for what another program wrote. [read]
Evidence that exists: none

#### Idempotence and determinism
Ingredient present: yes (C1 to C12)
What the design gives: replay restores the mode (RFC3:55, 60), and a resumed OPEN session "never keeps
the mode" (`d/modes.md:395`). [read]
Predecessor: writfold #868: a cut after a resume lost the loaded skills. [read]
Evidence that exists: none

#### Coverage
Ingredient present: yes, as a list of 26 tasks (`docs/basis/tasks.toml`) and four wires (N14)
What the design gives: the list has no task for leaving, deleting, changing mode, or repairing a
session. That an append on a named branch moves its head is written nowhere, though RFC2:85 relies on
it. [read]
Evidence that exists: none

#### Minimality
Ingredient present: no proposal to add or remove a verb is open. [read]
Evidence that exists: none

## H. Recurring concerns that fit no entry

| id | Concern | Where it shows | Mark |
|---|---|---|---|
| H1 | Secrets at rest: outputs, prompts and pastes are stored whole; no rule for them; no default for retention | RFC3:25, 50; ledger G11 | [read] |
| H2 | Whether `exec` children inherit provider keys held in the environment | `d/login.md` states; RFC3:105-109 | [read] |
| H3 | The project's content sent to a second provider: asked once per project on a design page, in no RFC | `d/providers.md:322` | [read] |
| H4 | Latency stated as an axiom, with no hardware or load | RFC1:183 | [read] |
| H5 | Human timing constants (50, 250, 950 ms) with no source | RFC1:112, 184 | [read] |
| H6 | The death signal for children follows the thread that started them, and children are started from a pool of threads | RFC1:108, RFC3:119-121; writfold #1546 says the same of the box's own flag, by reading | [inferred] |
| H7 | Parked steers, mail and drafts are in memory only | RFC1:149-152; RFC3:45-56 | [read] |
| H8 | The old product's name in the new design pages | `d/login.md:3`, `d/modes.md:201` | [read] |
| H9 | Terms that providers set for their plans, on design pages only | `d/statusline.md:80` | [read] |
| H10 | One platform: Linux x86-64 | `AGENTS.md:28` | [read] |
| H11 | Nothing undoes a change to a file: "rewind takes back the conversation only" | `d/modes.md:19` | [read] |


## I. Strong statements in the project's own documents

| id | Statement, quoted | Where | What backs it | Mark |
|---|---|---|---|---|
| S1 | "`haft` is a formally verified, pure-Mealy interactive coding-agent harness" | README:4, `AGENTS.md:4` | Nothing. The line above it in each file says no crates or proofs have shipped | [read] |
| S2 | "Key UX & Mathematical **Guarantees**" (9 rows) | README:28-40 | Nothing runs. Partial bounded model for DAG, signatures, fuel, consent | [read] |
| S3 | "Lean-proved `Owner` reducer"; "Lean-proved `Cells.Sticky`" | README:33-34 | No Lean file here. `Cells.*` and `Owner.lean` are named as Writfold assets (RFC1:45); not checked | [read] |
| S4 | "**Proved** Charon/Aeneas Theorems (`T1`-`T24`)" | RFC2:69, 82, 97, 107, 113, 122 | Nothing. The Rust they would be extracted from does not exist; the same work is unticked in #5-#8, #22 | [read] |
| S5 | "directly over shipped Rust" | RFC2:136, README:87, `m/verification-boundaries.md:12` | Nothing shipped | [read] |
| S6 | "Alloy 6.2 (`HaftSession.als`, **shipped now**)" | RFC2:138 | File exists | [read] |
| S7 | "No … TLA+ models (`models/`) have shipped yet" | README:2, `AGENTS.md:2` | True of TLA+; `models/` does exist. `m/README.md:2` words it correctly | [read] |
| S8 | "**Verified** mechanically today" (the basis) | RFC1:248 | True of the script. It checks that the tables agree with themselves | [read] |
| S9 | "`26/26`", "`27/27` operator irredundancy" | README:92, RFC1:7 | The script prints it, by an earlier report. Evidence about the catalogue, not about a tool | [read] |
| S10 | Peers "`shipped`": `tally`, `kerf` | `tools.toml:74, 114` | Contradicted: no Rust in either repo | [read] |
| S11 | "26 **real** daily coding-agent workflows", all solved | `tasks.toml:1` | Typed paths only; no source for "real" is given, and the `T26` path uses P12 | [read] |
| S12 | "zero nodes ever float outside `heads'`) after **every** transition!" | RFC1:131 | Bounded model at small scope; named-branch rule missing from prose (section G, Coverage) | [read] |
| S13 | "for **every** reachable well-formed `(G, h)`" no bracketing 400 | RFC2:88 | Nothing; depends on assumption `AH5` | [read] |
| S14 | "**never** re-execute automatically" | RFC1:195, RFC3:52 | Nothing yet; crash tests planned (#10) | [read] |
| S15 | "no key pressed while exiting `strop`/`seam` can **ever** answer" a box | RFC4:113 | Nothing; `ScreenStamp.tla` absent | [read] |
| S16 | "satisfies `stream_equals_batch_on_close`", "**guaranteeing** … cell-for-cell" | RFC4:77-79 | Nothing; proptest planned (#13) | [read] |
| S17 | "`< 1 ms` median keystroke echo", "`0` idle wakeups/sec" | README:32 | Nothing measured | [read] |
| S18 | "a **complete** Construct / Observe / Restore / Delete" cycle | RFC1:174 (wording: "have complete … lifecycles") | Contradicted for branches (no delete) and by X9 for sessions | [read] |
| S19 | "`Key::Esc` is strictly a 1-key … in **every** posture" | RFC4:95 | Nothing; several design pages still show `Esc Esc` (X6) | [read] |
| S20 | "state the harness works out none of it", "never `0` or `n/a`" | `d/providers.md:10`, `d/language.md` §1 | Nothing; conflicts with a need to count tokens (X4) | [read] |
| S21 | "1-to-1" wiki, "zero broken links" | #21, `scripts/sync_wiki.sh:3-5` | Script exists; not run | [read] |
| S22 | "Accepted" on four RFCs | RFC headers, `docs/rfcs/README.md:23-26` | States the owner accepted them on 2026-12-31; only the text says so | [read] |

## J. Earlier verdicts, recorded as claims only

| id | Claim | Where |
|---|---|---|
| J1 | Five asserts of the relational model hold and three witness runs exist | `models/relational/HaftSession.als:439-542`; RFC2:138 |
| J2 | Removing the trace facts breaks all five; 21 of 21 mutants are caught | RFC2:138; a comment on #9 |
| J3 | An older version of the same gate, with other counts | README:89; `AGENTS.md:104`; #9, #20 |
| J4 | The task table: 26 of 26, 7 of 7 families, 27 of 27 operators | RFC1:248-259; `scripts/check_basis.py` |
| J5 | Seven rows that name the gate rejecting each broken harness; of the gates named only the task table's script exists | RFC1:209-219 |
| J6 | A review of several projects lists this model among those with vacuous checks and restated premises | tauten `docs/rfcs/2026-12-31-mechanical-alloy-rust-synchronization.md:37` |

None is used in A to I.

## K. Not confirmed

- That the owner accepted the four RFCs, beyond what the RFCs and `docs/rfcs/README.md` say.
- Whether `grip`, `strop`, `reel` and `stride` take the command lines quoted in the README.
- The state of the proofs that RFC1:45 takes over from writfold.
- H6, which rests on knowledge from outside the documents.
- Whether the predecessor's faults listed in G are mended.

## Log

2027-01-01  Re-cut from the survey into the template's sections and sampled against `6793c7b`.
Corrected: N16 (an intent carries a consent receipt; a waiting question has no record); X1 and X28
(`sandbox_kind` and `SandboxDenied` are in the RFCs, not on design pages only); R4 (the journal has
outcome forms that could end the call, and no text that uses them); the sentence that the
predecessor's harness "can retire permanently" is in issue #1, and in no file of the repository.
Added: X23 to X34, and the predecessor's failures in G.
