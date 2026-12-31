# RFC 2: Ring 0 `haft-kernel` (6 Pure Calculi) & Complementary 7-Layer Verification Matrix

- **Status:** Accepted (Clean-Slate 1.0 Baseline — Pre-M1 Bootstrap)
- **Date:** 2026-12-31
- **Owner:** Tarek Nawara
- **Axioms:** `M3`, `H1–H6`
- **Basis Tasks:** `T01`, `T02`, `T06`, `T08`, `T10–T12`, `T21`

---

## 1. Purpose & Ring 0 Constraints

Every decision in `haft`—where a column gives way, whether a sticky prompt yields clearance, whether a timestamped keystroke resolves an approval box, how `policy::evaluate` classifies tool risk across modes and read-only subagents, how parallel tool calls reserve/refund subagent fuel and synthesize interruption tombstones, which ancestor nodes enter a provider prompt after a compaction cut, and where an SSE or JSON-delta frame splits—lives in **`crates/haft-kernel`** (Ring 0).

`crates/haft-kernel` obeys strict mechanical constraints enforced by `tauten.v2.toml` and `scripts/check_architecture.py`:
- `#![no_std]` (using `core` + `alloc` only where bounded arenas/vectors are needed; zero `std`), `#![forbid(unsafe_code)]`.
- `effects = []`, `allowed_deps = []`, `external_deps = []` (**zero Cargo dependencies**).
- Zero floats (`f32`/`f64`), zero `panic!` / `unwrap` / `expect`, zero slice indexing `s[i]`, zero unchecked arithmetic (`checked_*` / `saturating_*` only), zero `#[allow]` or `#[expect]`.
- Advisory production footprint: **`~3k–4k` prod Rust SLOC** across **six orthogonal modules**—kept lean so Charon/Aeneas extraction, Lean 4 compilation, and in-Lean `Tauten.Calibrate` run in **`< 2 min`** (never enforced as an arbitrary repo/crate SLOC failure wall; modularity is enforced by Tauten's per-function cognitive-complexity and nesting rules).

---

## 2. The Six Ring-0 Calculi (`crates/haft-kernel/src/`) & Exact Theorems

### 2.1 Calculus 1: `cell_layout` (`~1.0k–1.2k` SLOC) — Integer Geometry, Sticky Headers & `Block.source` `Place`

Verified via unbounded Lean 4 proofs (`proofs/Layout/{Row,Cut,Sticky,C4,Place}.lean`) compiled to the native **`layout-calc`** differential oracle and locked 1:1 to `haft_kernel::cell_layout` across **50,000 `proptest` vectors + `differential_vectors.in`**:

1. **`row::place(items: &[Spec], width: u16) -> LaidRowCols` (`R1–R6`):**
   - Rank-ordered horizontal column solver over `(want, min, reserve, rank, align)`.
   - **Proved laws:** `R1 (place_total)` (total for all `width: u16` and slice lengths), `R2 (place_within)` ($\sum_i \text{width}_i + \text{gutters} \le \text{width}$ whenever feasible; deterministic rank-order dropping otherwise), `R3 (place_apart)` ($\ge \text{gutter}$ blank cells between visible columns), `R4 (place_order)` (strict left-to-right preservation), `R5 (place_stays)` & `R6 (place_still)` (fluctuations of `want` within `reserve` move **zero** neighbor coordinates, `Axiom H1`).
2. **`cut::keep(widths: &[u8], limit: u16, ellipsis_cells: u8) -> CutSpan` (`C1–C3`):**
   - Glyph-boundary clipping: `C1 (keep_whole)` (never splits a multi-cell glyph), `C2 (keep_fits)` (clipped width + ellipsis $\le \text{limit}$), `C3 (keep_most)` (maximal fitting prefix).
3. **`sticky::resolve(prompts: &[PromptSpan], top: u32, viewport_h: u16) -> StickyPlan` (`S1–S11`):**
   - 2-row pinned prompt header solver (`sticky_rows in {0, 2}` for `viewport_h >= 8`, `0` for `viewport_h < 8`).
   - **Proved laws (`S1–S11`):** `height_conserved` (`sticky_rows + body_rows == viewport_h`), `never_occludes_any_prompt` (2-row arrival clearance yields `sticky_rows = 0` whenever the next prompt begins in `[top, top + 2)`), `zero_jitter_stability` (every visible body row $r$ stays at screen coordinate $r - \text{top}$), `jump_lands_unpinned`, `pre_cut_iff`, and `rewound_iff`.
4. **`c4::{track_fill, stop_at, window_follow}` (`C4.1–C4.3`):**
   - Integer meter fill (`0` lit cells iff `share == 0`; `n` lit cells iff `share == 100%`; monotone non-decreasing), `/effort` slider stop coordinates, and scroll-window follow clamping.
5. **`place::{locate, resolve, copy_source}` (Direct `Block.source` UTF-8 Indexing):**
   - `Place { block: BlockId, part: BlockPart, byte_offset: u32 }` indexes **immutable UTF-8 source bytes of `Block.source(part)`** (`part != BlockPart::Chrome`), retiring brittle `tab_map` and `RowJoin` string reconstruction completely.
   - **Proved non-trivial laws (`Place.lean`):**
     - `place_roundtrip`: For every width $W \in [40, 300]$ and every valid UTF-8 char-boundary `Place` $p$ in a non-chrome part, `resolve_W(laid_W, locate_W(laid_W, p)) == Some(p)`.
     - `copy_width_independent`: Direct `Block.source` slice extraction satisfies `copy_W1(p1, p2) == copy_W2(p1, p2)` across all widths $W_1, W_2 \in [40, 300]$ (structurally excluding `│ `/`┆ `/`▎ ` gutters, line numbers, fold banners, 4-space expanded tabs, and soft-wrap breaks).
     - `copy_survives_growth`: Appending deltas or blocks after `max(p1, p2)` leaves `copy_source(p1, p2)` byte-identical.

### 2.2 Calculus 2: `turn_machine` (`~650–850` SLOC) — Pure Mealy Turn, Batch & Reserve-Fuel Reducer

Extracted directly to Lean 4 via Charon/Aeneas (`proofs/Kernel/TurnMachine.lean`). Pairs every safety invariant with an explicit progress or conservation theorem so a vacuous do-nothing reducer fails immediately:

```rust
pub enum TurnPhase {
    Idle,
    OpeningStream { req_id: u64 },
    Streaming { req_id: u64, calls_closed: u16 },
    Consulting { batch_id: u64 },
    ExecutingBatch { batch_id: u64 },
    Cancelling { batch_id: Option<u64>, reason: AbortReason },
}

pub enum SlotState {
    AwaitingConsult { token_id: u64 },
    Approved { token_id: Option<u64> },
    Dispatched { intent_seq: u64 },
    Completed(ResultKind),
    SynthesizedTombstone(TombstoneKind), // Interrupted | Uncertain | Refused
}
```

- **Proved Charon/Aeneas Theorems (`T1–T7` in `TurnMachine.lean`, calibrated by `Tauten.Calibrate`):**
  - **`T1` (`admissible_prompt_starts_turn` — Progress):** From `TurnPhase::Idle` with `rem_reqs > 0` and non-empty prompt `p`, `step_turn(Idle, SubmitPrompt(p))` advances to `OpeningStream { req_id }` and emits `TurnCmd::OpenProviderStream(req_id)`.
  - **`T2` (`dispatch_needs_pass` — Safety):** No batch slot enters `Dispatched` unless `policy::evaluate` returned `AutoAllow` (with `HookPort` pass if active) or a token-matched `ConsultVerdict::Allow(token_id)` was applied.
  - **`T3` (`verdict_needs_token` — Safety):** A stale or mismatched `ConsultToken` never transitions any `AwaitingConsult` slot to `Approved`.
  - **`T4` (`approved_slot_dispatches_on_ack` — Safety & Progress):** `TurnCmd::SpawnTool(call_id)` is never emitted before `JournalAck(intent_seq)`, and receiving `JournalAck(intent_seq)` on an `Approved` slot deterministically advances it to `Dispatched { intent_seq }` and emits `SpawnTool(call_id)`.
  - **`T5` (`batch_well_bracketed` — Safety & Progress):** No transition exits `ExecutingBatch` (to `OpeningStream` or `Idle`) unless **every** `Call(c_i)` holds `Completed(_)` or `SynthesizedTombstone(_)`, and completing/cancelling the final open slot deterministically advances out of `ExecutingBatch`; `Esc` during `Streaming` records `StopReason::Cancelled` and discards any unclosed `Call` fragment in `ArgFrameTracker`.
  - **`T6` (`steer_park_and_takeback_lossless` — Round-Trip):** Queuing a mid-turn `SteerDraft(d)` into `FleetTurnMachine.steer_queue` followed by `TakeBack` before consumption restores `d` byte-for-byte.
  - **`T7` (`fuel_conserved` — Reserve-at-Spawn / Refund-at-Settle Conservation):** Spawning child `c` with `child_budget` requires `child_budget <= parent.remaining` and **immediately deducts** `parent.remaining -= child_budget` at spawn; settling child `c` **refunds** `parent.remaining += child.remaining`, preserving $\sum_{a \in \text{Active}} B_a.\text{remaining} + \sum_{a \in \text{All}} \text{consumed}(a) = B_{\text{root}}^{\text{init}}$ across parallel batches.

### 2.3 Calculus 3: `transcript` (`~550–750` SLOC) — Append-Only DAG, Turn Boundaries, `Cut(κ)` & `ProviderSig`

Extracted directly to Lean 4 via Charon/Aeneas (`proofs/Kernel/Transcript.lean`):

- **Proved Charon/Aeneas Theorems (`T8–T15` in `Transcript.lean`, calibrated by `Tauten.Calibrate`):**
  - **`T8` (`admissible_append_extends_dag` — Progress):** Valid `append_node(G, parent, node)` returns `Ok((G', new_id))` with `new_id ∉ V` and `V' = V ∪ {new_id}`.
  - **`T9` (`dag_node_monotonicity` — Safety):** Every DAG operation preserves $V \subseteq V'$, immutable node payloads `lookup(G', u) == lookup(G, u)`, and immutable ancestry `ancestors(G', u) == ancestors(G, u)` for all $u \in V$.
  - **`T10` (`universal_head_reachability` — Eager Detached-Head Non-Truncation Safety):** Every operation (`append_node`, `rewind`, `fork`, `append_cut`) — via eager `heads["detached/<new_id>"] := new_id` registration on detached appends and non-destructive `heads` preservation on `rewind`/`fork` — preserves $\forall u \in V',\ \exists b \in \text{dom}(\text{heads}(\mathcal{G}')),\ u \in \text{ancestors}(\mathcal{G}', \text{heads}(\mathcal{G}')[b])$ at **every** reachable step (rejecting both destructive rewind truncation and lazy detached appends that leave detached tips floating outside `heads`).
  - **`T11` (`rewind_and_fork_turn_boundary_iff` — Safety & Progress `iff`):** `rewind(G, v)` and `fork(G, fresh_name, v)` succeed (`Ok(G')`) **iff** `v ∈ V ∧ is_turn_boundary(G, v)` (plus `fresh_name ∉ dom(G.heads)` for `fork`); `rewind` moves `active_head := v` and `active_branch := None` without mutating existing entries in `heads` (eagerly archiving any uncovered tip), whereas `fork` inserts new named branch head `heads'[fresh_name] == v`.
  - **`T12` (`cut_preserves_dag_and_shrinks_ctx_iff` — Monotone Projection & Exact `iff`):** Appending `c = Cut(κ)` (`parent(c) == Some(κ.cut_ancestor)`, `is_turn_boundary(G, κ.cut_ancestor)`) preserves 100% of `V`; `project_ctx(G', h', target)` stops at the nearest `Cut(κ)` node on `ancestors(h')`, emitting `[CutContext(κ)]` + nodes strictly newer than `c` and **zero** nodes at or before `κ.cut_ancestor`; and `wire_tokens(project_ctx(G', c, t)) < wire_tokens(project_ctx(G, h, t))` **iff** `wire_tokens(CutContext(κ)) < wire_tokens(project_ctx(G, h, t))`.
  - **`T13` (`project_ctx_well_bracketed` — Wire-Level A3 Soundness):** For **every** reachable well-formed `(G, h)` with `is_turn_boundary(G, h)` and **every** `target: ProviderTarget`, every `Call(c_i)` in `project_ctx(G, h, target)` carries closed JSON object bytes and is paired 1-to-1 with its matching `ToolResult(c_i)` in the immediately following batch message (making bracketing `HTTP 400` unreachable under `AH5`).
  - **`T14` (`provider_sig_isolated_iff` — Bidirectional `iff`):** For every `Thought` item in `project_ctx(G, h, target)`, `sig` is retained (`Some(s)`) **iff** `(s.provider_id, s.wire_kind) == (target.provider_id, target.wire_kind)`, and stripped to `None` otherwise (`Axiom H4`).
  - **`T15` (`unknown_never_zero` — Honest Accounting):** `fold_usage` folds `Reported(a) + Reported(b) = Reported(a + b)` and never conflates `Unknown` with `Reported(0)`.

