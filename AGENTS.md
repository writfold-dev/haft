> **[!IMPORTANT] Project Status — Design & Specification Phase (Pre-M1 Bootstrap)**
> The four foundational Haft 1.0 RFCs ([`docs/rfcs/`](docs/rfcs/README.md)), `26/26` executable completeness basis ([`docs/basis/`](docs/basis/tasks.toml); an earlier claim under repair, not evidence: `python3 scripts/check_basis.py` checks the table only against itself), and Swiss Grid visual specifications ([`docs/design/`](docs/design/README.md), verified today via `python3 docs/design/render.py --check`) are accepted by the owner as the clean-slate 1.0 baseline. **No Rust crates (`crates/`), Lean 4 proofs (`proofs/`), or TLA+ models (`models/*.tla`) have shipped yet.**

> **`haft` is a formally verified, pure-Mealy interactive coding-agent harness — coupling a monotonic zero-reflow terminal surface ($\mathcal{H}_{\text{tty}}$) and frame-stamped operator consent to an append-only branchable transcript DAG ($\mathcal{S}_{\text{tx}}$), a provider-agnostic canonical turn IR across four frontier streaming dialects ($\mathcal{L}_{\text{LLM}}$), and a minimal 4-primitive execution runtime ($\mathcal{T}_{\text{exec}}$) that composes in $k \le 3$ typed stages with `tally`, `collet`, `strop`, `kerf`, and `gripsack`.**

# AGENTS.md — Working Agreements & Iron Laws for `haft`

Read this file, the [RFC Registry](docs/rfcs/README.md), and the [Visual Design Reference](docs/design/README.md) before modifying anything. `haft` was distilled cleanly from the `273,306`-LOC `writfold-agent` subsystem (`248,093` `src/` + `24,752` `tests/` + `461` `benches/` & `build.rs` LOC) to stay diamond-crisp (an advisory **`~20k–30k` prod Rust SLOC** scale band across 6 crates, keeping Ring 0 lean for `< 2 min` Lean 4 proofs), mathematically proved, visually uncompromising, and permanently free of god-objects and Tauten ratchets.

---

## 1. The Five Iron Laws (Non-Negotiable)

### Iron Law 1 — NO "Accept RFCs by Default" & Mandatory Basis Irredundancy
- **No agent may mark a new RFC or contract amendment `Accepted` unilaterally.** Beyond the owner-accepted 4-RFC clean-slate 1.0 baseline (`docs/rfcs/2026-12-31-*.md`), every new RFC, CLI subcommand, slash command, persisted journal/JSONL record shape, semantic palette tone, or Ring-0 kernel calculus change requires **explicit owner sign-off**.
- **Basis Admission Gate:** Any proposed command, tool primitive, overlay, or flag must name a concrete failing workflow in `docs/basis/tasks.toml` (`T01–T26`) that it moves from `FAIL` $\to$ `PASS` at $k \le 3$ (under closures **C1–C5**: `!scrapes_structured_prose && !requires_retype && !violates_c4`, calibrated against planted `negative_control` bad tools) **and** pass both **Tier-1 family irredundancy (`7/7`)** and **individual owned-operator irredundancy (`27/27`)** in `scripts/check_basis.py` / `tests/basis.rs`.
- **What the task table shows today:** it is an earlier claim under repair, not evidence, and a pass in it does not show that a command is needed. A proposal also names the task of the decision brief that it serves; the flow's objective checks will replace the table.
- If `tally`, `collet` (`seam`, `stride`, `reel`, `gauge`), `strop`, `kerf`, `gripsack`, `duckdb`, or `rg`/`fd`/`sd` already composes to solve the workflow in $k \le 3$ stages, **refuse the feature**.

