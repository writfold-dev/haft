# RFC 2: Ring 0 `haft-kernel` (5 Pure Calculi) & Non-Overlapping Formal Verification Matrix

- **Status:** Accepted
- **Date:** 2026-12-31
- **Owner:** Tarek Nawara
- **Axioms:** `M3`, `H1–H6`
- **Basis Tasks:** `T01`, `T02`, `T06`, `T08`, `T10–T12`, `T21`

---

## 1. Purpose & Ring 0 Constraints

Every decision in `haft`—where a column gives way, whether a sticky prompt yields clearance, whether a buffered keystroke may answer an approval box, how parallel tool calls synthesize interruption tombstones, which ancestor nodes enter a provider prompt after a compaction cut, and where an SSE or JSON-delta frame splits—lives in **`crates/haft-kernel`** (Ring 0).

`crates/haft-kernel` obeys strict mechanical constraints enforced by `tauten.v2.toml` and `scripts/check_architecture.py`:
- `#![no_std]` (using `core` + `alloc` only where bounded arenas/vectors are needed; zero `std`), `#![forbid(unsafe_code)]`.
- `effects = []`, `allowed_deps = []`, `external_deps = []` (**zero Cargo dependencies**).
- Zero floats (`f32`/`f64`), zero `panic!` / `unwrap` / `expect`, zero slice indexing `s[i]`, zero unchecked arithmetic (`checked_*` / `saturating_*` only), zero `#[allow]` or `#[expect]`.
- Target production footprint: **`~3,400` prod Rust SLOC** across **five orthogonal modules**.

---

## 2. The Five Ring-0 Calculi (`crates/haft-kernel/src/`)

### 2.1 Calculus 1: `cell_layout` (`~1,100` SLOC) — Integer Geometry, Sticky Headers & Logical `Place`

Distills and unifies `writfold-cells` (`row`, `cut`, `sticky`, `c4`) and the logical transcript coordinate calculus (`place`):

1. **`row::place(items: &[Spec], width: u16) -> LaidRowCols` (`R1–R6`):**
   - Rank-ordered horizontal column solver over `(want, min, reserve, rank, align)`.
   - **Proved laws:**
     - `R1 (place_total)`: Total function for all `width: u16` and slice lengths.
     - `R2 (place_within)`: $\sum_i \text{width}_i + \text{gutters} \le \text{width}$ whenever feasible; deterministic rank-order dropping otherwise.
     - `R3 (place_apart)`: Adjacent visible columns maintain $\ge \text{gutter}$ blank separation.
     - `R4 (place_order)`: Left-to-right column order is preserved strictly.
     - `R5 (place_stays)` & `R6 (place_still)`: Fluctuations of a column's `want` within its allocated `reserve` move **zero** neighbor column coordinates (`Axiom H1`).
2. **`cut::keep(widths: &[u8], limit: u16, ellipsis_cells: u8) -> CutSpan` (`C1–C3`):**
   - Exact glyph-boundary clipping: `C1 (keep_whole)` (never splits a multi-cell glyph), `C2 (keep_fits)` (clipped width + ellipsis $\le \text{limit}$), `C3 (keep_most)` (maximal prefix fitting `limit`).
3. **`sticky::resolve(prompts: &[PromptSpan], top: u32, viewport_h: u16) -> StickyPlan` (`S1–S11`):**
   - 2-row pinned prompt header solver (`sticky_rows in {0, 2}` for `viewport_h >= 8`, `0` for `viewport_h < 8`).
   - **Proved laws (`S1–S11`):** `height_conserved` (`sticky_rows + body_rows == viewport_h`), `never_occludes_any_prompt` (2-row arrival clearance yields `sticky_rows = 0` whenever the next prompt begins in `[top, top + 2)`), `zero_jitter_stability` (every visible body row $r$ stays at screen row $r - \text{top}$), `jump_lands_unpinned`, and `pre_cut_iff` / `rewound_iff`.
4. **`c4::{track_fill, stop_at, window_follow}` (`C4.1–C4.3`):**
   - Integer meter fill (`0` lit cells iff `share == 0`; `n` lit cells iff `share == 100%`; monotone non-decreasing), `/effort` slider stop coordinates, and scroll-window follow clamping.