### 2.4 Calculus 4: `policy` (`~150–250` SLOC) — Permission Modes, Child Attenuation & Retry Cooldown

Extracted directly to Lean 4 via Charon/Aeneas (`proofs/Kernel/Policy.lean`):

- **`policy::evaluate(mode: PermissionMode, call: &ClassifiedCall, cap: AgentCap) -> PolicyDecision`** (`AutoAllow | Ask(RiskTag) | Deny(DenyReason)`) plus pure `cooldown::next_backoff_ms(step, retry_after_ms)`.
- **Proved Charon/Aeneas Theorems (`T16–T18` in `Policy.lean`, calibrated by `Tauten.Calibrate`):**
  - **`T16` (`readonly_child_never_mutates`):** `cap == AgentCap::ReadOnly ∧ call.effect != EffectClass::ReadInWorktree ⟹ evaluate(mode, call, cap) == PolicyDecision::Deny(ReadOnlyAgent)` across every mode (including `Mode::Open`).
  - **`T17` (`danger_requires_ask_unless_open_iff`):** For `cap == AgentCap::Standard` and `call.risk == RiskTag::DangerOutsideOrPublish` (`OutsideWorktree | NetworkAccess | Publish`), `evaluate(mode, call, cap) == PolicyDecision::AutoAllow` **iff** `mode == PermissionMode::Open` (otherwise `Ask(DangerOutsideOrPublish)`).
  - **`T18` (`mode_monotonicity`):** Under `Confirm ⊑ Auto ⊑ Flow ⊑ Open`, raising `mode` never demotes `AutoAllow` to `Ask`, and lowering `mode` never promotes `Ask` to `AutoAllow`.

