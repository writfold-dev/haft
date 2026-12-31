# The Haft Mathematical Model ($\mathcal{M}_{\text{haft}}$)

> **Identity:** `haft` is the pure-Mealy human grip ($\mathcal{H}_{\text{tty}}$) over stochastic frontier-model token streams ($\mathcal{L}_{\text{LLM}}$) and bounded local execution ($\mathcal{T}_{\text{exec}}$), grounded in an append-only branchable transcript DAG ($\mathcal{S}_{\text{tx}}$).

---

## 1. The Four Irreducible Physical Substrates

1. **$\mathcal{L}_{\text{LLM}}$ — Multi-Provider Stochastic Token Stream:**
   Stateless remote conditional generator $P(y \mid x_{\le W})$ over HTTPS/SSE (`rustls`), emitting arbitrarily split TCP byte chunks containing interleaved thought/reasoning deltas + opaque replay tokens (`ProviderSig`), assistant text deltas, streamed JSON tool arguments, prompt-cache counters, rate-limit headers, and stop reasons across four dialects (`openai_responses`/Astra, `anthropic_messages`, `gemini_stream`, `openai_chat`).
2. **$\mathcal{T}_{\text{exec}}$ — Bounded Tool & Subagent Execution Runtime:**
   Dedicated OS child process groups (`setpgid`), non-blocking stdout/stderr pipes, parallel tool batches (`read`, `patch`, `exec`, `agent`), scoped subagent trees with attenuated fuel and FIFO mailboxes, and clean external process/JSONL boundaries into `tally`, `kerf`, `rg`/`fd`, and `gripsack`.
3. **$\mathcal{S}_{\text{tx}}$ — Durable Branchable Transcript & Context Store:**
   Append-only rooted tree $\mathcal{G} = (V, \text{parent}, h, K)$ persisted in `$XDG_STATE_HOME/haft/sessions/<id>.jsonl` + SHA-256 content-addressed blobs, surviving `SIGKILL` / power loss without double execution and supporting lossless `rewind`, `fork`, and compaction cuts `Cut(κ)`.
4. **$\mathcal{H}_{\text{tty}}$ — Human Visual & Motor Terminal Surface:**
   Explicit `/dev/tty` descriptor painting an integer cell viewport $(C \times R)$ across `Obsidian Graphite` dark, `Cotton Paper` light, `Ansi16`, and `NoColor`/`ASCII` (`40..300` cols), governed by oculomotor reading stability and `< 1 ms` median keystroke echo.

---

## 2. Adversaries (`A1–A8`) & Host Assumptions (`AH1–AH4`)

- **Adversaries Defeated:**
  - **`A1` (Packet-Boundary & Mid-Construct Splits):** TCP `read(2)` splitting UTF-8/SSE/JSON frames or unclosed Markdown `**`/tables causing upward row reflow.
  - **`A2` (Typeahead / Stale-Frame Consent Hijack):** Buffered `Enter` (`came < t_gave`) approving a newly raised permission box before the operator saw the frame.
  - **`A3` (Orphaned Tool-Call HTTP `400` Wedge):** `Esc` or crash leaving `tool_use` without a matching `tool_result`.
  - **`A4` (Crash-Replay Double Execution):** Re-running an unclosed mutating command after power loss or `SIGKILL`.
  - **`A5` (Cross-Provider Signature & Token Corruption):** Forwarding foreign `ProviderSig` bytes across provider switches (`HTTP 400`) or printing guessed token/`0` cache counts.
  - **`A6` (Destructive Rewind & Amnesiac Compaction):** Erasing sibling branches on rewind or losing pre-cut reads and `tally` obligations on compaction.
  - **`A7` (Escape/Bidi Injection & Gutter Copy Poisoning):** Untrusted `\x1b]52` / `\u{202e}` bytes or copying `│` gutters and soft-wrap line breaks.
  - **`A8` (Zombie Subprocesses & Idle Polling Drain):** Leaking grandchild process locks on cancel or waking the CPU at `12–200 Hz` while idle.
- **Host Assumptions:** `AH1` (POSIX atomic append/`fsync`/`rename` + non-blocking `/dev/tty` `poll(0)`), `AH2` (`setpgid` + `killpg` descendant reaping), `AH3` (`CLOCK_MONOTONIC` ordering; wall-clock `at` archival only), `AH4` (1-cell ASCII + `DECSTBM` / `DECSET 2026` with row-diff fallback).

---

## 3. Factored State Algebra (Zero God-Objects)

Instead of legacy `Engine` (48 fields) + `Scene` (38 fields) + `Present` (70 fields), `haft` factors $\Sigma = \Sigma_{\text{session}} \times \Sigma_{\text{ui}}$ into **five small orthogonal components** ($\le 16$ fields each):

