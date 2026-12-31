# Non-Overlapping Formal Verification Boundaries

`haft` assigns **every failure class to exactly one authoritative formal verifier** ([RFC 2](../rfcs/2026-12-31-kernel-and-verification-boundaries.md)). No property is proved twice across competing tools, and zero hand-mirrored unverified shadow models exist.

---

## 1. The Six Verification Boundaries

| # | Verifier | Exact Failure Class Owned | Concrete Artifacts & Theorems | Calibration / Non-Vacuity Gate |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Tauten v2.11 (`cargo tauten check`)** | MIR/HIR effect isolation (`effects = []`), inward ring DAG, `rustls`-only (`deny = ["openssl", "rusqlite", ...]`), `#[tauten::startup]`, `tauten-persisted.lock`, linear handles (`#[tauten::must_finish]`), non-suspendable hot path (`#[tauten::non_suspendable]`), and ADT ceilings (`16` fields / `20` variants / `24` methods / `20` complexity) | `tauten.v2.toml` across all 6 crates + `haft-basis-tests` | Zero ratchets/baselines + standalone `tests/tauten-planted/` must trigger `TAU-E001`, `TAU-M002`, `TAU-M004`, `TAU-M005`, `TAU-P002`, `TAU-R006`, `TAU-A008`, `TAU-A020`, `TAU-U003` |
| **2** | **Lean 4 Charon/Aeneas + `Tauten.Calibrate`** | Unbounded deductive functional correctness of Ring-0 state machines (`turn_machine`, `transcript`, `surface::owner`, `KeyCanon`) over shipped Rust (`proofs/Extracted/`) | `dispatch_needs_pass`, `verdict_needs_token`, `intent_precedes_spawn`, `batch_well_bracketed`, `steer_park_and_takeback_lossless`, `fuel_monotone`, `append_only_nodes`, `rewind_preserves_ancestors`, `cut_preserves_dag_and_shrinks_ctx`, `foreign_sig_stripped`, `same_wire_sig_preserved`, `unknown_never_zero`, `box_seen_first`, `older_never_answers`, `only_a_word_gives`, `enter_after_a_box_is_dropped`, `idle_due_is_none`, `keycanon_prefix_free` | Zero `sorry`/`native_decide`/`bv_decide`; axioms $\subseteq \{\text{propext}, \text{Classical.choice}, \text{Quot.sound}\}$; single-session `Audit.lean` `CALIBRATE_SUMMARY ... failures=0` |
| **3** | **Compiled Lean 4 Oracle (`layout-calc`) + `proptest`** | Unbounded deductive integer layout & slice geometry laws (`cell_layout`: `Row`, `Cut`, `Sticky`, `C4`, `Place`) without Aeneas monadic slice-loop WP boilerplate | `proofs/Layout/{Row,Cut,Sticky,C4,Place}.lean` (`R1–R6`, `C1–C3`, `S1–S11`, `C4.1–C4.3`, `place_survives_the_width`, `copy_survives_growth`, `cut_joins`) compiled to `layout-calc` | 50,000 `proptest` vectors + committed `differential_vectors.in` lock Rust 1:1 to `layout-calc` + `Audit.lean` mutant calibration |
| **4** | **TLA+ / TLC (`models/*.tla`)** | Multi-task, subprocess, and `/dev/tty` reader/writer concurrency interleavings | `TurnCancel.tla` (`NoOrphanToolCall`, `NoDoubleDispatch`, `EveryTurnTerminates`), `SubagentTree.tla` (`MailDeliveredAtTurnBoundary`, `KillReapsSubtree`, `FuelConserved`), `ScreenStamp.tla` (`WakeLossFree`, `StaleKeyNeverApproves` across `LendTty`) | Passing `.cfg` reaches 0 errors **and** every `models/mutants/*.cfg` fails on its declared `\* expect:` property |
| **5** | **Surgical `#[cfg(kani)]` + `libFuzzer`** | Bit-precise chunk-split homomorphism & UTF-8/bidi safety on byte parsers (`stream_acc` SSE & JSON-delta framers, `sanitize_display`, journal v1 framing) | Bounded Kani proofs for `feed(a++b, s) == feed(b, feed(a, s))` across 2/3-way arbitrary splits and zero overflow/OOB; `fuzz/{sse,json_delta,markdown,journal}` | All Kani harnesses pass; fuzz targets execute cleanly over corpus |
| **6** | **Crash Fakes, Look-Plates (`FrameAuditor` + `VtLineSim`) & `tests/basis.rs`** | Power-loss crash recovery (`Intent -> Uncertain`), visual & WCAG accessibility invariants across themes/widths, incremental VT diff equivalence, and `T01–T24` $k \le 3$ workflow completeness | `MemJournal::explore_cuts`, semantic `.plate` goldens, `FrameAuditor` (4 palettes × 6 widths), `VtLineSim` proptest, `tests/basis.rs` | Zero crash double-execution; 0 `FrameAuditor` errors; `render.py --check` clean; `24/24` PASS + 100% Tier-1 irredundancy |

---

## 2. Explicit Scope Exclusions in Verification

- **No Loom:** Production code uses structured message channels and a single synchronous screen-owner thread—zero custom lock-free `unsafe` atomic CAS loops.
- **No Alloy:** Open-schema relational citation graphs belong to `tally`; `haft`'s Transcript DAG is a single-parent rooted tree proved unboundedly in Lean 4.
- **No Per-Theme Duplicate Golden Snapshots:** One semantic-token `.plate` golden per screen is swept across all 4 palettes and 6 widths by `FrameAuditor`.