### 2.5 Calculus 5: `surface` (`~500–650` SLOC) — Causal `Owner` Consent, Prefix-Free `KeyCanon` & Allowlist Sanitizer

`surface::{owner, key_canon}` extract directly to Lean 4 via Charon/Aeneas (`proofs/Kernel/{Owner,KeyCanon}.lean`); `surface::sanitize` is verified by surgical `#[cfg(kani)]` + `libFuzzer`:

1. **`surface::owner` (`OwnerState` inside `ConsentQueue`, `step_owner`, `due_owner`):**
   - **Proved Charon/Aeneas Theorems (`T19–T22` in `Owner.lean`, calibrated by `Tauten.Calibrate`):**
     - **`T19` (`consent_accept_iff` — Bidirectional Safety & Progress `iff`):** When `active_box = Some(b)` and valid box-answer keystroke $k$ arrives with unread-poll lower-bound `t_last_empty`, `step_owner` emits `OwnerAction::AnswerBox(b.id, verdict(k))` **if and only if** `b.shown_at.is_some() ∧ b.gave_at == Some(t_gave) ∧ t_last_empty >= t_gave + δ(b)` where `δ(b) = δ_disp + δ_settle(b)` (`50 ms + 950 ms = 1,000 ms` initial empty-prompt focus; `50 ms + 250 ms = 300 ms` post-tab-switch, `AH6`).
     - **`T20` (`only_a_word_gives`):** While `prompt_draft_non_empty == true`, `b.gave_at` remains `None` until explicit `Ctrl+G` focus handoff.
     - **`T21` (`post_box_enter_dropped_chars_pass`):** Within `post_box_guard_until` after box dismissal or `Event::TtyReturned` (`LendTty` return), `Key::Enter` is dropped while printable character keys pass immediately to `PromptComposer`.
     - **`T22` (`idle_due_is_none`):** When no turn timer runs and `shown_at` / `post_box_guard_until` have settled, `due_owner(s) == None` (`0` wakeups/sec).