### Iron Law 2 — Permanent Physical Scope (Zero KB, Zero Guest VM, Zero God-Objects)
- **Zero in-process KB, run-plan, goal, or policy database:** `haft` never links `tally` crates or opens `.tally/` SQLite files (`rusqlite` is banned). Epistemic context and guardrails cross strictly via optional external CLI/JSONL seams (`tally packet --jsonl`, `< 15 ms` `tally hook`, `tally box`, `tally seal`), while standalone compaction (`T10`) and local permission modes (`haft_kernel::policy::evaluate`) work with zero external dependencies.
- **Zero embedded scripting or plugin VM:** **NO** Starlark, **NO** Monty Python-subset guest, **NO** Lua/QuickJS/Wasm extension host. Multi-file concrete-syntax edits run via **`kerf`** or `exec` inside `tally box`.
- **Minimal 4-primitive model toolset:** `read`, `patch`, `exec`, `agent`. Do not rebuild custom search walkers, worktree managers, commit tools, or bug-report trackers in Rust.
- **Factored orthogonal state — zero god-objects:** Never recreate `Engine` (48 fields), `Scene` (38 duplicated fields), or `Present` (70 fields / 11 `Option` modals). State factors cleanly into `SessionState = { config: SessionConfig, dag: TranscriptDag, fleet: FleetTurnMachine, consent: ConsentQueue }` (`OwnerState` folded inside `ConsentQueue`; `SteerQueue`, `CooldownState`, and `BgTaskState` inside `FleetTurnMachine`) and `UiState = { composer: PromptComposer, viewport: ViewportState }`. Overlays are **one** closed `Overlay` sum type, `/tree` binds to **`Alt+T`** (keeping `Key::Esc` strictly 1-key prefix-free everywhere), and `haft_view::render(&SessionState, &UiState, ThemeSpec, TermSize, MonoMs) -> LaidFrame` is a pure total function with zero duplicated `Scene` cache.

### Iron Law 3 — Zero-Ratchet Tauten v2.11 Discipline
- **Zero debt, zero ratchets, zero baselines — from commit 1 forever.** Never create `tauten-structure-ratchet.toml`, `tauten-modules-ratchet.toml`, or `tauten-baseline.json`. Never widen an effect budget or `external_deps` allowlist to silence a check; split over-budget types or functions in the same change.
- Pin `ghcr.io/tauten-dev/tauten-cli:v2.11.1` and `ghcr.io/tauten-dev/tauten-lean:v2.11.1` by immutable digest in `Dockerfile` and `proofs/Dockerfile`.
- `[dependencies_policy] deny = ["openssl", "openssl-sys", "native-tls", "rusqlite"]` — static Linux x86_64 `musl` binary only (`PLATFORM-LINUX-X64`).
- **Hard-gated `[structure]` ceilings (`tauten.v2.toml`):**
  - `max_struct_fields = 16`
  - `max_enum_variants = 20`
  - `max_inherent_methods = 24`
  - `max_cognitive_complexity = 20`
  - `max_nesting_depth = 4`
  - `max_file_prod_sloc = 400`
  - `deny_panics = true`, `deny_indexing = true`, `allow_expect = false` (`overflow-checks = true` in release; `#![forbid(unsafe_code)]` across Rings 0, 1, 2, 4; zero `#[allow]`, zero `#[expect]` in Ring 0).
- **Enforced `[protocol]` & `[persisted]` contracts:**
  - `#[tauten::non_suspendable]` on `OwnerFrameGuard` across the synchronous screen-owner hot path (`TAU-A008`).
  - `#[tauten::must_finish]` on `JournalIntent`, `SessionFlock`, `SseStreamHandle`, `ChildGroupHandle`, and `TtyLease` (`TAU-R006`).
  - `deny_join_handle_drop = true` (`TAU-A020`), `deny_extern_c_unwind = true` (`TAU-U003`).
  - `#[tauten::persisted]` locked in `tauten-persisted.lock` (`TAU-P001`, `TAU-P002`) on all journal v1 entries, `--jsonl`/`collet.loc.v1` machine records, and `tally` hook DTOs (read-only upstream OpenAI/Anthropic/Gemini SSE wire structs explicitly documented in `exempt_types`).
- Prove the gate is live via standalone non-workspace `tests/tauten-planted/` asserting exact detections of `TAU-E001` (direct & transitive), `TAU-M002`, `TAU-M004`, `TAU-M005`, `TAU-P002`, `TAU-R006`, `TAU-A008`, `TAU-A020`, and `TAU-U003`.