1. **`TranscriptDag` ($\Sigma_{\text{dag}}$):** Immutable node arena $V$, active leaf $h$, branch heads, `Reported(u64) | Unknown` token/cache/byte ledger.
2. **`FleetTurnMachine` ($\Sigma_{\text{turn}}$):** `BTreeMap<AgentId, AgentTurn>` tracking `(TurnPhase, BatchSlots, FuelBudget, LiveStreamBuffer, CancelState)`.
3. **`ConsentQueue` ($\Sigma_{\text{consent}}$):** FIFO queue of `HookConsult(ConsultToken) | OperatorBox { id, drew, shown, gave, digest }`.
4. **`PromptComposer` ($\Sigma_{\text{editor}}$):** Grapheme `Draft`, folded `PasteChip` map, `@path:L1-L2` / picture attachments, recall cursor, and mid-turn `SteerQueue`.
5. **`ViewportState` ($\Sigma_{\text{view}}$):** Logical scroll anchor `FollowEnd | At(Place)`, `Selection : Option<(Place, Place)>`, active-turn monotonic `TurnWidths`, and **one closed `Overlay` sum type** (`None | SlashMenu | PathPicker | Pager | AgentInspector | ModelEffort | TreeRewind | Usage | Login`).

Transitions and wake scheduling are pure functions (`effects = []`):
$$\mathsf{step} : (\Sigma_{\text{session}} \times \Sigma_{\text{ui}}) \times \mathsf{Event} \to (\Sigma_{\text{session}}' \times \Sigma_{\text{ui}}') \times \text{List}\langle\mathsf{Effect}\rangle, \qquad \mathsf{due} : (\Sigma_{\text{session}} \times \Sigma_{\text{ui}}) \to \text{Option}\langle\text{MonoMs}\rangle$$

---

## 4. Meta-Axioms (`M1–M3`) & Domain Axioms (`H1–H7`)

- **`M1` ($k \le 3$ Completeness):** All 24 daily workflows `T01–T24` resolve in $\le 3$ typed stages with 100% Tier-1 irredundancy (`tests/basis.rs`).
- **`M2` (CRUD & C1–C5 Closure):** Full Construct / Observe (`--jsonl`) / Restore (`resume`, `/tree`) / Delete (`gc`, `logout`) closure; Zero-Scraping (**C1**), Zero-Retyping (**C2**), $< 2\text{ ms}$ p99 echo (**C3**), pure read-only observation (**C4**), Reified Effects + `#[tauten::persisted]` (**C5**).
- **`M3` (Faithfulness):** Proofs verify shipped Ring-0 Rust over real partial streams, `Esc` aborts, consent timing, and `Uncertain` crash states.

| Axiom | Law Summary | Concrete `pi` Failure Eliminated |
| :--- | :--- | :--- |
| **`H1`** | **Monotonic Stream & Viewport Stability:** Closed blocks immutable; Construct-Close Markdown prevents upward reflow; 4-row running tail; `Cells.Sticky` (`S1–S11`) zero-jitter sticky header; `Place` survives width resize. | Streaming scroll bounce & open-table/heading reflow jitter. |
| **`H2`** | **Non-Suspending Echo, Frame-Stamped Consent & Zero-Idle Wake:** `#[tauten::non_suspendable]` `< 1 ms` echo; `Owner` proves `came >= t_gave` (`older_never_answers`) + `Enter` bounce guard; `due == None` (`0` Hz) at idle. | `15–80 ms` GC/hook typing lag & buffered-`Enter` accidental approvals. |
| **`H3`** | **Append-Only DAG & Lossless `Cut(κ)` Lens:** Zero history nodes overwritten; `rewind`/`fork` preserve sibling branches in `/tree`; `Cut(κ)` shrinks prompt window while keeping 100% of pre-cut nodes in `Ctrl+O` (`PRE-CUT`). | Destructive rewind & opaque compaction amnesia. |
| **`H4`** | **Canonical `ModelItem` IR, Chunk-Split Homomorphism & Honest Accounting:** $F(a \mathbin{+\!\!+} b) = F(b) \circ F(a)$; same-wire `ProviderSig` preserved, foreign `ProviderSig` stripped on switch; `Reported(u64) \| Unknown` (never `0`). | Cross-provider signature `HTTP 400`s & heuristic BPE token lies. |
| **`H5`** | **Intent-Before-Dispatch, Batch Bracketedness & Bounded Cancel:** `fsync`ed `JournalIntent` before spawn (`Uncertain` on crash, 0 double-exec); `Call(c_i) <-> Result(c_i)` bijection on every `Esc`/crash; attenuated child fuel; lossless `TakeBack`. | Orphaned-`tool_use` HTTP `400` session wedges & zombie child processes. |
| **`H6`** | **Sanitized Display, Gutter-Free Copy & Look-Plate Coherence:** C0/C1/ESC/bidi sanitizer; `Selection::text` (`cut_joins`) strips gutters/wraps; `FrameAuditor` (`INV-GRID/KEYCAP/ALIGN/CONTRAST/ACCENT/NO-COLOR`) across 4 palettes × 6 widths. | Copied `│` box gutters, unreadable light-terminal colors, clipped hints. |
| **`H7`** | **Zero-Scraping Machine Plane & Zero-Retyping Composition:** `#[tauten::persisted]` `--jsonl` (`Stream<Rec<s>>`) + `collet.loc.v1`; external `tally` JSONL seam; `/dev/tty` `LendTty` into `strop` & `seam` (`Event::Back` reset). | In-process TypeScript plugin/widget bloat & manual path copy-pasting. |