2. **`surface::key_canon` (`check_keymap`):**
   - **Proved Charon/Aeneas Theorem (`T23` in `KeyCanon.lean`):**
     - **`T23` (`keycanon_prefix_free`):** `check_keymap(table) == Ok(())` implies no binding is a prefix of another binding in the same posture, every chord has length $\le 2$, and **`Key::Esc` is strictly a 1-key (`len == 1`) non-quitting unwind/interrupt binding in every posture** (banning `[Esc, Esc]` chords; `/tree` binds cleanly to **`Alt+T`**).
3. **`surface::sanitize` (`sanitize_display` — Positive Printable Unicode Allowlist):**
   - Allows `\n` (stripping preceding `\r`), expands `\t` visually to 4 spaces (while raw `\t` remains untouched in `Block.source`!), and passes a scalar `ch` verbatim **iff** `ch ∈ 0x20..=0x7E` or `ch >= U+00A0` is an assigned printable Unicode scalar (`L*`, attached `M*`, `N*`, `P*`, `S*`) outside all excluded control/invisible/bidi blocks: C0/DEL/C1, **all** bidi controls (`U+061C` ALM, `U+200E` LRM, `U+200F` RLM, `U+202A..=U+202E`, `U+2066..=U+2069`), zero-width/soft-hyphen/BOM/variation selectors (`U+00AD`, `U+180E`, `U+200B..=U+200D`, `U+2060..=U+2064`, `U+FE00..=U+FE0F`, `U+FEFF`, `U+E0100..=U+E01EF`), `U+2028`/`U+2029`, `U+FFF9..=U+FFFC`, **Unicode Tag block `U+E0000..=U+E007F`**, private-use, surrogates, and noncharacters. All other scalars/bytes render visibly as `\xHH` / `\u{HHHH}`.

