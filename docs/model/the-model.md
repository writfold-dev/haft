# The Haft Mathematical Model ($\mathcal{M}_{\text{haft}}$)

> **Identity:** `haft` is the pure-Mealy human grip ($\mathcal{H}_{\text{tty}}$) over stochastic frontier-model token streams ($\mathcal{L}_{\text{LLM}}$) and bounded local execution ($\mathcal{T}_{\text{exec}}$), grounded in an append-only branchable transcript DAG ($\mathcal{S}_{\text{tx}}$) ([RFC 1](../rfcs/2026-12-31-model-and-completeness-basis.md)).

---

## 1. The Four Irreducible Physical Substrates

1. **$\mathcal{L}_{\text{LLM}}$ — Multi-Provider Stochastic Token Stream:**
   Stateless remote conditional generator $P(y \mid x_{\le W})$ over HTTPS/SSE (`rustls`), emitting arbitrarily split TCP byte chunks containing interleaved thought/reasoning deltas + origin-scoped opaque replay tokens (`ProviderSig = (provider_id, wire_kind, bytes)`), assistant text deltas, streamed JSON tool arguments, prompt-cache counters, rate-limit headers, and stop reasons (`EndTurn | ToolUse | MaxTokens | Refusal | Cancelled | Error`) across four dialects (`openai_responses`/Astra, `anthropic_messages`, `gemini_stream`, `openai_chat`).
2. **$\mathcal{T}_{\text{exec}}$ — Bounded Tool & Subagent Execution Runtime:**
   Dedicated OS child process groups (`setpgid` + `PR_SET_PDEATHSIG(SIGKILL)`), non-blocking stdout/stderr pipes, parallel tool batches (`read`, `patch`, `exec`, `agent`), scoped subagent trees with reserve-at-spawn / refund-at-settle fuel conservation and FIFO mailboxes, and clean external process/JSONL boundaries into `tally`, `kerf`, `rg`/`fd`, and `gripsack`.
3. **$\mathcal{S}_{\text{tx}}$ — Durable Branchable Transcript & Context Store:**
   Append-only forest $\mathcal{G} = (V, \text{parent}, \text{heads}, \text{active\_head}, \text{active\_branch}, \text{cuts}, \text{children})$ persisted in `$XDG_STATE_HOME/haft/sessions/<id>.jsonl` (under single-writer `flock` and per-record CRC32C/length framing) + blob-before-reference SHA-256 sidecars, obeying $\mathsf{project\_persistent}(\Sigma_{\text{session}}) == \mathsf{replay}(\text{journal})$ and supporting lossless `rewind`, `fork`, and monotone one-way `Cut(κ)` projection.
4. **$\mathcal{H}_{\text{tty}}$ — Human Visual & Motor Terminal Surface:**
   Explicit `/dev/tty` descriptor painting an integer cell viewport $(C \times R)$ across `Obsidian Graphite` dark, `Cotton Paper` light, `Ansi16`, and `NoColor`/`ASCII` (`40..=300` cols), governed by oculomotor reading stability, display presentation lag $\delta_{\text{disp}} \le 50\text{ ms}$, and `< 1 ms` median keystroke echo.

---

## 2. Adversaries (`A1–A8`) & Host Assumptions (`AH1–AH6`)

- **Adversaries Defeated:**
  - **`A1` (Packet-Boundary & Mid-Construct Splits):** TCP `read(2)` splitting UTF-8/CRLF/SSE/JSON frames or retroactive Markdown constructs (`===`/`---` setext underlines, `[ref]: url` link defs) causing upward row reflow.
  - **`A2` (Typeahead & Display-Lag Consent Hijack):** Keystrokes pressed before (or within display presentation lag $\delta_{\text{disp}}$ after) an `OperatorBox` hits physical glass, or post-wakeup `poll` timestamps acting as upper bounds instead of true lower bounds.
  - **`A3` (Orphaned Tool-Call / Mid-Stream `Esc` / Boundary HTTP `400` Wedge):** `Esc` aborting a half-streamed JSON tool `Call`, or `rewind`/`fork`/`Cut(κ)` targeting a bare calling `ModelStep` separated from its `ToolBatch`.
  - **`A4` (Crash-Replay Double Execution & Concurrent Writers):** Re-running an unclosed mutating command after `SIGKILL`, dangling blob references, or two concurrent `haft resume --last` processes corrupting `seq`.
  - **`A5` (Cross-Provider & Multi-Origin `openai_chat` Signature Corruption):** Forwarding foreign `(provider_id, wire_kind)` `ProviderSig` bytes (e.g. Kimi $\to$ Z.ai on `openai_chat` or Anthropic $\to$ Gemini), sending unsigned `thinking` blocks to Anthropic (`HTTP 400`), or faking BPE/`0` cache counts.
  - **`A6` (Destructive Rewind & Non-Shrinking / Amnesiac Compaction):** Truncating abandoned branch descendants on rewind, growing context on a tiny `/compact`, or erasing pre-cut reads from `Ctrl+O`.
  - **`A7` (Escape / Bidi / Tag Smuggling & Gutter Copy Poisoning):** Untrusted `\x1b]52`, `LRM`/`RLM`/`ALM`/bidi overrides, invisible Unicode Tag scalars (`U+E0000..=U+E007F`), or copying `│` gutters, 4-space expanded tabs, and soft-wrap line breaks.
  - **`A8` (Zombie Subprocesses, Parallel Budget Overspend & Idle Polling):** Leaking child processes on `SIGKILL`/`Esc`, 4 parallel subagents overspending parent fuel, or waking the CPU at `12–200 Hz` while idle.
