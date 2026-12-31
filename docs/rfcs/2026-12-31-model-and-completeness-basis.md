# RFC 1: Master Mathematical Model ($\mathcal{M}_{\text{haft}}$) & 26-Task Executable Completeness Basis (`T01–T26`)

- **Status:** Accepted (Clean-Slate 1.0 Baseline — Pre-M1 Bootstrap)
- **Date:** 2026-12-31
- **Owner:** Tarek Nawara
- **Axioms:** `M1–M3`, `H1–H7`
- **Basis Tasks:** `T01–T26` (`26/26` at $k \le 3$ under closures `C1–C5`, `7/7` Tier-1 family & `27/27` operator irredundancy)

---

## 1. Honest Post-Mortem of `writfold-agent`: Why 273,306 LOC Distills to ~20k–30k Prod SLOC

Across the five harness-related crates in the legacy `writfold` monorepo, Rust line count reached **273,306 total `.rs` LOC** (`248,093` `src/` LOC + `24,752` `tests/` LOC + `461` `benches/` & `build.rs` LOC):

| Legacy Crate in `writfold` | Total `.rs` LOC | `src/` LOC | `tests/` LOC | `benches/` & `build.rs` | Legacy Role |
| :--- | ---: | ---: | ---: | ---: | :--- |
| `apps/writfold-agent` | **162,759** | 150,729 | 11,569 | 461 | Binary, 16 tools, `CorePolicy` (`writfold-kb` bridge), Monty `compose`, OAuth/providers, journal, `Present` TUI |
| `crates/writfold-harness-view` | **54,795** | 44,826 | 9,969 | 0 | `Scene`, modal boxes, `/show-plan`, `/usage`, `/goal`, Markdown, statusline |
| `crates/writfold-harness` | **52,156** | 49,353 | 2,803 | 0 | `Engine`, 17 policy-site state machines, `Agent`, mail, authority, approvals, goal/plan |
| `crates/writfold-syntax` | **2,130** | 2,068 | 62 | 0 | Pure lexical 8-class code highlighting spans |
| `crates/writfold-cells` | **1,466** | 1,117 | 349 | 0 | Pure integer row placement, cut, sticky header, track/window laws |
| **Total** | **273,306** | **248,093** | **24,752** | **461** | *(Plus ~292k LOC of `writfold-kb` + `writfold-core` + `writfold-index`)* |

To keep `cargo-tauten check` passing, `writfold` required two checked-in ratchet files (`tauten-structure-ratchet.toml` and `tauten-modules-ratchet.toml`) quarantining a 48/93-module cycle and four massive god-objects:
- `Engine` (**48 fields, 374 inherent methods**; `Agent`: 42 fields; `Event`: 51 variants; `View`: 42 variants)
- `Present` (**70 fields, 205 inherent methods**, including 11 flat `Option<Modal>` fields and 20 boolean synchronization flags)
- `Scene` (**38 fields, 95 inherent methods**, duplicating `Engine` state across a 42-variant `View` delta bus)
- `CorePolicy` (**29 fields, 65 inherent methods**, bridging 17 synchronous/async KB policy sites inside the turn loop)

### 1.1 The Four Structural Mistakes Fixed Permanently in `haft`