### 2.6 Calculus 6: `stream_acc` (`~350–450` SLOC) — Per-Byte Mealy SSE & JSON-Delta Framers

Both `sse::SseAccumulator` (`\n` / `\r\n` / `\r` framing + `max_frame_bytes` cap) and `json_delta::ArgFrameTracker` (string/escape-aware balanced JSON object tracker) implement **`feed : (State, &[u8]) -> (State, Vec<Ev>)` strictly as a per-byte fold over `step_byte : (State, u8) -> (State, Option<Ev>)`** (with zero slice-boundary `.len()` branching):

- **Proved Charon/Aeneas Theorem (`T24` in `StreamAcc.lean`, calibrated by `Tauten.Calibrate`):**
  - **`T24` (`stream_feed_homomorphic` — Unbounded Unit & Chunk-Split Homomorphism):** For all states $s$ and arbitrary byte slices $a, b$:
    $$\mathsf{feed}(s, \varepsilon) = (s, []) \quad\land\quad \mathsf{feed}(s, a \mathbin{+\!\!+} b) = \text{let } (s_1, e_1) = \mathsf{feed}(s, a);\ \text{let } (s_2, e_2) = \mathsf{feed}(s_1, b);\ (s_2, e_1 \mathbin{+\!\!+} e_2)$$
- Paired with surgical `#[cfg(kani)]` harnesses and `fuzz/{sse,json_delta}` verifying bit-precise `\r\n`, multi-byte UTF-8, `\"` / `\uXXXX` JSON escapes, and `FrameOverflow` bounds of `step_byte`.

---

## 3. Honest Complementary 7-Layer Verification Matrix

Rather than claiming "zero overlap" or pretending differential/protocol specs are code extraction, `haft` states **how each of its seven verification layers connects to shipped Rust** and which exact subsystem it owns:

| Layer | Boundary & Subsystem Owned | Authoritative Tool & Bridge to Shipped Rust | Exact Artifacts & Theorems / Invariants | Non-Vacuity / Calibration Gate |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Static effect purity, inward DAG, linear handles, non-suspendable hot path, persisted schemas & per-function complexity** | **Tauten v2.11 (`cargo tauten check`)** directly over Rust MIR/HIR | `tauten.v2.toml`: `TAU-E001` (`effects = []` on Rings 0, 1, 2, 4, `host_pure`, `haft-basis-tests`), `TAU-M002..M005` (`deny = ["openssl", "rusqlite", ...]`), `TAU-S050..S051`, `TAU-P001..P002`, `TAU-R006`, `TAU-A008`, `TAU-A020`, `TAU-C001..C004` (`16/20/24`), `TAU-U003..U004` | Zero ratchet/baseline files + standalone `tests/tauten-planted/` must trigger every planted rule ID |
| **2** | **Code-level sequential Ring-0 state machines (`turn_machine`, `transcript`, `policy`, `surface::{owner,key_canon}`, `stream_acc` fold)** | **Lean 4 via Charon/Aeneas (`proofs/Extracted/`)** directly over shipped Rust | `proofs/Kernel/{TurnMachine,Transcript,Policy,Owner,KeyCanon,StreamAcc}.lean` proving **all 24 numbered safety, progress & `iff` theorems (`T1–T24`)** | Zero `sorry`/`native_decide`/`bv_decide`; axioms $\subseteq \{\text{propext}, \text{Classical.choice}, \text{Quot.sound}\}$; `Audit.lean` `CALIBRATE_SUMMARY ... failures=0` |
| **3** | **Ring-0 integer layout & `Block.source` `Place` round-trip (`cell_layout`: `Row`, `Cut`, `Sticky`, `C4`, `Place`)** | **Pure Lean 4 specification compiled to native `layout-calc` differential oracle + 50k `proptest` vectors** (avoiding monadic slice-loop WP bloat) | `proofs/Layout/{Row,Cut,Sticky,C4,Place}.lean` proving `R1–R6`, `C1–C3`, `S1–S11`, `C4.1–C4.3`, `place_roundtrip`, `copy_width_independent`, `copy_survives_growth` | 50,000 `proptest` vectors + committed `differential_vectors.in` lock `haft_kernel::cell_layout` 1:1 to `layout-calc` + `Audit.lean` calibration |
| **4** | **Cross-cutting relational DAG invariants & concurrent multi-task / OS / TTY interleavings** | **Alloy 6.2 SAT solver (`models/relational/HaftSession.als` + `mutants/*.als`, `bounded-model`) + TLA+ / TLC (`models/*.tla`)** bridged to Ring 2/3 Rust by deterministic interleaving/fault-injection tests | **Alloy 6.2 (`HaftSession.als`, shipped now):** `DagMonotoneAndReachable`, `ProjectCtxWellBracketedAndCutSound` (incl. mid-stream `ModelCancelled` & mid-batch synthesized tombstone `ToolBatch`), `ProviderSigTupleIsolated`, `FuelConserved`, `ConsentCausalSafetyAndProgress` (`expect 0` UNSAT) + 3 `HappyPath*` `run`s (`expect 1` SAT, `0` inline `Mutant_*`) + `models/relational/mutants/M01..M21_*.als`<br>**TLA+ (`models/`):** `TurnCancel.tla`, `SubagentTree.tla`, `ScreenStamp.tla` | `TAU-A105` Two-Law Calibration: 5 checks `UNSAT` + `5/5` `fact`-stripped `no_transitions` Non-Tautology Probes `SAT` + `21/21` byte-identical `assert` single-line perturbations `SAT`; TLC `.cfg` 0 errors + every `models/mutants/*.cfg` fails on `\* expect:` |
| **5** | **Bit-precise byte framing & positive Unicode allowlist (`step_byte`, `sanitize_display`, CRC32C journal framing)** | **Surgical `#[cfg(kani)]` + `libFuzzer`** directly over Rust byte scanners | Bounded Kani proofs for `\r\n`/UTF-8/JSON-escape `step_byte` transitions, zero forbidden control/bidi/Tag scalars in `sanitize_display`, and CRC32C record framing; `fuzz/{sse,json_delta,markdown,journal}` | All `#[cfg(kani)]` harnesses pass + seeded fuzz corpora run cleanly |
| **6** | **Ring 2 composed `step`, 4 provider wire codecs & power-loss crash recovery** | **Stateful `proptest` + Loopback TLS Golden Replay + `MemJournal::explore_cuts` / `FileJournal` conformance** | 4-stage `step` Lifting Contract (`session' == session` on C4 view events); 4-wire SSE golden + all-pairs `(target_a -> target_b)` `(provider_id, wire_kind)` switch matrix; exhaustive cut-point crash injection (`blob-before-ref`, `ToolIntent -> ToolUncertain`) | Zero lifting/frame violations, zero wire `400`s, zero crash double-execution or dangling blobs |
| **7** | **Ring 4 `CC-MD` Markdown, Swiss Grid Look-Plates, ANSI diffing & $k \le 3$ workflow basis** | **`CC-MD` `proptest` + `FrameAuditor` (`40..=300`) + `VtLineSim` + `tests/basis.rs` (`scripts/check_basis.py`)** | `cc_md_no_upward_mutation` & `stream_equals_batch_on_close`; `.plate` goldens swept across **4 palettes × all 261 widths `40..=300`**; `VtLineSim` 10k sequences; `26/26` `T01–T26` BFS | Zero `!#rrggbb` or contrast errors across 1,044 frames/screen; 0 ghost glyphs; `26/26` PASS + `7/7` family & `27/27` operator irredundancy |