5. **`place::{locate, clip, copy_range, cut_joins}`:**
   - Maps `(BlockId, Part, ByteOffset)` $\leftrightarrow$ laid visual `(row, col)` across `Join::{Cut, Space, Added}` without floats.
   - **Proved laws:** `place_survives_the_width` (re-wrapping at $W_1 \to W_2$ maps `Place` to the exact same logical byte), `copy_survives_growth` (appending closed/open rows below a selection leaves extracted bytes invariant), and `cut_joins` (`Join::Cut` soft wraps fuse without inserting `\n`, gutters/fold rows carry `Part::Chrome` and contribute zero bytes to `copy_range`).

### 2.2 Calculus 2: `turn_machine` (`~750` SLOC) — Pure Mealy Turn, Batch & Fuel Reducer

Models one agent's turn and parallel tool batch as a total pure Mealy machine extracted to Lean 4 via Charon/Aeneas:

```rust
pub enum TurnPhase {
    Idle,
    OpeningStream { req_id: u64 },
    Streaming { req_id: u64, calls_seen: u16 },
    Consulting { batch_id: u64 },
    ExecutingBatch { batch_id: u64 },
    Cancelling { batch_id: Option<u64>, reason: AbortReason },
}

pub enum SlotState {
    AwaitingConsult { token_id: u64 },
    Approved { token_id: u64 },
    Dispatched { intent_seq: u64 },
    Completed(ResultKind),
    SynthesizedTombstone(TombstoneKind), // Interrupted | Uncertain | Refused
}
```

- **Proved laws (Charon/Aeneas + `Tauten.Calibrate`):**
  1. `dispatch_needs_pass`: No batch slot enters `Dispatched` unless its policy posture is `AutoAllow` or a matching `ConsultVerdict::Allow(token_id)` with `verdict_needs_token` was applied.
  2. `intent_precedes_spawn`: ` TurnCmd::SpawnTool(call_id)` is emitted only upon `JournalAck(intent_seq)` for `call_id`.
  3. `batch_well_bracketed`: From any reachable `TurnState` containing `calls = [c_1, .., c_m]`, no transition can emit `TurnCmd::OpenProviderStream` or return to `Idle` unless **every** $c_i$ holds `Completed(_)` or `SynthesizedTombstone(_)` (`Axiom H5` — orphaned-`tool_use` HTTP `400` is unreachable!).
  4. `steer_park_and_takeback_lossless`: Queuing a mid-turn `SteerDraft(d)` followed by `TakeBack` before consumption restores `d` byte-for-byte.
  5. `fuel_monotone`: Delegating a child agent with `child_budget` requires `child_budget.max_reqs <= parent_budget.rem_reqs` and deducts monotonically on settlement.

### 2.3 Calculus 3: `transcript` (`~600` SLOC) — Append-Only DAG, `Cut(κ)` Projector & `ProviderSig` Filter

Extracted to Lean 4 via Charon/Aeneas:

- **Operations:** `append_node(dag, parent, payload) -> (TranscriptDag, NodeId)`, `rewind(dag, target) -> TranscriptDag`, `fork(dag, target) -> TranscriptDag`, `append_cut(dag, head, summary_id, packet_id) -> (TranscriptDag, NodeId)`, `project_ctx(dag, head, target_wire) -> ProjectedWindow`, and `fold_usage(dag, branch) -> UsageTotals`.
- **Proved laws (Charon/Aeneas + `Tauten.Calibrate`):**
  1. `append_only_nodes`: For every transition `dag -> dag'` and every `v` present in `dag`, `lookup(dag', v) == lookup(dag, v)` (`Axiom H3`).
  2. `rewind_preserves_ancestors`: `ancestors(rewind(dag, v), v) == ancestors(dag, v)` and the prior head $h_{\text{old}}$ remains reachable in `dag.heads`.
  3. `cut_preserves_dag_and_shrinks_ctx`: Appending `Cut(κ)` preserves 100% of pre-cut nodes in `dag` while `project_ctx(dag', h', wire)` includes zero raw tool payloads strictly older than `κ.cut_ancestor`.
  4. `foreign_sig_stripped` & `same_wire_sig_preserved`: Every `Thought` item in `project_ctx(dag, h, target_wire)` satisfies `sig == None` whenever `orig_sig.wire_kind != target_wire`, and `sig == orig_sig` whenever `orig_sig.wire_kind == target_wire` (`Axiom H4`).
  5. `unknown_never_zero`: `fold_usage` combines `Reported(a) + Reported(b) = Reported(a + b)` and preserves `Unknown` separately from `Reported(0)`.