### Iron Law 4 — Screen-Owner Latency, Monotonic `CC-MD` Streaming & Visual Craft
- **Synchronous hot path:** Keystroke $\to$ `step` $\to$ `render` never awaits I/O or blocks on child processes (`p50 < 1 ms`, `p99 < 2 ms`). Idle sessions return `due(state) == None` (`0` wakeups/sec).
- **Causal consent lower bound:** Keystrokes carry `t_last_empty` sampled *before* the last empty `poll(tty_fd, 0) == 0` check, answering `OperatorBox(b)` **iff** `t_last_empty >= t_gave + δ(b)` where `δ(b) = δ_disp + δ_settle(b)` (`AH6`).
- **Closed blocks never change; `CC-MD` forbids retroactive reflow.** Construct-Close Markdown (`CC-MD`) explicitly excludes setext `===`/`---` underlines and reference-style `[foo][bar]` link definitions, rendering unclosed inline spans and pipe tables literally until closed and obeying `stream_equals_batch_on_close`; fleet column widths only grow during an active turn; unknown telemetry is omitted (never `0` or `n/a`).
- **Closed Swiss Grid semantic palette & exhaustive `40..=300` `FrameAuditor`:** Every painted cell resolves through `SemanticTokens` ([`docs/design/palette.md`](docs/design/palette.md)) — zero raw `#rrggbb` literals outside `palette.rs`. Every screen passes `FrameAuditor` (`INV-GRID`, `INV-KEYCAP`, `INV-ALIGN`, `INV-CONTRAST >= 4.5:1`, `INV-ACCENT`, `INV-NO-COLOR`) across **4 palettes** (`Obsidian Graphite`, `Cotton Paper`, `Ansi16`, `NoColor`/ASCII) × **every integer width `40..=300`** (`1,044` audited configurations per screen).
- If a visual change alters a documented screen, update `docs/design/src/*.txt` and run `python3 docs/design/render.py` (`render.py --check` is gated in CI).

### Iron Law 5 — Advisory Scale Bands (Never Rigid SLOC CI Failure Walls)
- **Zero repo-wide or crate-wide SLOC CI failure gates:** Total and per-crate line counts are **flexible advisory architectural scale bands** (`~20k–30k` prod Rust SLOC across the 6-crate workspace), **never** rigid CI caps or line-golfing walls that trip implementers. Real modularity is enforced locally by Tauten v2.11's per-function cognitive complexity (`max_cognitive_complexity = 20`), nesting (`max_nesting_depth = 4`), file cohesion, and bounded struct/enum rules—not arbitrary repository line totals:
  - Ring 0 `crates/haft-kernel`: **`~3k–4k` prod SLOC advisory band** (`#![no_std]`, `0` deps, kept lean so Charon/Aeneas extraction + Lean 4 + `Tauten.Calibrate` finishes in **`< 2 min`**) across **6 pure calculi**:
    1. `cell_layout` (`~1.0k–1.2k` SLOC): `row::place`, `cut::keep`, `sticky::resolve`, `c4::{track_fill, stop_at, window_follow}`, `place::{locate, resolve, copy_source}`
    2. `turn_machine` (`~650–850` SLOC): pure Mealy turn & parallel batch reducer, `StopReason::Cancelled`, `Call -> Result` tombstone synthesis, reserve-at-spawn / refund-at-settle `FuelBudget`, mid-turn `SteerQueue`
    3. `transcript` (`~550–750` SLOC): append-only DAG (`rewind` vs `fork`, turn-boundary check, universal head reachability), monotone one-way `Cut(κ)` projector `project_ctx`, `(provider_id, wire_kind)` `ProviderSig` filter, `Reported | Unknown` usage fold
    4. `policy` (`~150–250` SLOC): `policy::evaluate` across `Confirm | Auto | Flow | Open` modes + `AgentCap::ReadOnly` subagent attenuation + pure retry/cooldown backoff math
    5. `surface` (`~500–650` SLOC): frame-stamped `Owner` consent reducer (`t_last_empty >= t_gave + δ`), prefix-free `KeyCanon` checker (1-key `Esc`), positive Unicode allowlist `sanitize_display`
    6. `stream_acc` (`~350–450` SLOC): per-byte chunk-split-homomorphic `SseAccumulator` & `ArgFrameTracker`
  - Ring 1 `crates/haft-proto`: **`~2.5k–3.5k` prod SLOC advisory band**
  - Ring 2 `crates/haft-engine`: **`~4.5k–6.5k` prod SLOC advisory band**
  - Ring 3 `crates/haft-host`: **`~5.0k–6.5k` prod SLOC advisory band**
  - Ring 4 `crates/haft-view`: **`~6.0k–8.5k` prod SLOC advisory band** (16-language lexical `syntax` + `CC-MD` Construct-Close Markdown + 8 `Overlay` views & `OperatorBox` + Swiss Grid chrome/composer + 10 CLI subcommands & diagnostics)
  - Edge `crates/haft`: **`~600–1,000` prod SLOC advisory band**

---

## 2. Strict 6-Crate Ring DAG

Dependencies point strictly **inward** (`require_component_coverage = true`, closed `allowed_deps` and `external_deps`):