*(Why no Loom? `haft` uses structured message channels and a single synchronous screen-owner thread—zero custom lock-free `unsafe` atomic CAS structures—so Loom is unnecessary. Meanwhile, executable Alloy 6.2 (`models/relational/HaftSession.als`) checks cross-cutting relational session invariants today in pre-M1 via SAT counterexample search, complementing TLA+/TLC concurrency checking and M2 Lean 4 deductive proofs.)*

---

## 4. Zero-Ratchet `tauten.v2.toml` Blueprint

```toml
[components.haft_kernel]
match = ["haft_kernel"]
effects = []
allowed_deps = []
external_deps = []

[components.haft_proto]
match = ["haft_proto"]
effects = []
allowed_deps = ["haft_kernel"]
external_deps = ["serde", "serde_json", "tauten"]

[components.haft_engine]
match = ["haft_engine"]
effects = []
allowed_deps = ["haft_kernel", "haft_proto"]
external_deps = ["serde", "serde_json", "thiserror", "tauten"]

[components.host_pure]
match = ["haft_host::wire_parse::**", "haft_host::ansi_diff::**", "haft_host::pkce::**", "haft_host::crc32c::**"]
effects = []
allowed_deps = ["haft_kernel", "haft_proto", "haft_engine"]
external_deps = ["serde", "serde_json", "sha2", "base64", "tauten"]

[components.haft_host]
match = ["haft_host"]
effects = ["net", "fs.read", "fs.write", "process", "clock", "env"]
allowed_deps = ["haft_kernel", "haft_proto", "haft_engine", "host_pure"]
external_deps = ["tokio", "tokio_rustls", "rustls", "webpki_roots", "rustix", "serde", "serde_json", "sha2", "base64", "thiserror", "tauten"]

[components.haft_view]
match = ["haft_view"]
effects = []
allowed_deps = ["haft_kernel", "haft_proto", "haft_engine"]
external_deps = ["clap", "annotate_snippets", "unicode_width", "serde", "serde_json", "tauten"]

[components.haft_bin]
match = ["haft"]
effects = ["net", "fs.read", "fs.write", "process", "clock", "env"]
allowed_deps = ["haft_kernel", "haft_proto", "haft_engine", "haft_host", "haft_view"]
external_deps = ["clap", "tokio", "tauten"]

[components.haft_basis_tests]
match = ["haft_basis_tests"]
effects = []
allowed_deps = []
external_deps = ["serde", "toml"]

[dependencies_policy]
deny = ["openssl", "openssl-sys", "native-tls", "rusqlite"]

[proofs]
crate = "crates/haft-kernel"
extracted = "proofs/Extracted"
split = "module"

[protocol]
deny_join_handle_drop = true
deny_extern_c_unwind = true

[startup]
enabled = true
strict_ambient = true
deny_test_mocks_in_prod = true

[persisted]
lock_file = "tauten-persisted.lock"
require_boundary_annotations = true
exempt_types = [
  # Read-only third-party SSE wire frames decoded into canonical haft_proto::ModelDelta
  "haft_engine::providers::openai_responses::SseFrame",
  "haft_engine::providers::anthropic_messages::SseFrame",
  "haft_engine::providers::gemini_stream::SseFrame",
  "haft_engine::providers::openai_chat::SseFrame",
]

[modules]
require_component_coverage = true

[structure]
max_cognitive_complexity = 20
max_nesting_depth = 4
max_file_prod_sloc = 400
max_struct_fields = 16
max_enum_variants = 20
max_inherent_methods = 24
deny_panics = true
deny_indexing = true
allow_expect = false
```

*(Note: `[package.metadata.charon]` in `crates/haft-kernel/Cargo.toml` excludes `cell_layout` slice-heavy geometry loops—which are locked 1:1 to `layout-calc` via 50,000 `proptest` differential vectors—while extracting `turn_machine`, `transcript`, `policy`, `surface::{owner, key_canon}`, and `stream_acc`'s per-byte fold so `cargo tauten proofs` finishes in `< 2 min`.)*