1. **Separating Epistemic Governance into [`tally`](https://github.com/writfold-dev/tally):** Half of `Agent`'s 42 fields and ~68k `src/` LOC existed solely to track in-process KB obligations across 17 internal turn-loop consultation sites. `tally` now enforces epistemic pins and mechanical gates cleanly at two non-bypassable OS/Git membranes (`tally box` + `tally seal`), communicating with `haft` exclusively over optional external JSONL (`tally packet --jsonl` and `< 15 ms` `tally hook`).
2. **Replacing 16 Rebuilt Tools (29.3k LOC) with a 4-Primitive Toolset + Workshop Peers:** `haft` gives the model **four orthogonal primitives** (`read`, `patch`, `exec`, `agent`) and composes with **`kerf`** (concrete-syntax refactoring), **`rg`/`fd`**, **`seam`** (diff review & hunk staging), **`strop`** (modal editor), **`stride`/`reel`/`gauge`**, and **`gripsack`**.
3. **Retiring the Embedded Monty/Starlark `compose` Guest (~6.5k LOC):** Inside `tally box`, tool subprocesses already run in an OS `bwrap` + seccomp + PID-namespace candidate worktree $W_{\text{cand}}$ with `.git` and `.tally` mounted read-only. Multi-file structural edits use **`kerf`** and `exec` directly inside the sandbox, eliminating an entire guest-VM attack surface and dual staging model.
4. **Replacing Triple State (`Engine` $\to$ `View` $\to$ `Scene` $\to$ `Present`) with Factored Sum/Product Algebra:** `haft` factors `SessionState × UiState` into six small orthogonal sub-structs ($\le 16$ fields each, zero duplicated `OwnerState` or orphaned fields), models all overlays as **one closed `Overlay` sum type**, and computes `haft_view::render(&SessionState, &UiState, ThemeSpec, TermSize, MonoMs) -> LaidFrame` as a pure function with zero intermediate `Scene` state.

### 1.2 Clean-Slate Cut & Distillation Table (`248,093 src LOC` $\to$ `~20k–30k prod SLOC advisory scale band`)

| Legacy Subsystem in `writfold` | Old `src/` LOC | Disposition in `haft` | New Owner / Replacement |
| :--- | ---: | :--- | :--- |
| `core_policy/`, `authority_table/`, 17-site `engine/{judge,owed,standings,goal}`, `/show-plan`, `/goal`, `/reports`, `tools/{kb,commit,deliver}` | ~68,000 | **EXCLUDED 100%** | **`tally`** (`tally box`, `tally packet`, `tally hook`, `tally seal`) |
| Custom `tools/{edit,search,ignored,trees,beyond}`, built-in `/diff` viewer | ~26,000 | **COLLAPSED 90%** | 4-primitive toolset (`read`, `patch`, `exec`, `agent`) + **`kerf`**, **`rg`/`fd`**, **`seam`**, **`strop`** |
| `compose/` (Monty/Starlark guest VM, worker, markers, proposals) | ~6,500 | **EXCLUDED 100%** | **`kerf`** concrete-syntax splice + `exec` inside `tally box` |
| Duplicated `Engine` $\leftrightarrow$ `View` $\leftrightarrow$ `Scene` & 70-field `Present` | ~95,000 | **COLLAPSED 78%** | 6 factored state structs + closed `Overlay` sum + pure `render(&SessionState, &UiState, ThemeSpec, TermSize, MonoMs)` |
| `writfold-cells` + Lean `Cells.*`, `Owner.lean`, `Place`, `StreamReader` journal, Tokio+`rustls` SSE shell, Swiss Grid palette + 16-language lexical `syntax` | ~52,593 | **DISTILLED 100%** | Clean 6-crate workspace (**`~20k–30k` prod SLOC advisory band, 4 provider wires, zero Tauten ratchets**) |

---

## 2. Physical Substrates, Adversaries & Host Assumptions

```text
  SUBSTRATE 4: Human Visual & Motor Terminal Surface (H_tty on /dev/tty)
  * Finite integer cell grid (C x R, C in 40..=300); oculomotor reading fixation; async keystroke arrival + display lag delta_disp.
  * Zero-retyping /dev/tty handoffs (ColletLoc -> strop, UnifiedPatch -> seam, JSONL -> stride, PTY recall -> reel).
         |                                                                       ^
         | Timestamped Raw Events (key t_last_empty, mouse, resize)              | Synchronized ANSI Row/Scroll Diffs (< 1 ms echo)
         v                                                                       |
  +------------------------------------------------------------------------------+-------------------------------------------+
  |                                    PURE MEALY HARNESS KERNEL & PORT DRIVERS (effects = [])                               |
  |                         step : (SessionState x UiState) x Event  --->  (SessionState' x UiState') x List<Effect>         |
  +------+-----------------------------------+-----------------------------------+-------------------------------------------+
         | Canonical Provider Request        | Scoped Tool / Child / Hook        | Intent-Before-Dispatch & Turn DAG Append
         v (HTTPS / SSE over rustls)         v (PGID + PDEATHSIG, tally hook)    v (flock + blob-first + CRC32C + fsync)
  +------+------------------------+   +------+-------------------------+   +-----+-------------------------------------------+
  | SUBSTRATE 1: Multi-Provider   |   | SUBSTRATE 2: Bounded Execution |   | SUBSTRATE 3: Durable Branchable Transcript      |
  | Stochastic Token Stream       |   | & Subagent Runtime (T_exec)    |   | & Context Store (S_tx)                          |
  | (L_LLM: OpenAI/Astra,         |   | * Child PGIDs + PDEATHSIG      |   | * Append-only Turn/Event DAG (rewind/fork/cut)  |
  |  Anthropic, Gemini, Chat)     |   | * Subagent tree + reserve fuel |   | * Exact byte & provider-reported token ledger   |
  | * Interleaved thought/text/   |   | * External `tally` JSONL seam  |   | * Crash-safe Intent -> Outcome | Uncertain      |
  |   tool deltas, cache, 429/400 |   |   (`packet`, `hook`, `box`)    |   | * Blob-before-reference SHA-256 deduplication   |
  +-------------------------------+   +--------------------------------+   +-------------------------------------------------+
```

### 2.1 The Four Irreducible Physical Substrates

1. **Substrate 1 — Multi-Provider Stochastic Token Stream ($\mathcal{L}_{\text{LLM}}$):**
   Remote stateless conditional generator $P(y \mid x_{\le W})$ over HTTPS/TLS (`rustls`) Server-Sent Events (SSE). Emits arbitrarily chunked TCP byte segments containing interleaved reasoning deltas + origin-scoped opaque cryptographic replay tokens (`ProviderSig = (provider_id, wire_kind, opaque_bytes)`), assistant text deltas, streamed JSON tool-call fragments, prompt-cache hit/write counters, rate-limit window headers, and terminal stop reasons (`EndTurn | ToolUse | MaxTokens | Refusal | Cancelled | Error`) across four wire dialects (`openai_responses`, `anthropic_messages`, `gemini_stream`, `openai_chat`).
2. **Substrate 2 — Bounded Tool & Subagent Execution Runtime ($\mathcal{T}_{\text{exec}}$):**
   Local OS child process groups (`setpgid` + `PR_SET_PDEATHSIG(SIGKILL)`), non-blocking stdout/stderr pipes, bounded parallel tool batches, recursive subagent sessions with reserve-at-spawn / refund-at-settle fuel budgets and FIFO mailboxes, and clean external process/JSONL boundaries into `tally`, `kerf`, `rg`/`fd`, and `gripsack`.
3. **Substrate 3 — Durable Branchable Transcript & Context Store ($\mathcal{S}_{\text{tx}}$):**
   Machine-local append-only DAG stored at `$XDG_STATE_HOME/haft/sessions/<id>.jsonl` (guarded by single-writer `flock` and per-record CRC32C/length framing) plus a blob-before-reference SHA-256 content-addressed sidecar (`$XDG_STATE_HOME/haft/blobs/`). Survives `SIGKILL` / power loss without record tearing, dangling blob hashes, or double execution, preserves every `rewind` / `fork` branch head without truncation, and projects bounded prompt windows via monotone one-way `Cut(κ)` projection while keeping 100% of pre-cut nodes inspectable locally.
4. **Substrate 4 — Human Visual & Motor Terminal Surface ($\mathcal{H}_{\text{tty}}$):**
   Explicit `/dev/tty` file descriptor (decoupled from piped `stdin`/`stdout`) rendering onto a finite integer grid $(C \times R)$ across `Truecolor | Ansi256 | Ansi16 | NoColor`, `UTF-8 | ASCII`, and all widths `40..=300`, governed by oculomotor stability, display presentation lag $\delta_{\text{disp}}$, and `< 1 ms` median echo latency.

### 2.2 Concrete Adversaries (`A1–A8`)

| ID | Adversary | Concrete Physical Failure Mode Defeated |
| :--- | :--- | :--- |
| **`A1`** | **Packet-Boundary & Mid-Construct Stream Splits** | OS `read(2)` splits a UTF-8 sequence, `\r\n`, SSE `data:` frame, or JSON escape across TCP packets; retroactive Markdown constructs (setext underlines, reference links) or unclosed spans/tables cause upward row reflow. |
| **`A2`** | **Typeahead & Display-Lag Consent Hijack** | Operator presses `Enter` *before* (or within display compositor lag $\delta_{\text{disp}}$ after) an `OUTSIDE` permission box hits physical glass, or reader wake latency stamps a late `poll` wakeup as an upper bound instead of a true lower bound. |
| **`A3`** | **Orphaned Tool-Call / Mid-Stream `Esc` / Boundary HTTP `400` Wedge** | `Esc` interrupts a half-streamed JSON tool `Call`, or `rewind`/`fork`/`Cut(κ)` lands on a bare calling `ModelStep` separated from its `ToolBatch`, wedging subsequent provider requests with HTTP `400`. |
| **`A4`** | **Crash-Replay Double Execution & Concurrent Session Writers** | Process dies after spawning a mutating `exec`/`patch` call before recording its outcome, or two concurrent `haft resume --last` processes interleave writes / leave dangling blob references. |
| **`A5`** | **Cross-Provider & Same-Wire Multi-Origin Signature Corruption** | Forwarding Anthropic/OpenAI signatures to Gemini, leaking Kimi `openai_chat` signatures to Z.ai/local `openai_chat`, sending unsigned `thinking` blocks to Anthropic (`HTTP 400`), or faking BPE/`0` cache counts. |
| **`A6`** | **Destructive Rewind & Non-Shrinking / Amnesiac Compaction** | Rewinding truncates abandoned branch descendants, or `/compact` grows the prompt when summary exceeds a short prefix, or drops pre-cut tool outputs from `Ctrl+O`. |
| **`A7`** | **Terminal Escape / Bidi / Tag Smuggling & Gutter Copy Poisoning** | Untrusted text smuggles `\x1b]52`, `LRM`/`RLM`/`ALM`/bidi overrides, or invisible Unicode Tag scalars (`U+E0000..=U+E007F`), or selecting wrapped code copies `│` gutters, soft wraps, and expanded tabs. |
| **`A8`** | **Zombie Subprocesses, Parallel Budget Overspend & Idle Polling** | `SIGKILL` of `haft` or `Esc` leaks child locks, 4 parallel subagents each claim `8/10` parent requests (`32 > 10`), or an idle TUI wakes at `12–200 Hz`. |

### 2.3 Explicit Host Assumptions (`AH1–AH6`)

Every theorem connecting `haft` to OS durability, upstream HTTP acceptance, or human visual consent carries its exact host assumption explicitly:

- **`AH1` (Single-Writer `flock`, CRC32C/Length Prefix Durability, Blob-Before-Reference & `/dev/tty` `poll(0)`):**
  1. Non-blocking `flock(lock_fd, LOCK_EX | LOCK_NB)` on `sessions/<id>.lock` enforces single-writer exclusivity per session journal across processes (`E0301` on contention; `StreamReader` remains lock-free read-only).
  2. Writing temp blob $\to$ `fsync(blob)` $\to$ atomic `rename` $\to$ `fsync(dir)` **strictly before** appending any `JournalRecord` referencing `blob_sha256` prevents dangling blob references across crashes and `haft gc`.
  3. Appending CRC32C + byte-length framed JSONL records + `fsync(2)` preserves committed prefix durability; power loss mid-write leaves at most a CRC32C-invalid final tail.
  4. `poll(tty_fd, 0) == 0` on Linux `/dev/tty` accurately reports an empty kernel TTY input queue.
- **`AH2` (Child `PR_SET_PDEATHSIG` + Process-Group Signalling & `setsid` Boundary):**
  - Spawning tool children with `setpgid(0, 0)` and Linux `prctl(PR_SET_PDEATHSIG, SIGKILL)` in `pre_exec` guarantees both `killpg(-pgid, SIGTERM/SIGKILL)` on `Esc`/timeout and automatic kernel `SIGKILL` of direct children if `haft` itself dies abruptly. *(Grandchildren that explicitly call `setsid(2)` to escape `-pgid` are contained and reaped unconditionally only when `haft` runs inside `tally box`'s PID namespace `--unshare-pid`.)*
- **`AH3` (Monotonic Host Clock):** `CLOCK_MONOTONIC` is non-decreasing within a boot; wall-clock `CLOCK_REALTIME` (`at_epoch_ms`) is untrusted for ordering and ignored by `replay` and all state machines.
- **`AH4` (Terminal Grid & Pinned Unicode Display-Width Agreement):** The host terminal emulator agrees with `haft`'s pinned Unicode display-width table (`unicode-width` 1/2-cell widths over allowlisted printable scalars and 1-cell box/meter glyphs) and honors `DECSTBM` scroll margins and `DECSET 2026` synchronized updates (falling back cleanly to row-diff writes).
- **`AH5` (Upstream Provider Wire Grammar Acceptance):** Whenever an authenticated request to `target ∈ {openai_responses, anthropic_messages, gemini_stream, openai_chat}` fits within the model's context limit and satisfies `target`'s documented structural predicate $\mathsf{WireValid}_{\text{target}}(W)$ (closed JSON object tool arguments, exact 1-to-1 `Call(c_i) <-> Result(c_i)` bracketing, valid role ordering, non-empty content, and only `(target.provider_id, target.wire_kind)`-matching `ProviderSig` tokens with zero unsigned `thinking` blocks on signature-mandating wires), the upstream endpoint accepts the transcript without schema/bracketing/signature `HTTP 400` errors.
- **`AH6` (Display Presentation Latency Bound $\delta_{\text{disp}}$):** Once synchronized frame bytes for `FrameId` are flushed to `/dev/tty` at `t_gave = clock.mono_ms()`, the terminal emulator and display compositor present those pixels to physical glass within bounded latency $\delta_{\text{disp}} \le 50\text{ ms}$ (`t_glass <= t_gave + δ_disp`).

---

## 3. Core Algebraic Objects, Replay Law & Factored Mealy Architecture

### 3.1 Append-Only Transcript DAG ($\mathcal{G}$) & Multi-Agent Child Streams

$$\mathcal{G} = \bigl(V,\ \text{parent}: V \rightharpoonup V,\ \text{heads}: \text{BTreeMap}\langle\text{BranchName}, \text{NodeId}\rangle,\ \text{active\_head}: \text{NodeId},\ \text{active\_branch}: \text{Option}\langle\text{BranchName}\rangle,\ \text{cuts}: \text{BTreeMap}\langle\text{NodeId}, \text{CutMeta}\rangle,\ \text{children}: \text{BTreeMap}\langle\text{AgentId}, \text{ChildDag}\rangle\bigr)$$

Each node $v \in V$ is an immutable `TurnNode`:
$$v ::= \mathsf{HostNote}(N) \mid \mathsf{UserPrompt}(P) \mid \mathsf{ModelStep}(M) \mid \mathsf{ToolBatch}(B) \mid \mathsf{SubagentMerge}(S) \mid \mathsf{Cut}(\kappa)$$

- **Canonical `ModelItem` IR & `StopReason`:**
  $$\mathsf{ModelItem} ::= \mathsf{Thought}\{\text{summary}: \text{Str},\ \text{sig}: \text{Option}\langle\text{ProviderSig}\rangle\} \mid \mathsf{Text}(\text{Str}) \mid \mathsf{Call}\{\text{id}: \text{CallId},\ \text{tool}: \text{ToolKind},\ \text{args}: \text{ClosedJsonBytes}\} \mid \mathsf{Refusal}(\text{Str})$$
  $$\mathsf{StopReason} ::= \mathsf{EndTurn} \mid \mathsf{ToolUse} \mid \mathsf{MaxTokens} \mid \mathsf{Refusal} \mid \mathsf{Cancelled} \mid \mathsf{Error}$$
  where $\text{ProviderSig} = (\text{provider\_id}: \text{ProviderId},\ \text{wire\_kind}: \text{WireKind},\ \text{opaque\_bytes}: \text{Bytes})$. On `Esc` mid-stream (`StopReason::Cancelled`), any unclosed `Call` fragment in `ArgFrameTracker` is discarded before building `ModelStep`.
- **Turn-Boundary Predicate (`is_turn_boundary(G, v)`):** Holds iff $v \in V$ is **not** a `ModelStep` carrying non-empty `Call(c_1..c_m)`. Every calling `ModelStep` ($m \ge 1$) is an internal node closed into a turn boundary strictly by its child `ToolBatch` node carrying an exact bijection of `Result(c_1..c_m)`. `rewind`, `fork`, and `Cut(κ)` accept **only** `is_turn_boundary(G, v)` targets!
- **Exact `rewind(v)` vs `fork(name, v)` & Eager Detached-Head Semantics:**
  - `rewind(G, v)` (requires `is_turn_boundary(G, v)`): Sets `active_head' := v` and `active_branch' := None` **without mutating any existing named or detached entry in `heads`** (if `G.active_head` was somehow uncovered by `heads`, `rewind` eagerly archives `heads.insert("detached/<h_old>", h_old)` before moving `active_head`). Furthermore, appending any node (`append_node`, calling `ModelStep`, or `Cut(κ)`) while `active_branch == None` **eagerly allocates** a fresh detached bookmark `d = "detached/<new_id>"` (`heads'[d] := new_id`, `active_branch' := Some(d)`) rather than waiting lazily for a future rewind—guaranteeing `T10` (`universal_head_reachability`: zero nodes ever float outside `heads'`) after **every** transition!
  - `fork(G, name, v)` (requires `is_turn_boundary(G, v)` and `name ∉ dom(G.heads)`): Eagerly preserves all existing `heads` entries (archiving `active_head` if uncovered), inserts **new named branch bookmark** `heads'[name] := v`, and sets `active_branch' := Some(name)`, `active_head' := v`.
- **Monotone One-Way Context Projection (`project_ctx`, NOT a Lens):**
  - Every `c = Cut(κ)` node satisfies `parent(c) == Some(κ.cut_ancestor)` with `is_turn_boundary(G, κ.cut_ancestor)` and $\kappa = (\text{cut\_ancestor}: \text{NodeId},\ \text{summary}: \text{Str},\ \text{tally\_packet}: \text{Option}\langle\text{Str}\rangle)$.
  - $\mathsf{project\_ctx}(\mathcal{G}, h, \text{target})$ walks `ancestors(G, h)`, **stopping at the nearest (newest) `Cut(κ)` node $c$**, and emits `[CutContext(κ.summary, κ.tally_packet)]` followed in chronological order by every node strictly newer than $c$ on `(c, h]` — **never** including any node at or before `κ.cut_ancestor`!
  - Along the emitted window, `ProviderSig` is retained **iff** `(sig.provider_id, sig.wire_kind) == (target.provider_id, target.wire_kind)`, and unsigned `Thought { sig: None }` items obey each wire's exact omission/placeholder rule (RFC 3 §3.2).
- **Subagent Stream Isolation & Central Replay Law:**
  - Each spawned subagent `a: AgentId` writes into its own `ChildDag` `G.children[a]` anchored to `(parent_agent_id, parent_call_id)` and merges back to the parent exclusively via a `SubagentMerge` result in the parent's `ToolBatch`.
  - **Central Replay Equivalence (`replay_commutes_with_step`):** Folding committed `JournalRecord`s (`seq = 1..N`, ignoring `at_epoch_ms`) via `replay(journal)` reconstructs the exact persistent session state at every turn boundary:
    $$\mathsf{project\_persistent}(\Sigma_{\text{session}}) == \mathsf{replay}(\text{journal})$$

### 3.2 Orthogonal Factored State Space ($\Sigma = \Sigma_{\text{session}} \times \Sigma_{\text{ui}}$ — Zero Orphaned or Duplicated Fields)

Every struct obeys Tauten's `max_struct_fields = 16` and `max_inherent_methods = 24` ceilings with zero ratchets:

- **`SessionState` ($\Sigma_{\text{session}}$ — 4 sub-structs):**
  1. **`config: SessionConfig`** ($\le 12$ fields): `session_id`, `worktree_root`, `sandbox_kind`, `tally_present`, `permission_mode` (`Confirm | Auto | Flow | Open`), `active_model: ModelSpec`, `active_effort: EffortSpec`, `allowed_child_models`, `cut_threshold_bps`, `dirty_files`.
  2. **`dag: TranscriptDag`** ($\Sigma_{\text{dag}}$, $\le 10$ fields): `nodes` ($V$, each owning immutable `Block.source` UTF-8 bytes), `parent`, `heads`, `active_head`, `active_branch`, `cuts`, `children`, `usage: UsageLedger`, `uncertain_count`, `next_seq`.
  3. **`fleet: FleetTurnMachine`** ($\Sigma_{\text{turn}}$, $\le 12$ fields): `agents: BTreeMap<AgentId, AgentTurn>` (`TurnPhase`, `BatchSlots`, reserve/refund `FuelBudget`, `SseAccumulator`, `ArgFrameTracker`), **`steer_queue: SteerQueue`** (parked mid-turn operator drafts), **`cooldowns: BTreeMap<ProviderId, CooldownState>`** (`429`/`Retry-After` backoff), **`bg_tasks: BTreeMap<TaskId, BgTaskState>`** (`background`/`wake <= 3` jobs), and `mailboxes: BTreeMap<AgentId, VecDeque<MailMsg>>`.
  4. **`consent: ConsentQueue`** ($\Sigma_{\text{consent}}$, $\le 8$ fields): **`owner: OwnerState`** (folded directly inside `ConsentQueue`—eliminating any duplicate 6th component!), `pending_hooks: BTreeMap<ConsultToken, (AgentId, CallId)>`, and `box_queue: VecDeque<OperatorBoxSpec>`.
- **`UiState` ($\Sigma_{\text{ui}}$ — 2 sub-structs):**
  5. **`composer: PromptComposer`** ($\Sigma_{\text{editor}}$, $\le 10$ fields): UTF-8 `draft`, cursor byte offset, folded `PasteChip` map, `@path:L1-L2` & picture attachments, cross-session recall cursor, `undo_stack`, `ctrl_c_armed_until`.
  6. **`viewport: ViewportState`** ($\Sigma_{\text{view}}$, $\le 10$ fields): `anchor: ScrollAnchor` (`FollowEnd | At(Place)`), `selection: Option<(Place, Place)>`, monotonic active-turn `TurnWidths`, `news_override`, and **one closed `Overlay` sum type**:
     $$\mathsf{Overlay} ::= \mathsf{None} \mid \mathsf{SlashMenu} \mid \mathsf{PathPicker} \mid \mathsf{Pager} \mid \mathsf{AgentInspector}(\text{AgentId}) \mid \mathsf{ModelEffort} \mid \mathsf{TreeRewind} \mid \mathsf{Usage} \mid \mathsf{Login}$$

### 3.3 Closed `Event` & `Effect` Sums, Environment Contract & 4-Stage Lifting Contract

$$\mathsf{step} : (\Sigma_{\text{session}} \times \Sigma_{\text{ui}}) \times \mathsf{Event} \longrightarrow (\Sigma_{\text{session}}' \times \Sigma_{\text{ui}}') \times \text{List}\langle\mathsf{Effect}\rangle, \qquad \mathsf{due} : (\Sigma_{\text{session}} \times \Sigma_{\text{ui}}) \longrightarrow \text{Option}\langle\text{MonoMs}\rangle$$

- **Closed `Event` Sum ($\le 16$ variants):** `Key { key, t_last_empty } | Paste { text, t_last_empty } | Mouse { kind, pos, t_last_empty } | Resize(TermSize) | Tick(MonoMs) | FrameWrote { frame_id, t_gave } | TtyReturned { t_returned, dirty_count } | JournalAck { seq } | ProviderChunk { req_id, bytes, now_ms } | ProviderDone { req_id, trailer, now_ms } | HookResult { token, verdict } | ToolChunk { call_id, stream, bytes } | ToolDone { call_id, outcome } | TallyPacketReady { req_seq, packet } | ClipboardDone { ok, via_osc52, lines } | ShutdownSignal`.
- **Environment Protocol Contract (`EnvValid`, enforced by `#[tauten::must_finish]` Ring 3 handles):** `JournalAck(seq)` arrives in strictly consecutive order only after `JournalAppend(seq)`; `FrameWrote(id, t_gave)` arrives only after `PaintFrame(id)` write completion; `HookResult(tok)` and `ToolDone(cid)` arrive at most once only after `RunHook(tok)` / `SpawnTool(cid)`; stale `ProviderChunk(req_id)` events after `CancelStream(req_id)` are dropped by `req_id` inequality; `t_last_empty` is sampled before the last empty `poll(tty_fd, 0) == 0`.
- **4-Stage Lifting & Frame-Preservation Contract (`step`):**
  1. Stage 1 (`surface::owner::step_owner` + `KeyCanon`) routes input exclusively to `ConsentQueue`, `Overlay`, or `PromptComposer`/`SteerQueue`.
  2. Stage 2 (`stream_acc` $\to$ `policy::evaluate` $\to$ `turn_machine::step_turn`) advances streaming frames, permission checks, fuel reservation/refund, and batch slots.
  3. Stage 3 (`transcript::*`) is the **sole** mutator of `TranscriptDag`, preserving `V ⊆ V'`, universal head reachability, and `project_ctx_well_bracketed`.
  4. Presentation-only events (`Resize`, scroll, `Selection`, read-only `Overlay` navigation) satisfy the **C4 Frame Law**: `session' == session`.

---

## 4. Meta-Axioms (`M1–M3`) & Seven Orthogonal Domain Axioms (`H1–H7`)

### 4.1 Meta-Axioms
- **`M1` (Completeness at $k \le 3$):** All 26 workflows in `docs/basis/tasks.toml` (`T01–T26`) resolve in $\le 3$ typed stages across `haft` + workshop peers under closures `C1–C5`, with `7/7` Tier-1 family irredundancy, `27/27` owned-operator irredundancy, and 3 negative-control bad-tool rejections verified by `scripts/check_basis.py` and `tests/basis.rs`.
- **`M2` (CRUD & Closures C1–C5):** Sessions (`haft`/`resume`/`sessions`/`show`/`gc`), branches (`Alt+T` `/tree`), credentials (`login`/`logout`), and blobs (`gc`/`doctor`) have complete Construct / Observe (`--jsonl`) / Restore / Delete lifecycles; surfaces obey Zero-Scraping (**C1**), Zero-Retyping (**C2**), $< 2\text{ ms}$ p99 echo (**C3**), pure read-only observation (**C4**), and Reified Effects + `#[tauten::persisted]` wire schemas (**C5**).
- **`M3` (Faithfulness):** Every Ring-0 safety law is paired with a progress or `iff` theorem over shipped Rust (or 1:1 `layout-calc` differential oracle), modeling partial chunks, `Esc` mid-stream aborts (`StopReason::Cancelled`), display presentation lag (`AH6`), and `Uncertain` crash states honestly.

### 4.2 Seven Orthogonal Domain Axioms (`H1–H7`)

1. **`H1` — Closed-Block Prefix Monotonicity, `CC-MD` Streaming & `Block.source` `Place` Round-Trip:**
   - Closed blocks (`open == false`) are immutable; inside the single open block, **Construct-Close Markdown (`CC-MD`)** excludes retroactive setext `===`/`---` underlines, reference-style `[foo][bar]` link definitions, HTML block closures, and lazy quote continuations—rendering unclosed inline spans and pipe tables literally until closed so committed rows above the active construct **never** reflow upward, and satisfying **`stream_equals_batch_on_close`** (`finish(fold_chunks(chunks)) == layout_closed(concat(chunks))`).
   - Running `Exec` calls display a fixed $\le 4$-row tail; chrome below the prompt holds constant height; active-turn fleet widths satisfy $w_t \le w_{t+1}$; sticky headers obey `Cells.Sticky` (`S1–S11`); `Place.byte_offset` indexes immutable UTF-8 source bytes of `Block.source` and satisfies `resolve_W(locate_W(p)) == Some(p)` across all widths $W \in [40, 300]$.
2. **`H2` — Non-Suspending Echo, Causal `t_last_empty` Consent (`iff`) & Zero-Idle Wake:**
   - `step` and `render` run synchronously on the single screen-owner thread (`effects = []`, `#[tauten::non_suspendable]`), achieving $p_{50} < 1\text{ ms}$, $p_{99} < 2\text{ ms}$ echo.
   - Under `AH1`, `AH3`, and `AH6`, a valid answer keystroke stamped with `t_last_empty` (sampled *before* the last empty `poll(tty_fd, 0) == 0` check) resolves focused `OperatorBox(b)` **if and only if** `b.shown_at.is_some() ∧ b.gave_at == Some(t_gave) ∧ t_last_empty >= t_gave + δ(b)` where `δ(b) = δ_disp + δ_settle(b)` (`50 ms + 950 ms = 1,000 ms` initial, `50 ms + 250 ms = 300 ms` post-tab-switch), plus post-box `Enter` bounce drop (`consent_accept_iff`, `post_box_enter_dropped_chars_pass`).
   - At idle, `due(state) == None` (`0` wakeups/sec).
3. **`H3` — Append-Only Transcript DAG, Universal Head Reachability & Monotone One-Way `Cut(κ)` Projection:**
   - Every DAG operation preserves **Node Monotonicity** ($V \subseteq V'$, immutable lookup & ancestry) and **Universal Head Reachability** ($\forall u \in V',\ \exists b \in \text{dom}(\text{heads}'),\ u \in \text{ancestors}(\mathcal{G}', \text{heads}'[b])$), and satisfies $\mathsf{project\_persistent}(\Sigma_{\text{session}}) == \mathsf{replay}(\text{journal})$.
   - `rewind(v)` moves `active_head := v` (`active_branch := None`) without mutating existing `heads` (eagerly archiving any uncovered tip, while detached appends eagerly register `heads["detached/<new_id>"] := new_id` so `universal_head_reachability` holds at every step); `fork(name, v)` creates a new named branch head `heads[name] := v` (`Alt+T` / `/tree`).
   - Monotone one-way projection `project_ctx(G, h, target)` stops at the nearest `Cut(κ)` node (`parent(cut) == Some(κ.cut_ancestor)`), emitting `κ.summary + κ.tally_packet` followed strictly by nodes newer than `Cut(κ)` (never nodes $\le \kappa.\text{cut\_ancestor}$), and satisfies `tokens(project_ctx(G', cut, w)) < tokens(project_ctx(G, h, w))` **iff** `tokens(κ.summary ⊕ κ.tally_packet) < tokens(replaced_prefix)` while keeping 100% of pre-cut nodes inspectable in `Ctrl+O` (`PRE-CUT`).
4. **`H4` — Canonical `ModelItem` IR, Per-Byte Mealy Homomorphism, `(provider_id, wire_kind)` Isolation & Honest Telemetry:**
   - Every streaming framer $\mathsf{feed} : (S, \&[\text{u8}]) \to (S, \text{Vec}\langle E\rangle)$ is a per-byte fold obeying the **Unit Law** $\mathsf{feed}(s, \varepsilon) = (s, [])$ and **Unbounded Chunk-Split Homomorphism** $\mathsf{feed}(s, a \mathbin{+\!\!+} b) = \text{let } (s_1, e_1) = \mathsf{feed}(s, a);\ \text{let } (s_2, e_2) = \mathsf{feed}(s_1, b);\ (s_2, e_1 \mathbin{+\!\!+} e_2)$.
   - `project_ctx` retains `ProviderSig` **iff** `(sig.provider_id, sig.wire_kind) == (target.provider_id, target.wire_kind)` and omits unsigned `Thought { sig: None }` blocks per wire rule without HTTP `400`.
   - Token, cache-hit, and quota figures carry `Reported(u64) | Unknown` provenance (never BPE guesses or `0` for `Unknown`).
5. **`H5` — Intent-Before-Dispatch Crash Safety, `project_ctx` Well-Bracketedness, Policy Attenuation & Fuel Conservation:**
   - Under `AH1`, no side-effecting tool starts until blob-before-reference durability, `JournalAppend(ToolIntent, MustSync)` `JournalAck`, and `policy::evaluate` (`Confirm ⊑ Auto ⊑ Flow ⊑ Open`, `ReadOnly` child attenuation) + any `HookPort` / `ConsentQueue` pass complete (`dispatch_needs_pass`). Crashed unclosed intents reconcile to `ToolUncertain` and **never re-execute automatically**.
   - Turn-boundary gating + `StopReason::Cancelled` discard of half-streamed calls guarantee **`project_ctx_well_bracketed`** across **every** reachable `(G, h)` and wire (no bracketing HTTP `400` under `AH5`).
   - Child subagents **reserve `child_budget` from `parent.remaining` at spawn and refund unused remainder at settle** (`fuel_conserved`); `Esc` triggers `< 1 ms` socket drop + `killpg` (`AH2`); parked steers return byte-for-byte on `TakeBack`.
6. **`H6` — Positive Allowlist Sanitizer, Direct `Block.source` Copy & `40..=300` Look-Plate Coherence:**
   - `sanitize_display` enforces a positive printable Unicode allowlist (escaping C0/C1/ESC/DEL, all bidi incl. `LRM`/`RLM`/`ALM`/overrides/isolates, zero-width/variation chars, `U+2028`/`U+2029`, and Tag block `U+E0000..=U+E007F`).
   - `Selection::text` slices immutable `Block.source` UTF-8 bytes directly (`copy_W1(p1, p2) == copy_W2(p1, p2)`), excluding all gutters, soft wraps, and visual tab expansion by construction.
   - Every screen uses only `SemanticTokens` and passes `FrameAuditor` (`INV-GRID`, `INV-KEYCAP`, `INV-ALIGN`, `INV-CONTRAST >= 4.5:1`, `INV-ACCENT`, `INV-NO-COLOR`) across **4 palettes × all 261 integer widths `40..=300`**.
7. **`H7` — Zero-Scraping Machine Plane & Zero-Retyping Workshop Composition ($\mathcal{H} \leftrightarrows \mathcal{M}$):**
   - `haft {run,sessions,show,usage,gc,doctor} --jsonl` and `haft locs` emit one `#[tauten::persisted]` JSON object per line (`StreamRec<T>`, integer `_ms`/`_bytes`/`_bps`, zero outer array envelope).
   - `tally` composes strictly via optional external JSONL/CLI seams (`tally packet`, `tally hook`, `tally box`, `tally seal`) with zero internal crate/SQLite coupling.
   - Interactive handoffs lend `/dev/tty` (`LendTty` $\to$ `Event::TtyReturned` consent reset) directly to `strop` and `seam` with zero retyping.

---

## 5. Mandatory Degenerate-Harness Stress Tests (Why `pi` & Broken Implementations Fail `H1–H7`)

| Concrete Defect / Degenerate Implementation | Violated Axiom | Mechanical Gate That Rejects It |
| :--- | :--- | :--- |
| Allowing setext `---` or `[ref]: url` to mutate rows 30 lines above the cursor, or producing a different layout when streamed vs resumed | **`¬H1`** | `cc_md_no_upward_mutation` + `stream_equals_batch_on_close` proptests + `Cells.Sticky` (`S5`) |
| Stamping `came = clock.mono_ms()` *after* `poll` wakes (an upper bound!) or using a vacuous reducer that rejects *every* consent key forever | **`¬H2`** | Lean `consent_accept_iff` (**both** `⇒` safety and `⇐` progress!), `ScreenStamp.tla`, `TAU-A008` |
| Truncating descendants on `rewind` (which vacuously satisfied old `ancestors(G', v) = ancestors(G, v)`!), or `Esc Esc` violating prefix-free `Esc` | **`¬H3`, `¬H2`** | Lean `dag_node_monotonicity` ($V \subseteq V'$) + `universal_head_reachability` + `keycanon_prefix_free` (`Alt+T`) |
| Keying `ProviderSig` by `wire_kind` alone (leaking Kimi `openai_chat` bytes to Z.ai) or sending unsigned `thinking` blocks to Anthropic (`HTTP 400`) | **`¬H4`** | Lean `provider_sig_isolated_iff` + 4-wire `(target_a -> target_b)` loopback matrix |
| Rewinding or compacting onto a bare calling `ModelStep` without its `ToolBatch`, or checking `child <= parent.rem` at spawn without deducting | **`¬H5`** | Lean `project_ctx_well_bracketed`, `rewind_and_fork_turn_boundary_iff`, `fuel_conserved`, `SubagentTree.tla` |
| Denylist sanitizer missing `LRM` (`U+200E`) or Tag block (`U+E0000..=U+E007F`), or reconstructing copied tabs via brittle visual `tab_map` joins | **`¬H6`** | Kani allowlist sanitizer proof + Lean `place_roundtrip` & `copy_width_independent` + `FrameAuditor` `40..=300` |
| Making `/compact` fail without `tally`, or including a `gauge`-only task with 0 `haft` operators, or omitting negative-control `violates_c*` checks | **`¬H7`, `¬M1`** | `scripts/check_basis.py` & `tests/basis.rs` (`26/26` PASS, `27/27` operator irredundancy, C1/C2/C4 calibration) |

---

## 6. Ownership Ladder & CLI / Interactive Surface

| Rung | Subsystems & Exact Rationale |
| :--- | :--- |
| **4. Own (`haft`)** | Monotonic `/dev/tty` surface, `t_last_empty >= t_gave + δ` consent (`Owner`), `CC-MD` Markdown, `flock`/CRC32C Transcript DAG + Intent journal, 4-wire canonical `ModelItem` codecs, standalone `/compact`, `policy::evaluate`, 4-primitive tool/subagent runtime (`read`, `patch`, `exec`, `agent`), `0600` `login`/`logout`, `gc`/`doctor`, and `--jsonl`/`locs` emitters (`T01–T12`, `T17–T26`). |
| **3. Present** | Render optional external `tally packet --jsonl` start/cut blocks and external `tally hook` 4-part refusal receipts (`T14`, `T15`) from documented JSONL schemas—never parsing human prose. |
| **2. Bridge** | `LendTty` `/dev/tty` handoffs to `strop` (`collet.loc.v1`) and `seam` (`UnifiedPatch`), verified by `haft doctor --jsonl` (`T17`, `T18`, `T26`). |
| **1. Borrow** | `tally` (`box`, `seal`, `packet`, `hook`), `collet` (`seam`, `stride`, `reel`, `gauge`), `strop`, `kerf`, `gripsack` (`grip run`), `duckdb`, `rg`/`fd`/`sd` (`T05`, `T09`, `T13–T20`, `T23`, `T24`). |

### Orthogonal CLI Subcommands (`crates/haft-view`)
1. `haft [PROMPT]` — Launch interactive `/dev/tty` session (`--model`, `--effort`, `--mode`, `--stdin-attachment`).
2. `haft resume [SESSION_ID | --last | --stdin-jsonl]` — Acquire single-writer `flock`, reconcile torn tail / `ToolUncertain`, verify `replay(journal)`, and resume.
3. `haft run --prompt TEXT [--jsonl]` — Deterministic headless execution streaming `Rec<TurnEvent>` JSONL (`T22`).
4. `haft sessions [--tree] [--jsonl]` — Stream worktree/machine sessions and branch heads (`StreamRec<SessionMeta>`, `T09`).
5. `haft show <SESSION_ID> [--node NODE_ID] [--agent AGENT_ID] [--jsonl]` — Stream immutable transcript blocks (`StreamRec<TranscriptBlock>`, `T24`).
6. `haft usage [--since DATE] [--jsonl]` — Stream `Reported | Unknown` token, cache, and quota ledger (`StreamRec<UsageLedger>`, `T07`, `T23`).
7. `haft locs <SESSION_ID>` — Emit structured `collet.loc.v1` citations/diagnostics (`StreamRec<ColletLoc>`, `T17`).
8. `haft login [PROVIDER]` / `haft logout <PROVIDER>` — Verify & store (`0600` atomic write, `--api-key-stdin` or OAuth PKCE) and revoke provider credentials (`T25`).
9. `haft gc [--older-than DAYS] [--dry-run] [--jsonl]` — Reclaim unreferenced SHA-256 blobs (respecting blob-before-ref grace window) and expired closed sessions (`StreamRec<GcReceipt>`, `T26`).
10. `haft doctor [--jsonl]` — Audit `/dev/tty`, `0600` auth permissions, session lock health, and optional workshop peers (`StreamRec<DoctorCheck>`, `T26`).

---

## 7. Executable Completeness Basis (`T01–T26` at $k \le 3$)

Verified mechanically today by [`scripts/check_basis.py`](../../scripts/check_basis.py) and in M1+ by pure `tests/basis.rs` (`effects = []`) over [`docs/basis/tools.toml`](../basis/tools.toml) and [`docs/basis/tasks.toml`](../basis/tasks.toml):
1. **Tight, reusable typed carriers (`37` carriers across `43` operators & `26` tasks):** Zero untyped carriers (`""`, `"None"`, `"Any"`, `"SchemaJSON"`), zero duplicate `(start_carrier, goal_carrier)` pairs, and zero tasks solvable by borrowed tools without `haft`.
2. **Milestone progression & true shortest-path BFS:** `0/26 (baseline) -> 9/26 (M3) -> 14/26 (M4) -> 26/26 (M5)` within $k \le 3$ stages under closures `C1`, `C2`, `C4`.
3. **100% Tier-1 Family (`7/7`) & Individual Owned-Operator (`27/27`) Irredundancy + Negative Controls (`3/3`):**
   - Delete `haft_turn` $\implies$ `T01, T02, T03, T04, T05, T12, T13, T14, T15, T16, T20, T21` FAIL (`12` tasks).
   - Delete `haft_composer` $\implies$ `T03, T04` FAIL (`2` tasks).
   - Delete `haft_model` $\implies$ `T06, T25` FAIL (`2` tasks).
   - Delete `haft_dag` $\implies$ `T08, T09, T10` FAIL (`3` tasks).
   - Delete `haft_fleet` $\implies$ `T11` FAIL (`1` task).
   - Delete `haft_handoff` $\implies$ `T17, T18, T19` FAIL (`3` tasks).
   - Delete `haft_jsonl` $\implies$ `T07, T09, T22, T23, T24, T26` FAIL (`6` tasks).
   - Every single one of the `27` owned `haft.*` operators breaks $\ge 1$ task when deleted individually, and disabling C1, C2, or C4 activates a planted `negative_control` bad tool (`ansi_prose_scraper`, `manual_path_retyper`, `mutating_inspector`).

---

## 8. Clean-Slate Anti-Relapse & Decommissioning Map

- **`scripts/check_architecture.py` bans forbidden legacy modules & dependencies:** Rejects any crate or module named `core_policy`, `compose`, `monty`, `starlark`, `show_plan`, `goal`, `reports`, any `tally-*`, `rusqlite`, or `openssl*` dependency, and any `tauten-*-ratchet.toml` or `tauten-baseline.json` file.
- **Closing M5 Coherence Audit:** Before tagging `v1.0.0`, M5 verifies all 7 verification layers simultaneously, confirms zero dead diagnostic codes or orphaned claims, enforces Tauten per-function cognitive-complexity & nesting modularity (with `~20k–30k` SLOC kept strictly as an advisory scale band rather than a CI failure cap), and verifies `26/26` basis + `27/27` operator irredundancy.