- **Explicit Host Assumptions (`AH1–AH6`):**
  - **`AH1`:** Single-writer `flock` exclusivity + blob-before-reference `fsync`/`rename` + CRC32C/length-framed JSONL append durability + `/dev/tty` `poll(fd, 0) == 0` empty-queue accuracy.
  - **`AH2`:** Child `setpgid(0, 0)` + Linux `PR_SET_PDEATHSIG(SIGKILL)` + `killpg(-pgid)` reaping (noting explicit `setsid(2)` grandchild escapes require `tally box` PID namespaces).
  - **`AH3`:** Monotonic `CLOCK_MONOTONIC` within a boot (`at_epoch_ms` is archival display only, ignored by `replay`).
  - **`AH4`:** Host terminal agreement with `haft`'s pinned Unicode display-width table over allowlisted scalars + `DECSTBM` / `DECSET 2026` (with row-diff fallback).
  - **`AH5`:** Upstream provider HTTP `200` acceptance of structurally well-bracketed, `(provider_id, wire_kind)`-filtered transcripts within context limits.
  - **`AH6`:** Bounded flush-to-glass display presentation latency $\delta_{\text{disp}} \le 50\text{ ms}$ after `write(2)` completes (`t_glass <= t_gave + δ_disp`).

---

## 3. Factored State Algebra (`SessionState × UiState` — Zero Orphans, Zero Duplicates)