| Ring | Crate | Effects (`tauten.v2.toml`) | Allowed Deps | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| **Ring 0** | `crates/haft-kernel` | `[]` (`external_deps = []`) | `[]` | `#![no_std]`, `#![forbid(unsafe_code)]`, 0 deps, 0 floats/panics/indexing; 6 pure calculi (`cell_layout`, `turn_machine`, `transcript`, `policy`, `surface`, `stream_acc`). |
| **Ring 1** | `crates/haft-proto` | `[]` | `["haft_kernel"]` | Closed newtypes (`SessionId`, `NodeId`, `AgentId`, `CallId`, `ConsultToken`, `ProviderId`, `Loc`), `#[tauten::persisted]` CRC32C/length-framed journal contract v1, `--jsonl` records (`Rec<SessionMeta>`, `Rec<TurnEvent>`, `Rec<TranscriptBlock>`, `Rec<UsageLedger>`, `Rec<DoctorCheck>`, `Rec<GcReceipt>`, `ColletLoc`), external `tally` hook/packet DTOs, closed `Event`/`Effect` sums, and 4-primitive tool schemas (`read`, `patch`, `exec`, `agent`). |
| **Ring 2** | `crates/haft-engine` | `[]` | `["haft_kernel", "haft_proto"]` | Narrow port traits (`ProviderPort`, `ExecPort`, `HookPort`, `JournalPort`, `TtyPort`, `ClockPort`, `ClipboardPort`), deterministic & crash-exploring fakes, 4 canonical provider wire codecs (`openai_responses`, `anthropic_messages`, `gemini_stream`, `openai_chat`), standalone `/compact` summary driver, subagent tree & FIFO mailbox coordinator, 4-stage `step` + `due` driver obeying the Lifting Contract. Never names `haft-host`. |
| **Ring 3** | `crates/haft-host` | `["net", "fs.read", "fs.write", "process", "clock", "env"]`; `host_pure` = `[]` | `["haft_kernel", "haft_proto", "haft_engine", "host_pure"]` | `Authority` slices minted once in `#[tauten::startup]`; `tokio` + `tokio-rustls` HTTPS/SSE client (`macros` disabled, zero `tokio::select!`), `0600` OAuth PKCE / API-key store, `setpgid` + `PR_SET_PDEATHSIG(SIGKILL)` child runner, `< 15 ms` external `tally` CLI/hook invoker, `flock` single-writer + CRC32C + blob-before-ref `fsync` `FileJournal` + lock-free `StreamReader`, `/dev/tty` `t_last_empty` `poll(0)` reader, synchronized `DECSTBM`/`DECSET 2026` ANSI writer, and `LendTty` (`strop`/`seam` handoff). |
| **Ring 4** | `crates/haft-view` | `[]` | `["haft_kernel", "haft_proto", "haft_engine"]` | Pure projection `render(&SessionState, &UiState, ThemeSpec, TermSize, MonoMs) -> LaidFrame`, immutable `Block.source` slice copy, `CC-MD` Construct-Close Markdown, pure lexical 8-class `syntax` highlighter, closed Swiss Grid `SemanticTokens`, statusline + monotonic fleet table + `PasteChip` composer + closed `Overlay` sum views, CLI verbs (`run`, `resume`, `sessions`, `show`, `usage`, `locs`, `login`, `logout`, `gc`, `doctor`) writing only to injected `Output`. Never names `haft-host`. |
| **Edge** | `crates/haft` | Startup cap minting only | All internal crates | Thin `#[tauten::startup] fn main()`, terminal restoration signal hook, `JoinSet`-supervised Tokio edge runtime wiring Ring 3 adapters into Ring 2 & Ring 4. |

### Tauten v2.11 Trigger Table

| When you write… | Use | Enforced by |
| :--- | :--- | :--- |
| Network, filesystem, process, TTY, clipboard, or clock I/O in Rings 0–2 & 4 | Narrow port trait from `haft_engine::port` | `TAU-E001` |
| System I/O in `haft-host` | Narrow `tauten::cap::*` slice minted once in `#[tauten::startup]` in `crates/haft/src/main.rs` | `TAU-S050`, `TAU-S051`, `TAU-E001` |
| In-flight journal intent, session lock, SSE stream, child PGID, or `/dev/tty` handoff | `#[tauten::must_finish]` linear handle (`JournalIntent`, `SessionFlock`, `SseStreamHandle`, `ChildGroupHandle`, `TtyLease`) | `TAU-R006` |
| Synchronous screen-owner `step` / `render` guard | `#[tauten::non_suspendable]` `OwnerFrameGuard` | `TAU-A008` |
| Journal v1 entry, `--jsonl` record, `collet.loc.v1`, or `tally` hook DTO | `#[tauten::persisted]` + `cargo tauten persisted --record` (`tauten-persisted.lock`) | `TAU-P001`, `TAU-P002` |
| Read-only third-party provider SSE wire payload | Entry in `[persisted].exempt_types` with one-line reason | `TAU-P002` |
| Pure decision or state-machine transition | Pure function in `crates/haft-kernel` proved in Lean 4; elsewhere `#[tauten::pure]` | `proofs` gate, `TAU-E001` |

