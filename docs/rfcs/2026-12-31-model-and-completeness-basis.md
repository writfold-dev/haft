# RFC 1: Master Mathematical Model ($\mathcal{M}_{\text{haft}}$) & 24-Task Executable Completeness Basis (`T01–T24`)

- **Status:** Accepted
- **Date:** 2026-12-31
- **Owner:** Tarek Nawara
- **Axioms:** `M1–M3`, `H1–H7`
- **Basis Tasks:** `T01–T24` (`24/24` at $k \le 3$ under closures `C1–C5`)

---

## 1. Honest Post-Mortem of `writfold-agent`: Why 273k LOC Distills to ~23,500 Prod SLOC

Across the five harness-related crates in the legacy `writfold` monorepo, Rust line count reached **273,306 LOC** (`248,093` `src/` LOC + `24,752` `tests/` LOC):

| Legacy Crate in `writfold` | Total `.rs` LOC | `src/` LOC | `tests/` LOC | Legacy Role |
| :--- | ---: | ---: | ---: | :--- |
| `apps/writfold-agent` | **162,759** | 150,729 | 11,569 | Binary, 16 tools, `CorePolicy` (`writfold-kb` bridge), Monty `compose`, OAuth/providers, journal, `Present` TUI |
| `crates/writfold-harness-view` | **54,795** | 44,826 | 9,969 | `Scene`, modal boxes, `/show-plan`, `/usage`, `/goal`, Markdown, statusline |
| `crates/writfold-harness` | **52,156** | 49,353 | 2,803 | `Engine`, 17 policy-site state machines, `Agent`, mail, authority, approvals, goal/plan |
| `crates/writfold-syntax` | **2,130** | 2,068 | 62 | Pure lexical 8-class code highlighting spans |
| `crates/writfold-cells` | **1,466** | 1,117 | 349 | Pure integer row placement, cut, sticky header, track/window laws |
| **Total** | **273,306** | **248,093** | **24,752** | *(Plus 292k LOC of `writfold-kb` + `writfold-core` + `writfold-index`)* |

To keep `cargo-tauten check` passing, `writfold` required two checked-in ratchet files (`tauten-structure-ratchet.toml` and `tauten-modules-ratchet.toml`) quarantining a 48/93-module cycle and four massive god-objects:
- `Engine` (**48 fields, 374 inherent methods**; `Agent`: 42 fields; `Event`: 51 variants; `View`: 42 variants)
- `Present` (**70 fields, 205 inherent methods**, including 11 flat `Option<Modal>` fields and 20 boolean synchronization flags)
- `Scene` (**38 fields, 95 inherent methods**, duplicating `Engine` state across a 42-variant `View` delta bus)
- `CorePolicy` (**29 fields, 65 inherent methods**, bridging 17 synchronous/async KB policy sites inside the turn loop)

### 1.1 The Four Structural Mistakes Fixed Permanently in `haft`