Instead of legacy `Engine` (48 fields) + `Scene` (38 fields) + `Present` (70 fields), `haft` factors $\Sigma = \Sigma_{\text{session}} \times \Sigma_{\text{ui}}$ into **six small orthogonal sub-structs** ($\le 12$ fields each, well under Tauten's `16`-field ceiling):

- **`SessionState` ($\Sigma_{\text{session}}$):**
  1. **`config: SessionConfig`:** `session_id`, `worktree_root`, `sandbox_kind`, `tally_present`, `permission_mode` (`Confirm | Auto | Flow | Open`), `active_model`, `active_effort`, `allowed_child_models`, `cut_threshold_bps`, `dirty_files`.
  2. **`dag: TranscriptDag`:** Immutable node arena $V$ (each node holding immutable `Block.source` UTF-8 bytes), `parent`, `heads`, `active_head`, `active_branch`, `cuts`, `children: BTreeMap<AgentId, ChildDag>`, `usage: UsageLedger`, `uncertain_count`, `next_seq`.
  3. **`fleet: FleetTurnMachine`:** `agents: BTreeMap<AgentId, AgentTurn>` (with reserve-at-spawn / refund-at-settle `FuelBudget`), **`steer_queue: SteerQueue`**, **`cooldowns: BTreeMap<ProviderId, CooldownState>`**, **`bg_tasks: BTreeMap<TaskId, BgTaskState>`**, and `mailboxes`.
  4. **`consent: ConsentQueue`:** **`owner: OwnerState`** (folded cleanly inside `ConsentQueue`), `pending_hooks`, and `box_queue`.
- **`UiState` ($\Sigma_{\text{ui}}$):**
  5. **`composer: PromptComposer`:** UTF-8 `draft`, cursor byte offset, folded `PasteChip` map, `@path:L1-L2` / picture attachments, recall cursor, `undo_stack`, `ctrl_c_armed_until`.
  6. **`viewport: ViewportState`:** Logical scroll anchor `FollowEnd | At(Place)`, `Selection : Option<(Place, Place)>`, active-turn monotonic `TurnWidths`, `news_override`, and **one closed `Overlay` sum type** (`None | SlashMenu | PathPicker | Pager | AgentInspector(AgentId) | ModelEffort | TreeRewind | Usage | Login`).

Transitions run through the 4-stage Lifting Contract (`effects = []`, preserving `session' == session` on all **C4** presentation events):
$$\mathsf{step} : (\Sigma_{\text{session}} \times \Sigma_{\text{ui}}) \times \mathsf{Event} \to (\Sigma_{\text{session}}' \times \Sigma_{\text{ui}}') \times \text{List}\langle\mathsf{Effect}\rangle, \qquad \mathsf{due} : (\Sigma_{\text{session}} \times \Sigma_{\text{ui}}) \to \text{Option}\langle\text{MonoMs}\rangle$$

---

## 4. Meta-Axioms (`M1–M3`) & Domain Axioms (`H1–H7`)

- **`M1` ($k \le 3$ Completeness):** All 26 daily workflows `T01–T26` resolve in $\le 3$ typed stages with `7/7` Tier-1 family irredundancy, `27/27` owned-operator irredundancy, and C1/C2/C4 negative-control calibration ([`scripts/check_basis.py`](../../scripts/check_basis.py), `tests/basis.rs`).
- **`M2` (CRUD & C1–C5 Closure):** Full Construct / Observe (`--jsonl`) / Restore (`resume`, `Alt+T` `/tree`) / Delete (`gc`, `logout`) closure; Zero-Scraping (**C1**), Zero-Retyping (**C2**), $< 2\text{ ms}$ p99 echo (**C3**), pure read-only observation (**C4**), Reified Effects + `#[tauten::persisted]` (**C5**).
- **`M3` (Faithfulness):** Every safety theorem is paired with a progress or `iff` theorem over shipped Ring-0 Rust (or 1:1 `layout-calc` differential oracle).

| Axiom | Law Summary | Concrete Defect Eliminated |
| :--- | :--- | :--- |
| **`H1`** | **Closed-Block Monotonicity, `CC-MD` & `Place` Round-Trip:** Closed blocks immutable; `CC-MD` excludes retroactive setext underlines & reference link defs (`stream_equals_batch_on_close`); 4-row running tail; `Cells.Sticky` (`S1–S11`); `resolve_W(locate_W(p)) == Some(p)` over `Block.source`. | Streaming scroll bounce, retroactive heading/link reflow, & stream-vs-resume layout drift. |
| **`H2`** | **Non-Suspending Echo, Causal `t_last_empty` Consent (`iff`) & Zero-Idle Wake:** `#[tauten::non_suspendable]` `< 1 ms` echo; `answer_accepted ⟺ shown_at.is_some() ∧ gave_at == Some(t_gave) ∧ t_last_empty >= t_gave + δ(b)` (`AH6`); 1-key prefix-free `Esc` (`Alt+T` `/tree`); `due == None` at idle. | Typing spikes, upper-bound `poll` consent hijacks, display-lag races, & `Esc Esc` prefix ambiguity. |
| **`H3`** | **Append-Only DAG, Eager Detached-Head Reachability & Monotone `Cut(κ)` Projection:** $V \subseteq V'$ + $\forall u \in V', \exists b \in \text{heads}', u \in \text{ancestors}(b)$ (detached appends eagerly register `heads["detached/<new_id>"] := new_id` and `rewind` preserves all `heads`); `rewind` vs `fork`; `project_ctx` stops at nearest `Cut(κ)` (`parent(cut) == Some(κ.cut_ancestor)`, 0 nodes $\le \kappa.\text{cut\_ancestor}$), shrinks iff `tokens(κ) < tokens(replaced)`. | Branch truncation or unarchived detached-tip loss on rewind, non-shrinking cuts, & opaque compaction amnesia. |
| **`H4`** | **Canonical `ModelItem` IR, Per-Byte Homomorphism, `(provider_id, wire_kind)` Isolation & Honest Accounting:** `feed(s, a++b)` per-byte Mealy homomorphism; `ProviderSig` retained iff `(provider_id, wire_kind)` matches; unsigned `Thought` omitted cleanly; `Reported(u64) \| Unknown`. | Multi-origin `openai_chat` / cross-wire signature `400`s, unsigned thinking `400`s, & BPE lies. |
| **`H5`** | **Intent-Before-Dispatch, `project_ctx` Bracketedness, `policy::evaluate` & Reserve Fuel:** `flock` + blob-before-ref + `JournalIntent` (`Uncertain` on crash); turn-boundary + `StopReason::Cancelled` $\implies$ `project_ctx_well_bracketed` (`AH5`); `ReadOnly` child attenuation; reserve-at-spawn / refund-at-settle fuel. | Orphaned-`tool_use` / mid-stream `Esc` `400` wedges, parallel child fuel overspend, & crash double-exec. |
| **`H6`** | **Positive Allowlist Sanitizer, Direct `Block.source` Copy & `40..=300` Look-Plates:** Printable Unicode allowlist (blocking C0/C1/ESC/DEL, `LRM`/`RLM`/isolates, Tag block `U+E0000..=U+E007F`); direct `Block.source` slice (`copy_W1 == copy_W2`); `FrameAuditor` across 4 palettes × 261 widths `40..=300`. | Invisible bidi/Tag prompt smuggling, copied `│` gutters/expanded tabs, & tier-boundary clipping. |
| **`H7`** | **Zero-Scraping Machine Plane & Zero-Retyping Composition:** `#[tauten::persisted]` `--jsonl` (`StreamRec<T>`) + `collet.loc.v1` (`haft locs`); optional external `tally` seam; `/dev/tty` `LendTty` into `strop` & `seam` (`Event::TtyReturned` reset). | In-process plugin/KB bloat, array-envelope `jq` glue, & manual path retyping. |