---

## 3. Complementary 7-Layer Verification Matrix

Every subsystem and failure class has an explicit, honest verification owner and bridge to shipped Rust (full contract and all **24 numbered Charon/Aeneas theorems** in [RFC 2](docs/rfcs/2026-12-31-kernel-and-verification-boundaries.md)):

| # | Verifier | Exact Boundary Owned | Non-Vacuity / Calibration Rule |
| :--- | :--- | :--- | :--- |
| **1** | **Tauten v2.11 (`cargo tauten check`)** | Ring purity (`effects = []`), `rustls`-only (`deny = ["openssl", "rusqlite", ...]`), inward DAG, `#[tauten::startup]`, `tauten-persisted.lock`, `#[tauten::must_finish]`, `#[tauten::non_suspendable]`, `[structure]` ceilings (`16/20/24`) | Zero ratchets/baselines + `tests/tauten-planted/` must trigger every planted rule ID |
| **2** | **Lean 4 Charon/Aeneas (`proofs/Kernel/` + `Tauten.Calibrate`)** | **24 code-level safety, progress & `iff` theorems** over Aeneas-extracted shipped Rust (`turn_machine` `T1–T7`, `transcript` `T8–T15`, `policy` `T16–T18`, `surface::{owner, key_canon}` `T19–T23`, `stream_acc` per-byte homomorphism `T24`) | Zero `sorry`/`native_decide`/`bv_decide`; axioms $\subseteq \{\text{propext}, \text{Classical.choice}, \text{Quot.sound}\}$; `CALIBRATE_SUMMARY ... failures=0` |
| **3** | **Lean 4 Differential Oracle (`layout-calc`) + 50k `proptest`** | Unbounded integer geometry & `Block.source` `Place` round-trip proofs (`Row` `R1–R6`, `Cut` `C1–C3`, `Sticky` `S1–S11`, `C4.1–C4.3`, `Place` `place_roundtrip`, `copy_width_independent`, `copy_survives_growth`) compiled to `layout-calc` | Locked 1:1 to `haft_kernel::cell_layout` across 50,000 `proptest` vectors + `differential_vectors.in` + `Audit.lean` calibration |
| **4** | **Alloy 6.2 (`models/relational/*.als`) & TLA+ / TLC (`models/*.tla`, planned)** | Alloy: bounded checks of the design (no code exists that they could be compared with): `HaftSession.als` (calls, consent, tally's hook and box, journal, crash, Esc, resume; 9 asserts) and `HaftTranscript.als` (graph, requests, cut, signatures; 6 asserts); each header names its readings, assumptions and what is not modelled, and its asserts are provisional while the charter's D1 to D7 are open. TLA+: planned multi-task/OS/TTY interleavings (`TurnCancel.tla`, `SubagentTree.tla`, `ScreenStamp.tla`), to be bridged to Ring 2/3 by interleaving conformance tests | Alloy: [`models/relational/calibrate.py`](models/relational/calibrate.py) runs every command against its `expect`, checks that the planted faults of `mutants.json` are caught by the asserts named there, and runs tauten's alloy-referee with the accepted findings of `referee-allow.json`. TLC (planned): `.cfg` 0 errors + every `models/mutants/*.cfg` fails on `\* expect:` |
| **5** | **Surgical `#[cfg(kani)]` + `libFuzzer`** | Bit-precise UTF-8/CRLF/JSON-escape framing in `stream_acc`, positive Unicode allowlist enforcement in `sanitize_display`, and CRC32C/length journal record framing | Bounded Kani proofs pass + `fuzz/{sse,json_delta,markdown,journal}` clean |
| **6** | **Composed `step` Proptest, 4-Wire Replay & Crash Explorer** | 4-stage `step` Lifting Contract (`session' == session` on C4 view events, component invariant preservation), recorded SSE golden + cross-provider `(provider_id, wire_kind)` switch replay across all 4 wire codecs, and `MemJournal::explore_cuts` | Zero frame-condition leaks, zero wire `400`s, zero crash double-execution |
| **7** | **`CC-MD` Suite, `FrameAuditor` (`40..=300`), `VtLineSim` & Basis Gate** | `CC-MD` prefix monotonicity & `stream_equals_batch_on_close`, `.plate` goldens swept across **4 palettes × all 261 widths `40..=300`**, `VtLineSim` ANSI diff parity, and `26/26` (`T01–T26`) $k \le 3$ basis irredundancy (**the task table is an earlier claim under repair, not evidence; the flow's objective checks will replace it**) | Zero `!#rrggbb`, zero ghost glyphs, `render.py --check` clean, `26/26` PASS + `7/7` family & `27/27` operator irredundancy |

### Writing Charon/Aeneas-Clean Ring 0 Rust (`turn_machine`, `transcript`, `policy`, `surface`, `stream_acc`)
- Never shadow kernel module names (`turn_machine`, `transcript`, `policy`, `surface`, `owner`, `stream_acc`) or Lean keywords (`given`, `match`, `end`, `where`) with local variables or parameters.
- Never use `==`/`!=` or `#[derive(PartialEq)]` on structs holding `Option`, or `?` on `Option` (use explicit `match` / `same_*` helpers).
- Never use closures, iterator combinators, `as` casts, slice indexing `s[i]`, or negated range bounds. Use explicit `while` loops with `slice.get(i)` and `checked_*`.
- Exclude `Debug` and test-only items in `[package.metadata.charon] exclude = [...]`.

---

## 4. Workflow & The Survival Rule

- **Flow $\to$ RFC $\to$ Proof / Plate $\to$ Code:** Every behavioral change starts at the step that the project flow (below) gives it, updates its RFC contract first, names the brief task it serves and the charter objectives it touches, proves Ring-0 state/layout laws in Lean 4 or TLC, locks visual changes in `.plate` + `docs/design/`, and wires Ring 1–4 code and tests tagged with axiom (`H1..H7`, `M1..M3`) and basis task (`T01..T26`) IDs. The `T01–T26` table is an earlier claim under repair, not evidence. The Alloy models are evidence about the design only, for the bounds and readings in their headers.
- **Every user-visible failure is a closed `Diagnostic`:** Permanent code (`E0xxx`), actionable help line, and golden text + JSON fixtures enforced by an `every_code` test (`CLI-2`). Commands write only to injected `Output` and return `Result<Outcome, Report>`.
- **The Survival Rule:** An artifact stays in the repo only if it is (1) a machine-checked proof or formal model about shipped code, (2) a test/plate guarding user-visible behavior or `T01–T26` completeness, (3) a counterexample mutant that calibrates a check, or (4) a document the owner signs: the decision brief, the world charter, and accepted RFCs (drafts of these stay while they await the owner). The design inventory is a dated snapshot and is not maintained. No committed logs, trace debris, or scratch receipts.
- **Pre-M1 & Containerized Gates:** Run `python3 scripts/check_basis.py`, `python3 docs/design/render.py --check`, and `sh scripts/sync_wiki.sh --check` today, and after a change under `models/relational/` also `python3 models/relational/calibrate.py` (needs Alloy and a tauten checkout; minutes with `--skip-referee`, hours without); once M1 container images land, run `test`, `proofs`, `model`, `audit`, and `e2e` inside pinned BuildKit images.

### The Project Flow

`haft` follows the flow of the tauten repository, from "why build it" to proved code and back. The method and its skills live there, under `skills/`: `project-flow`, `world-charter`, `objective-check`, `rust-architecture`, and `second-opinion` (on `main`; not in a release yet). `skills/project-flow` says which step a piece of work is at: read it before new work.

| Document | Where | Status |
| :--- | :--- | :--- |
| Decision brief | [docs/decision-brief.md](docs/decision-brief.md) | Draft, awaiting the owner |
| Inventory | [docs/world-inventory.md](docs/world-inventory.md) | Snapshot of the design at `6793c7b`; not maintained |
| World charter | [docs/world-charter.md](docs/world-charter.md) | Accepted by the owner on 1 January 2027, as proposed |
| Seam ledger | `docs/family/seam-ledger.md` in the tally repository | Shared by tally, haft and kerf |

- **Never** record a proposal as the owner's answer.
- **Never** accept an RFC.
- **Never** remove a feature on your own.