### 2.4 Calculus 4: `surface` (`~550` SLOC) — Frame-Stamped `Owner` Consent, `KeyCanon` & Sanitizer

Extracted to Lean 4 via Charon/Aeneas:

1. **`surface::owner` (`OwnerState`, `step_owner`, `due_owner`):**
   - Tracks `(prompt_empty_since: Option<MonoMs>, active_box: Option<BoxStamp>, post_box_guard_until: Option<MonoMs>, pending_frames: BoundedQueue<(FrameId, BoxFocus, MonoMs)>)` where `BoxStamp = { id, drew_frame, shown_at: Option<MonoMs>, gave_at: Option<MonoMs> }`.
   - **Proved laws (`Owner` in Lean 4 + `Tauten.Calibrate`):**
     - `box_seen_first`: No keystroke produces `OwnerAction::AnswerBox(id, _)` while `shown_at == None` or `gave_at == None`.
     - `older_never_answers`: If keystroke $k$ carries unread-poll lower-bound `came < box.gave_at`, $k$ **never** produces `AnswerBox(id, _)` (`Axiom H2`).
     - `only_a_word_gives`: While `prompt_draft_non_empty == true`, `gave_at` remains `None` until explicit `Ctrl+G` focus handoff (`waits` rule).
     - `enter_after_a_box_is_dropped`: Within `post_box_guard_until` after a box closes or returns via `Event::Back` (`LendTty`), `Key::Enter` is dropped while printable character keys route immediately to `PromptComposer`.
     - `idle_due_is_none`: When no turn timer runs and `shown_at` / `post_box_guard_until` have settled, `due_owner(s) == None` (`0` wakeups/sec).
2. **`surface::key_canon` (`check_keymap`):**
   - Generic prefix-free key-table checker across postures (`Composer | OverlayList | Pager | Fleet | ConsentBox`).
   - **Proved laws:** `keycanon_prefix_free` (`check_keymap(table) == Ok(())` implies no binding is a prefix of another binding in the same posture, every chord length is $\le 2$, and `Key::Esc` always maps to a non-quitting unwind/interrupt transition).
3. **`surface::sanitize` (`sanitize_display`):**
   - Total slice scanner escaping C0 (`0x00..=0x1F` except `\n`, with `\t` expanded to 4 spaces and trailing `\r` before `\n` stripped), `DEL` (`0x7F`), C1 (`U+0080..=U+009F`), and Unicode bidi overrides/isolates (`U+202A..=U+202E`, `U+2066..=U+2069`) into literal `\xHH` / `\u{HHHH}` ASCII spans.

### 2.5 Calculus 5: `stream_acc` (`~400` SLOC) — Chunk-Split-Homomorphic SSE & JSON-Delta Framers

- **`sse::SseAccumulator`:** Bounded state machine consuming arbitrary `&[u8]` TCP slices across `\n` / `\r\n` / `\r` line endings and `event:` / `data:` / `id:` / `retry:` fields, emitting complete `SseEvent` frames or `FrameOverflow` if a single event exceeds configured byte cap.
- **`json_delta::ArgFrameTracker`:** String/escape-aware balanced brace/UTF-8 depth counter tracking streamed tool-call JSON fragments so incremental display and early syntax refusal remain invariant to packet splits.

---

## 3. Complete Non-Overlapping Formal Verification Matrix

Every verification tool owns **one exact failure boundary**. Zero properties are proved twice in competing tools, and zero hand-mirrored unverified shadow models exist:

| # | Failure Class / Boundary | Sole Authoritative Verifier | Exact Artifacts & Theorems / Invariants | Calibration / Non-Vacuity Gate |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Effect purity, inward ring DAG, linear handles, non-suspendable hot path, persisted schemas & ADT ceilings** | **Tauten v2.11 (`cargo tauten check`)** | `tauten.v2.toml`: `TAU-E001` (`effects = []` on Rings 0, 1, 2, 4, `host_pure`, `haft-basis-tests`), `TAU-M002..M005` (`deny = ["openssl", ...]`), `TAU-S050..S051` (`#[tauten::startup]`), `TAU-P001..P002` (`tauten-persisted.lock`), `TAU-R006` (`#[tauten::must_finish]`), `TAU-A008` (`#[tauten::non_suspendable]`), `TAU-A020`, `TAU-C001..C004` (`16/20/24`), `TAU-U003..U004` | Zero ratchet/baseline files + standalone `tests/tauten-planted/` must trigger every planted rule ID |
| **2** | **Ring-0 State Machines (`turn_machine`, `transcript`, `surface::owner`, `KeyCanon`)** | **Lean 4 via Charon/Aeneas (`proofs/Extracted/`) + `Tauten.Calibrate`** | `proofs/Kernel/{TurnMachine,Transcript,Owner,KeyCanon}.lean` proving all 15 state-machine theorems directly over Aeneas-extracted Rust | Zero `sorry`/`native_decide`/`bv_decide`; axioms $\subseteq \{\text{propext}, \text{Classical.choice}, \text{Quot.sound}\}$; `Audit.lean` `CALIBRATE_SUMMARY ... failures=0` |
| **3** | **Ring-0 Integer Geometry & Slice Calculi (`cell_layout`: `Row`, `Cut`, `Sticky`, `C4`, `Place`)** | **Compiled Lean 4 Native Oracle (`layout-calc`) + 50k `proptest` Lock** | `proofs/Layout/{Row,Cut,Sticky,C4,Place}.lean` proving `R1–R6`, `C1–C3`, `S1–S11`, `C4.1–C4.3`, `place_survives_the_width`, `copy_survives_growth`, `cut_joins`, compiled to `layout-calc` | 50,000 `proptest` vectors + committed `differential_vectors.in` assert 1:1 Rust $\equiv$ `layout-calc` output + `Audit.lean` mutant calibration |
| **4** | **Multi-Task / OS / TTY Concurrency Interleavings** | **TLA+ / TLC (`models/*.tla`)** | 1. `TurnCancel.tla` (`NoOrphanToolCall`, `NoDoubleDispatch`, `EveryTurnTerminates`)<br>2. `SubagentTree.tla` (`MailDeliveredAtTurnBoundary`, `KillReapsSubtree`, `FuelConserved`)<br>3. `ScreenStamp.tla` (`WakeLossFree`, `StaleKeyNeverApproves` across async writer & `LendTty`) | Passing `.cfg` reaches 0 errors **and** every `models/mutants/*.cfg` fails on its `\* expect:` invariant |
| **5** | **Bit-Precise Byte/Chunk Parsers & Sanitizers (`stream_acc`, `sanitize_display`, journal framing)** | **Surgical `#[cfg(kani)]` + `libFuzzer`** | Kani bounded proofs for 2- and 3-way chunk-split homomorphism `feed(a++b) == feed(b) ∘ feed(a)`, zero arithmetic overflow, and UTF-8/bidi-free output of `sanitize_display`; `fuzz/{sse,json_delta,markdown,journal}` | All `#[cfg(kani)]` harnesses verify cleanly; fuzzers run cleanly on seeded corpus |
| **6** | **Crash Consistency, Visual Craft & $k \le 3$ Workflow Basis** | **`MemJournal::explore_cuts` + `FrameAuditor` / `VtLineSim` + `tests/basis.rs`** | Exhaustive power-loss cut injection across `Intent -> Spawn -> Outcome`; `.plate` goldens swept across 4 palettes × 6 widths + `VtLineSim` ANSI scroll parity; `24/24` `T01–T24` BFS | Zero crash double-execution; 0 `FrameAuditor` violations; `24/24` PASS + 100% Tier-1 deletion irredundancy |

*(Why no Loom or Alloy? `haft` uses message-passing channels and a single synchronous screen-owner thread—zero custom lock-free `unsafe` atomic CAS structures—so Loom is unused by rule. Relational open-schema citation graphs belong to `tally`, whereas `haft`'s Transcript DAG is a single-parent rooted tree proved unboundedly in Lean 4!)*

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
match = ["haft_host::wire_parse::**", "haft_host::ansi_diff::**", "haft_host::pkce::**"]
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

*(Note: `[package.metadata.charon]` in `crates/haft-kernel/Cargo.toml` excludes `cell_layout` and `stream_acc` slice loops from Aeneas extraction because `cell_layout` is verified by the compiled Lean 4 `layout-calc` native oracle + 50k `proptest` lock and `stream_acc` is verified by `#[cfg(kani)]` chunk-split homomorphism proofs + `libFuzzer`—keeping `cargo tauten proofs` fast `< 90s` with zero monadic slice-WP boilerplate!)*
