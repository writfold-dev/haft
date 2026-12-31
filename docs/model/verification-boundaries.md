# Complementary 7-Layer Verification Boundaries

`haft` assigns **every subsystem and failure class to an explicit verification layer with a documented bridge to shipped Rust** ([RFC 2](../rfcs/2026-12-31-kernel-and-verification-boundaries.md))—stating honestly where theorems run over Charon/Aeneas-extracted Rust, where pure Lean geometry compiles to a 1:1 differential oracle (`layout-calc`), and where TLA+/TLC models concurrent multi-actor interleavings complementary to sequential Ring-0 proofs.

---

## 1. The Seven Complementary Verification Layers

| Layer | Verifier & Bridge to Shipped Rust | Exact Failure Class & Subsystems Owned | Concrete Artifacts, Theorems & Invariants | Non-Vacuity / Calibration Gate |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Tauten v2.11 (`cargo tauten check`)** directly over Rust MIR/HIR | Effect isolation (`effects = []`), inward ring DAG, `rustls`-only (`deny = ["openssl", "rusqlite", ...]`), `#[tauten::startup]`, `tauten-persisted.lock`, linear handles (`#[tauten::must_finish]`), non-suspendable hot path (`#[tauten::non_suspendable]`), and per-function/ADT bounds (`16` fields / `20` variants / `24` methods / `20` complexity) | `tauten.v2.toml` across all 6 crates + `haft-basis-tests` | Zero ratchets/baselines + standalone `tests/tauten-planted/` must trigger `TAU-E001`, `TAU-M002`, `TAU-M004`, `TAU-M005`, `TAU-P002`, `TAU-R006`, `TAU-A008`, `TAU-A020`, `TAU-U003` |
| **2** | **Lean 4 Charon/Aeneas + `Tauten.Calibrate`** directly over shipped Rust (`proofs/Extracted/`) | Unbounded sequential safety, progress & `iff` correctness of Ring-0 state machines (`turn_machine`, `transcript`, `policy`, `surface::{owner, key_canon}`, `stream_acc` per-byte fold) | **24 numbered theorems (`T1–T24`)** across `proofs/Kernel/{TurnMachine,Transcript,Policy,Owner,KeyCanon,StreamAcc}.lean` (listed below) | Zero `sorry`/`native_decide`/`bv_decide`; axioms $\subseteq \{\text{propext}, \text{Classical.choice}, \text{Quot.sound}\}$; single-session `Audit.lean` `CALIBRATE_SUMMARY ... failures=0` |
| **3** | **Compiled Lean 4 Differential Oracle (`layout-calc`) + 50k `proptest`** locking `haft_kernel::cell_layout` | Unbounded integer layout & `Block.source` `Place` round-trip laws (`Row`, `Cut`, `Sticky`, `C4`, `Place`), avoiding monadic slice-loop WP boilerplate | `proofs/Layout/{Row,Cut,Sticky,C4,Place}.lean` (`R1–R6`, `C1–C3`, `S1–S11`, `C4.1–C4.3`, `place_roundtrip`, `copy_width_independent`, `copy_survives_growth`) compiled to `layout-calc` | 50,000 `proptest` vectors + committed `differential_vectors.in` lock Rust 1:1 to `layout-calc` + `Audit.lean` mutant calibration |
| **4** | **Alloy 6.2 (`models/relational/HaftSession.als` + `mutants/*.als`, `bounded-model`) & TLA+ / TLC (`models/*.tla`)** + Ring 2/3 interleaving conformance tests | Cross-cutting bounded relational DAG/cancel/projection/consent/fuel invariants + multi-task, child-PGID, and `/dev/tty` concurrency interleavings | **Alloy 6.2 (`HaftSession.als`):** `DagMonotoneAndReachable`, `ProjectCtxWellBracketedAndCutSound` (with mid-stream `ModelCancelled` & mid-batch tombstone `ToolBatch`), `ProviderSigTupleIsolated`, `FuelConserved`, `ConsentCausalSafetyAndProgress` + 3 `HappyPath*` runs (`0` inline `Mutant_*`) + `mutants/M01..M21_*.als`; **TLA+:** `TurnCancel.tla`, `SubagentTree.tla`, `ScreenStamp.tla` | `TAU-A105` Two-Law Calibration: 5 checks `UNSAT` + `5/5` `no_transitions` Non-Tautology Probes `SAT` + `21/21` byte-identical `assert` single-line perturbations `SAT`; TLC `.cfg` 0 errors + every `models/mutants/*.cfg` fails on `\* expect:` |
| **5** | **Surgical `#[cfg(kani)]` + `libFuzzer`** directly over Rust byte scanners | Bit-precise `\r\n`/UTF-8/JSON-escape `step_byte` framing, positive Unicode allowlist enforcement (`sanitize_display`), and CRC32C/length journal record framing | Bounded Kani proofs for zero overflow/OOB and zero forbidden C0/C1/bidi/Tag scalars; `fuzz/{sse,json_delta,markdown,journal}` | All Kani harnesses pass; fuzz targets execute cleanly over seeded corpora |
| **6** | **Stateful `step` `proptest`, 4-Wire Golden Replay & `MemJournal::explore_cuts`** | Ring 2 composed 4-stage `step` Lifting Contract (`session' == session` on C4 view events), all 4 streaming wire codecs + cross-provider `(provider_id, wire_kind)` switches, and power-loss crash recovery | Stateful `driver::step` property suite, loopback TLS wire replay matrix, and shared `MemJournal`/`FileJournal` cut-point conformance (`blob-before-ref`, `ToolIntent -> ToolUncertain`) | Zero lifting/frame leaks; zero wire `400`s across all `(target_a -> target_b)` pairs; zero crash double-execution |
| **7** | **`CC-MD` Suite, `FrameAuditor` (`40..=300`), `VtLineSim` & Basis Gate** | Ring 4 `CC-MD` streaming prefix-monotonicity & `stream_equals_batch_on_close`, Swiss Grid WCAG contrast/layout across **all 261 widths `40..=300`**, incremental VT scroll/diff equivalence, and `T01–T26` $k \le 3$ basis irredundancy | `cc_md_no_upward_mutation` & `stream_equals_batch_on_close` proptests, `.plate` goldens, `FrameAuditor` (`4 × 261 = 1,044` frames/screen), `VtLineSim` 10k proptest, [`scripts/check_basis.py`](../../scripts/check_basis.py) & `tests/basis.rs` | Zero `!#rrggbb` or contrast violations; 0 ghost glyphs; `render.py --check` clean; `26/26` PASS + `7/7` family & `27/27` operator irredundancy |