1. **Separating Epistemic Governance into [`tally`](https://github.com/writfold-dev/tally):** Half of `Agent`'s 42 fields and ~68k `src/` LOC existed solely to track in-process KB obligations across 17 internal turn-loop consultation sites. `tally` now enforces epistemic pins and mechanical gates cleanly at two non-bypassable OS/Git membranes (`tally box` + `tally seal`), communicating with `haft` exclusively over external JSONL (`tally packet --jsonl` and `< 15 ms` `tally hook`).
2. **Replacing 16 Rebuilt Tools (29.3k LOC) with a 4-Primitive Toolset + Workshop Peers:** `haft` gives the model **four orthogonal primitives** (`read`, `patch`, `exec`, `agent`) and composes with **`kerf`** (concrete-syntax refactoring), **`rg`/`fd`**, **`seam`** (diff review & hunk staging), **`strop`** (modal editor), **`stride`/`reel`/`gauge`**, and **`gripsack`**.
3. **Retiring the Embedded Monty/Starlark `compose` Guest (~6.5k LOC):** Inside `tally box`, tool subprocesses already run in an OS `bwrap` + seccomp candidate worktree $W_{\text{cand}}$ with `.git` and `.tally` mounted read-only. Multi-file structural edits use **`kerf`** and `exec` directly inside the sandbox, eliminating an entire guest-VM attack surface and dual staging model.
4. **Replacing Triple State (`Engine` $\to$ `View` $\to$ `Scene` $\to$ `Present`) with Factored Sum/Product Algebra:** `haft` factors state into five small components ($\le 16$ fields each), models all overlays as **one closed `Overlay` sum type**, and computes `haft_view::render(&SessionState, &UiState, Size) -> LaidFrame` as a pure function with zero intermediate `Scene` state.

### 1.2 Clean-Slate Cut & Distillation Table (`248k src LOC` $\to$ `~23,500 prod SLOC`)

| Legacy Subsystem in `writfold` | Old `src/` LOC | Disposition in `haft` | New Owner / Replacement |
| :--- | ---: | :--- | :--- |
| `core_policy/`, `authority_table/`, 17-site `engine/{judge,owed,standings,goal}`, `/show-plan`, `/goal`, `/reports`, `tools/{kb,commit,deliver}` | ~68,000 | **EXCLUDED 100%** | **`tally`** (`tally box`, `tally packet`, `tally hook`, `tally seal`) |
| Custom `tools/{edit,search,ignored,trees,beyond}`, built-in `/diff` viewer | ~26,000 | **COLLAPSED 90%** | 4-primitive toolset (`read`, `patch`, `exec`, `agent`) + **`kerf`**, **`rg`/`fd`**, **`seam`**, **`strop`** |
| `compose/` (Monty/Starlark guest VM, worker, markers, proposals) | ~6,500 | **EXCLUDED 100%** | **`kerf`** concrete-syntax splice + `exec` inside `tally box` |
| Duplicated `Engine` $\leftrightarrow$ `View` $\leftrightarrow$ `Scene` & 70-field `Present` | ~95,000 | **COLLAPSED 80%** | 5 factored state structs + closed `Overlay` sum + pure `render(&SessionState, &UiState, Size)` |
| `writfold-cells` + Lean `Cells.*`, `Owner.lean`, `Place`, `StreamReader` journal, Tokio+`rustls` SSE shell, Swiss Grid palette + lexical `syntax` | ~52,500 | **DISTILLED 100%** | Clean 6-crate workspace (**`~23,500` prod SLOC, 4 provider wires, zero Tauten ratchets**) |

---

## 2. Physical Substrates, Adversaries & Host Assumptions

```text
  SUBSTRATE 4: Human Visual & Motor Terminal Surface (H_tty on /dev/tty)
  * Finite integer cell grid (C x R); oculomotor reading fixation; async keystroke arrival with kernel queue lag.
  * Zero-retyping /dev/tty handoffs (ColletLoc -> strop, UnifiedPatch -> seam, JSONL -> stride, PTY recall -> reel).
         |                                                                       ^
         | Timestamped Raw Events (key came_after, mouse, resize)                | Synchronized ANSI Row/Scroll Diffs (< 1 ms echo)
         v                                                                       |
  +------------------------------------------------------------------------------+-------------------------------------------+
  |                                    PURE MEALY HARNESS KERNEL & PORT DRIVERS (effects = [])                               |
  |                         step : (SessionState x UiState) x Event  --->  (SessionState' x UiState') x List<Effect>         |
  +------+-----------------------------------+-----------------------------------+-------------------------------------------+
         | Canonical Provider Request        | Scoped Tool / Child / Hook        | Intent-Before-Dispatch & Turn DAG Append
         v (HTTPS / SSE over rustls)         v (PGID pipes, bwrap / tally hook)  v (atomic write + fsync; lock-free follow)
  +------+------------------------+   +------+-------------------------+   +-----+-------------------------------------------+
  | SUBSTRATE 1: Multi-Provider   |   | SUBSTRATE 2: Bounded Execution |   | SUBSTRATE 3: Durable Branchable Transcript      |
  | Stochastic Token Stream       |   | & Subagent Runtime (T_exec)    |   | & Context Store (S_tx)                          |
  | (L_LLM: OpenAI/Astra,         |   | * Child PGIDs, streaming pipes |   | * Append-only Turn/Event DAG (fork/rewind/cut)  |
  |  Anthropic, Gemini, Chat)     |   | * Subagent tree + mailboxes    |   | * Exact byte & provider-reported token ledger   |
  | * Interleaved thought/text/   |   | * External `tally` JSONL seam  |   | * Crash-safe Intent -> Outcome | Uncertain      |
  |   tool deltas, cache, 429/400 |   |   (`packet`, `hook`, `box`)    |   | * Content-addressed SHA-256 blob deduplication  |
  +-------------------------------+   +--------------------------------+   +-------------------------------------------------+
```

### 2.1 The Four Irreducible Physical Substrates

1. **Substrate 1 — Multi-Provider Stochastic Token Stream ($\mathcal{L}_{\text{LLM}}$):**
   Remote stateless conditional generator $P(y \mid x_{\le W})$ over HTTPS/TLS (`rustls`) Server-Sent Events (SSE). Emits arbitrarily chunked TCP byte segments containing interleaved reasoning deltas + opaque cryptographic replay tokens (Anthropic `signature`, Gemini `thoughtSignature`, OpenAI `encrypted_content`), assistant text deltas, streamed JSON tool-call fragments, prompt-cache hit/write counters, rate-limit window headers, and terminal stop reasons (`EndTurn | ToolUse | MaxTokens | Refusal | Error`) across four incompatible wire dialects (`openai_responses`, `anthropic_messages`, `gemini_stream`, `openai_chat`).
2. **Substrate 2 — Bounded Tool & Subagent Execution Runtime ($\mathcal{T}_{\text{exec}}$):**
   Local OS child process groups (`setpgid`), non-blocking stdout/stderr pipes, bounded parallel tool batches, recursive subagent sessions with attenuated budgets and FIFO mailboxes, and clean external process/JSONL boundaries into `tally`, `kerf`, `rg`/`fd`, and `gripsack`.
3. **Substrate 3 — Durable Branchable Transcript & Context Store ($\mathcal{S}_{\text{tx}}$):**
   Machine-local append-only DAG stored at `$XDG_STATE_HOME/haft/sessions/<id>.jsonl` plus a SHA-256 content-addressed blob sidecar (`$XDG_STATE_HOME/haft/blobs/`). Must survive `SIGKILL` / power loss without record tearing or double execution, preserve every `rewind` / `fork` branch without truncation, and project bounded prompt windows across compaction cuts (`Cut(κ)`) while keeping 100% of pre-cut nodes inspectable locally.
4. **Substrate 4 — Human Visual & Motor Terminal Surface ($\mathcal{H}_{\text{tty}}$):**
   Explicit `/dev/tty` file descriptor (decoupled from piped `stdin`/`stdout`) rendering onto a finite integer grid $(C \times R)$ across `Truecolor | Ansi256 | Ansi16 | NoColor`, `UTF-8 | ASCII`, and widths `40..300`, governed by oculomotor stability and motor-echo latency laws.

### 2.2 Concrete Adversaries (`A1–A8`)

| ID | Adversary | Concrete Physical Failure Mode Defeated |
| :--- | :--- | :--- |
| **`A1`** | **Packet-Boundary & Mid-Construct Stream Splits** | OS `read(2)` splits a UTF-8 sequence, SSE `data:` frame, or JSON escape across TCP packets; unclosed Markdown `**` or pipe tables cause rows above the cursor to re-wrap and bounce on every token. |
| **`A2`** | **Typeahead / Stale-Frame Consent Hijack** | Operator presses `Enter` to send a prompt 10 ms *after* a child raises an `OUTSIDE` permission box, inadvertently approving it before the frame hit the glass. |
| **`A3`** | **Orphaned Tool-Call / HTTP `400` Wedge** | Operator presses `Esc` (or a tool times out/crashes) mid-batch; recording `tool_use` without a matching `tool_result` permanently wedges every subsequent API turn with HTTP `400`. |
| **`A4`** | **Crash-Replay Double Execution** | Process dies after spawning a mutating `exec`/`patch` call but before recording its outcome; naive journal replay executes the mutation twice. |
| **`A5`** | **Cross-Provider Signature & Token Corruption** | Switching mid-session from OpenAI/Anthropic to Gemini forwards foreign opaque thought signatures (`HTTP 400`), or local BPE guesses hide imminent context overflow / fake `0` cache hits. |
| **`A6`** | **Destructive Rewind & Amnesiac Compaction** | Rewinding a turn truncates the abandoned branch forever, or compaction drops active `tally` obligations and erases pre-cut tool outputs from `Ctrl+O`. |
| **`A7`** | **Terminal Escape / Bidi Injection & Gutter Copy Poisoning** | Untrusted output injects `\x1b]52;...` (clipboard hijack) or `\u{202e}` (Trojan Source bidi override), or selecting wrapped code copies `│` gutters and hard-wrap newlines. |
| **`A8`** | **Zombie Subprocess & Idle Polling Drain** | Cancelling a turn leaves grandchild processes holding Cargo/Git locks, or an idle TUI wakes 12–200 times/sec draining battery. |

### 2.3 Explicit Host Assumptions (`AH1–AH4`)

- **`AH1` (POSIX Atomic Append & TTY Readiness):** Appending length/newline-framed JSONL records + `fsync(2)` + atomic `rename(2)` preserves prefix durability on crash; `poll(tty_fd, 0)` on Linux `/dev/tty` accurately reports unread input readiness without blocking.
- **`AH2` (Process-Group Signalling):** Spawning tool children with `setpgid(0, 0)` allows `killpg(pgid, SIGTERM/SIGKILL)` to reap the descendant tree unless a child creates an outer session outside sandbox containment.
- **`AH3` (Monotonic Host Clock):** `CLOCK_MONOTONIC` is non-decreasing within a boot; wall-clock `CLOCK_REALTIME` (`at`) is untrusted for state-machine ordering and used strictly for archival display.
- **`AH4` (Terminal Emulator Grid Contract):** Printable ASCII occupies 1 cell; the terminal honors `CSI` cursor/erase/scroll margins (`DECSTBM`) and synchronized updates (`DECSET 2026`, falling back cleanly to row-diff writes otherwise).

---

## 3. Core Algebraic Objects & Factored Mealy Architecture

### 3.1 Append-Only Transcript DAG ($\mathcal{G} = (V, \text{parent}, h, K)$)

Each node $v \in V$ is an immutable, content-addressed `TurnNode`:

$$v ::= \mathsf{UserPrompt}(P) \mid \mathsf{ModelStep}(M) \mid \mathsf{ToolBatch}(B) \mid \mathsf{SubagentMerge}(S) \mid \mathsf{HostNote}(N) \mid \mathsf{Cut}(\kappa)$$

- $\text{parent} : V \rightharpoonup V$ forms a rooted tree per session; $h \in V$ is the active leaf cursor.
- **Canonical Provider-Agnostic `ModelItem` IR:**
  $$\mathsf{ModelItem} ::= \mathsf{Thought}\{\text{summary}: \text{Str},\ \text{sig}: \text{Option}\langle\text{ProviderSig}\rangle\} \mid \mathsf{Text}(\text{Str}) \mid \mathsf{Call}\{\text{id}: \text{CallId},\ \text{tool}: \text{ToolKind},\ \text{args}: \text{JsonBytes}\} \mid \mathsf{Refusal}(\text{Str})$$
  where $\text{ProviderSig} = (\text{provider\_id},\ \text{wire\_kind} \in \{\text{Responses}, \text{Anthropic}, \text{Gemini}, \text{Chat}\},\ \text{opaque\_bytes})$.
- **Compaction Cut ($\kappa$):** $\kappa = (\text{cut\_ancestor}: V,\ \text{summary}: \text{Str},\ \text{tally\_packet}: \text{Option}\langle\text{Str}\rangle)$.
- **Active Prompt Projection ($\mathsf{project\_ctx}$):** Total pure function $\mathsf{project\_ctx}(\mathcal{G}, h, \text{target\_wire}) \to \text{List}\langle\text{WireMsg}\rangle$ walking $h \to \text{root}$, stopping at the nearest $\mathsf{Cut}(\kappa)$ on $\text{ancestors}(h)$, retaining `ProviderSig` iff `sig.wire_kind == target_wire`, and ensuring every ancestor `Call(c_i)` pairs 1:1 with its recorded or synthesized `Interrupted | Uncertain` `ToolResult(c_i)`.

### 3.2 Orthogonal Factored State Space ($\Sigma = \Sigma_{\text{session}} \times \Sigma_{\text{ui}}$ — Zero God-Objects)

Every state struct obeys Tauten's `max_struct_fields = 16` and `max_inherent_methods = 24` ceilings with zero ratchets:

1. **$\Sigma_{\text{dag}}$ (`TranscriptDag`):** Immutable node arena $V$, active leaf cursor $h$, branch bookmarks, and `Reported(u64) | Unknown` token/cache/byte ledger.
2. **$\Sigma_{\text{turn}}$ (`FleetTurnMachine`):** `BTreeMap<AgentId, AgentTurn>` where each `AgentTurn` holds `(Phase, BatchSlots, FuelBudget, LiveStreamBuffer, CancelState)`.
3. **$\Sigma_{\text{consent}}$ (`ConsentQueue`):** FIFO queue of `PendingConsult` (`HookConsult(ConsultToken) | OperatorBox { id, drew, shown, gave, digest }`) governed by `haft_kernel::surface::owner`.
4. **$\Sigma_{\text{editor}}$ (`PromptComposer`):** UTF-8 grapheme `Draft`, folded `PasteChip` table (`paste N · kind · K lines`), `@path:L1-L2` & picture attachments, cross-session recall cursor, and mid-turn `SteerQueue`.
5. **$\Sigma_{\text{view}}$ (`ViewportState`):** Logical scroll anchor `Anchor ::= FollowEnd | At(Place)`, `Selection : Option<(Place, Place)>`, monotonic active-turn fleet column widths `TurnWidths`, and **one closed sum type** for all mutually exclusive overlays:
   $$\mathsf{Overlay} ::= \mathsf{None} \mid \mathsf{SlashMenu}(\dots) \mid \mathsf{PathPicker}(\dots) \mid \mathsf{Pager}(\dots) \mid \mathsf{AgentInspector}(\text{AgentId}) \mid \mathsf{ModelEffort}(\dots) \mid \mathsf{TreeRewind}(\dots) \mid \mathsf{Usage}(\dots) \mid \mathsf{Login}(\dots)$$

### 3.3 Pure Mealy Reducer, Exact Sleep & Reified Effect Algebra

$$\mathsf{step} : (\Sigma_{\text{session}} \times \Sigma_{\text{ui}}) \times \mathsf{Event} \longrightarrow (\Sigma_{\text{session}}' \times \Sigma_{\text{ui}}') \times \text{List}\langle\mathsf{Effect}\rangle$$

$$\mathsf{due} : (\Sigma_{\text{session}} \times \Sigma_{\text{ui}}) \longrightarrow \text{Option}\langle\text{MonoMs}\rangle$$

$$\begin{aligned}
\mathsf{Effect} ::=\ &\mathsf{JournalAppend}(\text{Seq}, \text{JournalEntry}, \text{MustSync}) \mid \mathsf{OpenProviderStream}(\text{ReqId}, \text{WireReq}) \mid \mathsf{CancelStream}(\text{ReqId}) \\
\mid\ &\mathsf{SpawnTool}(\text{CallId}, \text{ToolSpec}) \mid \mathsf{KillTool}(\text{CallId}) \mid \mathsf{RunHook}(\text{ConsultToken}, \text{HookPayload}) \\
\mid\ &\mathsf{PaintFrame}(\text{FrameId}, \text{FramePlan}) \mid \mathsf{CopyClipboard}(\text{CopyPayload}) \mid \mathsf{LendTty}(\text{HandoffCmd}) \mid \mathsf{EmitJsonl}(\text{MachineRec})
\end{aligned}$$

---

## 4. Meta-Axioms (`M1–M3`) & Seven Orthogonal Domain Axioms (`H1–H7`)

### 4.1 Meta-Axioms
- **`M1` (Completeness at $k \le 3$):** Every workflow in `docs/basis/tasks.toml` (`T01–T24`) resolves in $\le 3$ typed stages across `haft` $\cup$ `tally` $\cup$ Collet (`seam`, `stride`, `reel`, `gauge`) $\cup$ `strop` $\cup$ `kerf` $\cup$ `gripsack` $\cup$ `duckdb`, verified mechanically by `tests/basis.rs` BFS + Tier-1 deletion irredundancy.
- **`M2` (CRUD & Closures C1–C5):** Sessions, branches, credentials, and blobs have complete Construct / Observe (`--jsonl`) / Restore (`resume`, `/tree`) / Delete (`gc`, `logout`) lifecycles; surfaces obey Zero-Scraping (**C1**), Zero-Retyping (**C2**), $< 2\text{ ms}$ p99 keystroke echo (**C3**), pure read-only observation (**C4**), and Reified Effects + `#[tauten::persisted]` wire schemas (**C5**).
- **`M3` (Faithfulness):** Proofs run directly over shipped Ring 0 Rust (via Charon/Aeneas + `Tauten.Calibrate` or 1:1 compiled Lean `layout-calc` differential lock), modeling partial chunks, `Esc` aborts, consent timing, and torn `Uncertain` crash states honestly.

### 4.2 Seven Orthogonal Domain Axioms (`H1–H7`)

1. **`H1` — Monotonic Stream & Viewport Stability (Zero Reflow Jitter):**
   - Closed blocks (`open == false`) never mutate at fixed width $W$.
   - Construct-Close Markdown renders literal delimiters for unclosed inline spans and tables until closed, guaranteeing **zero upward row mutation** inside an open streaming block.
   - Running `Exec` calls display a fixed 4-row output tail; chrome below the prompt holds constant height; fleet column widths satisfy $w_t \le w_{t+1}$ within an active turn; scrolling obeys `Cells.Sticky` (`bodyStart = top + stickyRows`, 2-row arrival clearance); width resize $W_1 \to W_2$ preserves `Place = (BlockId, Part, ByteOffset)` and active selection bytes.
2. **`H2` — Non-Suspending Input-to-Paint Causality, Frame-Stamped Consent & Zero-Idle Wake:**
   - `step` and `render` run synchronously on the single screen-owner thread (`effects = []`, `#[tauten::non_suspendable]` across `.await`), achieving $p_{50} < 1\text{ ms}$, $p_{99} < 2\text{ ms}$ echo.
   - Keystroke $k$ with unread-poll lower-bound `came` routes to `OperatorBox(id)` **iff** the writer thread confirmed `wrote(frame_n, t_gave)` for a frame focusing `id` and `t_gave <= came` (`box_seen_first`, `older_never_answers`), plus 1,000 ms / 300 ms settle and post-box `Enter` bounce suppression (`enter_after_a_box_is_dropped`).
   - At idle (no active turn timer or consent guard), `due(state) == None` (`0` wakeups/sec).
3. **`H3` — Append-Only Transcript DAG & Constant-Complement Rewind / Compaction:**
   - Every prompt, model step, tool outcome, steer return, `rewind`, `fork`, and `Cut(κ)` appends to $\mathcal{G}$—zero history nodes are ever overwritten or truncated.
   - `rewind(v)` and `fork(v)` satisfy $\text{ancestors}(\mathcal{G}', v) = \text{ancestors}(\mathcal{G}, v)$ while keeping sibling branches reachable in `/tree` and `haft sessions --tree --jsonl`.
   - Compaction `Cut(κ)` shrinks $\mathsf{project\_ctx}(\mathcal{G}, h)$ while preserving 100% of pre-cut nodes in $\mathcal{G}$ for `Ctrl+O` inspection, `/find`, and `PRE-CUT` sticky badges.
4. **`H4` — Provider-Agnostic Canonical Turn IR, Chunk-Split Homomorphism & Honest Accounting:**
   - Every streaming SSE/JSON-delta framer $F$ satisfies $F(a \mathbin{+\!\!+} b, s) = F(b, F(a, s))$ for all byte splits $a, b$.
   - All four provider wire codecs round-trip through canonical `TurnNode`s: same-wire turns preserve opaque reasoning signatures and cache breakpoints; cross-provider switches strip foreign `ProviderSig` bytes cleanly without HTTP `400`.
   - Token, cache-hit, and quota figures carry `Reported(u64) | Unknown` provenance (never local BPE guesses or `0` for `Unknown`).
5. **`H5` — Intent-Before-Dispatch Crash Safety, Batch Well-Bracketedness & Bounded Cancellation:**
   - No side-effecting tool or child starts until `JournalAppend(Intent(call_id, spec_sha), MustSync)` completes and any required `ConsultToken` passes (`dispatch_needs_pass`). On crash recovery, an open `Intent` without `Outcome` reconciles to `Uncertain` and **never re-executes automatically**.
   - Every `ModelStep` emitting `Call(c_1..c_m)` is paired along every execution, timeout, refusal, `Esc`, steer, or crash path with an exact bijection of `Result(c_1..c_m)` before the next provider request leaves (`batch_well_bracketed`).
   - Child subagents obey `fuel(child) <= remaining_fuel(parent)`; `Esc` triggers immediate `CancelStream` + `killpg`; parked mid-turn steering drafts return losslessly to `Draft` on `TakeBack`.
6. **`H6` — Sanitized Display, Gutter-Free Copy & Universal Look-Plate Coherence:**
   - Every untrusted string is sanitized of C0/C1/ESC/DEL/bidi codepoints before width measurement or layout (`INV-GRID`).
   - `Selection::text` (`cut_joins`) copies clean logical source lines across soft wraps without gutters, line numbers, child prefixes, or fold banners, restoring tabs in code/output.
   - Every screen uses only `SemanticTokens` and passes `FrameAuditor` (`INV-GRID`, `INV-KEYCAP`, `INV-ALIGN`, `INV-CONTRAST >= 4.5:1`, `INV-ACCENT`, `INV-NO-COLOR`) across 4 palettes × 6 widths (`48..140`).
7. **`H7` — Zero-Scraping Machine Plane & Zero-Retyping Workshop Composition ($\mathcal{H} \leftrightarrows \mathcal{M}$):**
   - `haft run --jsonl`, `haft sessions --jsonl`, `haft show --jsonl`, `haft usage --jsonl`, and `haft locs` emit one `#[tauten::persisted]` JSON object per line (`Stream<Rec<s>>`, integer `_ms`/`_bytes`/`_bps`, zero outer array envelope).
   - `tally` composes strictly via external JSONL/CLI seams (`tally packet --jsonl`, `tally hook`, `tally box`, `tally seal`) with zero internal crate/SQLite coupling.
   - Interactive handoffs lend `/dev/tty` (`LendTty`, emitting `Event::Back` consent reset on return) directly to `strop` and `seam` with zero retyping.

---

## 5. Mandatory Degenerate-Harness Stress Tests (Why `pi` & Generic Wrappers Fail `H1–H7`)

Every axiom `H1–H7` is falsifiable and rejects concrete defects observed daily in `pi` and generic Node/Ink/ratatui agent CLIs:

| Concrete Defect / Degenerate Implementation | Violated Axiom | Mechanical Gate That Rejects It |
| :--- | :--- | :--- |
| Re-parsing an open Markdown table or bold span on every SSE token so rows above the cursor re-wrap and bounce scroll anchor (`pi` streaming jitter) | **`¬H1`** | `construct_close_no_upward_mutation` proptest + `Cells.Sticky` (`S5 zero_jitter_stability`) |
| Sharing an async runtime thread with JSON/hook I/O or routing buffered `Enter` (`came < t_gave`) into a newly drawn approval box (`pi` lag & typeahead hazard) | **`¬H2`** | `TAU-A008` (`#[tauten::non_suspendable]`), Lean `older_never_answers` & `enter_after_a_box_is_dropped`, `ScreenStamp.tla`, idle `due == None` test |
| Truncating the session JSON array on rewind or replacing pre-compaction messages in-place so `Ctrl+O` loses prior reads (`pi` opaque compaction) | **`¬H3`** | Lean `rewind_preserves_ancestors` & `cut_preserves_dag` + Crash/Journal append-only invariant |
| Forwarding Anthropic `signature` or OpenAI `encrypted_content` on a mid-session switch to Gemini (`HTTP 400`), or printing `0` cached tokens when unreported | **`¬H4`** | Lean `foreign_sig_stripped`, Kani SSE/JSON chunk-split homomorphism, `Reported \| Unknown` plate checks |
| Cancelling a 3-call tool batch on `Esc` and sending the next user prompt with only 1 `tool_result` (`HTTP 400` session wedge), or re-running an unclosed call after `SIGKILL` | **`¬H5`** | Lean `batch_well_bracketed`, `TurnCancel.tla` (`NoOrphanToolCall`), `MemJournal::explore_cuts` crash suite |
| Drag-selecting wrapped code and copying `│ ` gutters + hard line breaks, or painting `#EAB642` yellow text directly onto a light `#FAFAFB` terminal (`1.8:1` contrast) | **`¬H6`** | Lean `cut_joins` + `FrameAuditor` (`INV-CONTRAST >= 4.5:1` on Cotton Paper, `INV-GRID`, `INV-NO-COLOR`) |
| Wrapping `haft sessions --json` in `{"sessions": [...]}` requiring `jq -c '.sessions[]'` before `stride pick` ($k = 4 > 3$), or embedding a custom SQLite KB | **`¬H7`, `¬M1`** | `tests/basis.rs` ($k \le 3$ BFS without `jq`), `tauten-persisted.lock`, `check_architecture.py` |

---

## 6. Ownership Ladder & CLI / Interactive Surface

Applying `world-first-modeling` Step 4 (Own vs Present vs Bridge vs Borrow):

| Rung | Subsystems & Exact Rationale |
| :--- | :--- |
| **4. Own (`haft`)** | Monotonic terminal turn surface (`/dev/tty`), frame-stamped consent (`Owner`), Construct-Close Markdown, append-only Transcript DAG + `fsync` Intent journal, 4-wire canonical `ModelItem` codecs, 4-primitive tool/subagent runtime (`read`, `patch`, `exec`, `agent`), and `--jsonl`/`locs` emitters (`T01–T12`, `T17`, `T18`, `T21`, `T22`). |
| **3. Present** | Render external `tally packet --jsonl` start/cut blocks and external `tally hook` 4-part refusal receipts (`T10`, `T14`, `T15`) from documented JSONL schemas—never parsing human prose. |
| **2. Bridge** | `LendTty` `/dev/tty` handoffs to `strop` (`collet.loc.v1`) and `seam` (`UnifiedPatch`), verified by `haft doctor` (`T17`, `T18`). |
| **1. Borrow** | `tally` (`box`, `seal`, `gate`, `why`), `collet` (`seam`, `stride`, `reel`, `gauge`), `strop`, `kerf`, `gripsack` (`grip run`), `duckdb`, `rg`/`fd`/`sd` (`T05`, `T09`, `T13`, `T16`, `T19`, `T20`, `T23`, `T24`). |

### Orthogonal CLI Subcommands (`crates/haft-view`)
1. `haft [PROMPT]` — Launch interactive `/dev/tty` session in current project (with optional `--model`, `--effort`, `--mode`, `--stdin-attachment`).
2. `haft resume [SESSION_ID | --last | --stdin-jsonl]` — Reconcile journal (`Uncertain` crash check) and resume at active leaf or picked branch node.
3. `haft run --prompt TEXT [--jsonl]` — Deterministic non-interactive headless execution streaming `Rec<TurnEvent>` JSONL.
4. `haft sessions [--tree] [--jsonl]` — List worktree or machine sessions and branch cursors (`Stream<Rec<SessionMeta>>`).
5. `haft show <SESSION_ID> [--node NODE_ID] [--jsonl]` — Stream immutable transcript blocks of a session/branch (`Stream<Rec<TranscriptBlock>>`).
6. `haft usage [--since DATE] [--jsonl]` — Emit provider-reported token, cache, and quota ledger (`Stream<Rec<UsageLedger>>`).
7. `haft locs <SESSION_ID>` — Emit structured `collet.loc.v1` citations/diagnostics from the latest turn or session.
8. `haft login [PROVIDER]` / `haft logout <PROVIDER>` — Manage `0600` OAuth PKCE & API-key credentials (`--api-key-stdin`, never argv secrets).
9. `haft gc [--older-than DAYS] [--dry-run] [--jsonl]` — Reclaim unreferenced content-addressed blobs and expired closed sessions cleanly (`M2` Delete closure).
10. `haft doctor [--jsonl]` — Verify `/dev/tty`, terminal capabilities, `0600` credential permissions, and optional workshop peers (`tally`, `strop`, `seam`, `kerf`, `rg`).

---

## 7. Executable Completeness Basis (`T01–T24` at $k \le 3$)

The complete typed operator graph lives in [`docs/basis/tools.toml`](../basis/tools.toml) and the 24 daily coding-agent workflows live in [`docs/basis/tasks.toml`](../basis/tasks.toml). `tests/basis.rs` (`effects = []`, `#![forbid(unsafe_code)]`) embeds both files via `include_str!` and enforces:
1. **Carrier hygiene:** Zero untyped carriers (`""`, `"None"`, `"Any"`, `"SchemaJSON"`).
2. **Real shortest-path BFS:** Every task `T01–T24` reaches `goal_carrier` from `start_carrier` in `dist <= 3` using only closure-clean operators (`!scrapes_structured_prose && !requires_retype && !violates_c4`), and its declared `witness` chain type-checks end-to-end.
3. **100% Tier-1 Irredundancy:** Removing any of the 7 owned `tier = "tier1"` instrument families (`haft_turn`, `haft_composer`, `haft_model`, `haft_dag`, `haft_fleet`, `haft_handoff`, `haft_jsonl`) causes $\ge 1$ catalogue workflow in `T01–T24` to fail reachability:
   - Delete `haft_turn` $\implies$ `T01, T02, T03, T04, T05, T12, T13, T14, T15, T20, T21` FAIL.
   - Delete `haft_composer` $\implies$ `T03, T04` FAIL.
   - Delete `haft_model` $\implies$ `T06` FAIL.
   - Delete `haft_dag` $\implies$ `T08, T09, T10` FAIL.
   - Delete `haft_fleet` $\implies$ `T11` FAIL.
   - Delete `haft_handoff` $\implies$ `T16, T17, T18, T19` FAIL.
   - Delete `haft_jsonl` $\implies$ `T07, T09, T22, T23` FAIL.

---

## 8. Clean-Slate Anti-Relapse & Decommissioning Map

Because `haft` starts on a clean slate alongside `writfold-dev/tally` (allowing the `writfold` monolith to archive cleanly once both reach 1.0), decommissioning enforcement runs forward from commit 1:
- **`scripts/check_architecture.py` bans forbidden legacy modules & dependencies:** Rejects any crate or module named `core_policy`, `compose`, `monty`, `starlark`, `show_plan`, `goal`, `reports`, any `tally-*` or `rusqlite` Cargo dependency, and any `tauten-*-ratchet.toml` or `tauten-baseline.json` file.
- **Closing M5 Coherence Audit:** Before tagging `v1.0.0`, M5 executes a full-repository coherence, SLOC (`<= 23,500` prod SLOC), zero-ratchet, and `24/24` basis-irredundancy audit so zero dead diagnostic codes, unverified claims, or superseded specs exist anywhere in `main`.