---

## 2. Canonical List of All 24 Charon/Aeneas Ring-0 Theorems (`T1–T24`)

Every safety theorem is paired with progress or `iff` non-vacuity so a do-nothing reducer cannot pass:

- **`TurnMachine.lean` (`T1–T7`):** `T1 admissible_prompt_starts_turn`, `T2 dispatch_needs_pass`, `T3 verdict_needs_token`, `T4 approved_slot_dispatches_on_ack`, `T5 batch_well_bracketed`, `T6 steer_park_and_takeback_lossless`, `T7 fuel_conserved` (reserve at spawn, refund at settle).
- **`Transcript.lean` (`T8–T15`):** `T8 admissible_append_extends_dag`, `T9 dag_node_monotonicity`, `T10 universal_head_reachability`, `T11 rewind_and_fork_turn_boundary_iff`, `T12 cut_preserves_dag_and_shrinks_ctx_iff`, `T13 project_ctx_well_bracketed`, `T14 provider_sig_isolated_iff`, `T15 unknown_never_zero`.
- **`Policy.lean` (`T16–T18`):** `T16 readonly_child_never_mutates`, `T17 danger_requires_ask_unless_open_iff`, `T18 mode_monotonicity`.
- **`Owner.lean` & `KeyCanon.lean` (`T19–T23`):** `T19 consent_accept_iff` (`t_last_empty >= t_gave + δ(b)`), `T20 only_a_word_gives`, `T21 post_box_enter_dropped_chars_pass`, `T22 idle_due_is_none`, `T23 keycanon_prefix_free` (1-key `Esc`, `Alt+T` `/tree`).
- **`StreamAcc.lean` (`T24`):** `T24 stream_feed_homomorphic` (unbounded unit & chunk-split homomorphism over per-byte `SseAccumulator` & `ArgFrameTracker`).

---

## 3. Explicit Scope Exclusions in Verification

- **No Loom:** Production code uses structured message channels and a single synchronous screen-owner thread—zero custom lock-free `unsafe` atomic CAS loops.
- **No Per-Theme Duplicate Golden Snapshots:** One semantic-token `.plate` golden per screen is swept across all 4 palettes and all 261 integer widths (`40..=300`) by `FrameAuditor`.
