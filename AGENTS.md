> **`haft` is a formally verified, pure-Mealy interactive coding-agent harness — coupling a monotonic zero-reflow terminal surface ($\mathcal{H}_{\text{tty}}$) and frame-stamped operator consent to an append-only branchable transcript DAG ($\mathcal{S}_{\text{tx}}$), a provider-agnostic canonical turn IR across four frontier streaming dialects ($\mathcal{L}_{\text{LLM}}$), and a minimal 4-primitive execution runtime ($\mathcal{T}_{\text{exec}}$) that composes in $k \le 3$ typed stages with `tally`, `collet`, `strop`, `kerf`, and `gripsack`.**

# AGENTS.md — Working Agreements & Iron Laws for `haft`

Read this file, the [RFC Registry](docs/rfcs/README.md), and the [Visual Design Reference](docs/design/README.md) before modifying anything. `haft` was extracted cleanly from the 273k-LOC `writfold` monolith to stay diamond-crisp (`~23,500` prod Rust SLOC across 6 crates), mathematically proved, visually uncompromising, and permanently free of god-objects and Tauten ratchets.

---

## 1. The Five Iron Laws (Non-Negotiable)

### Iron Law 1 — NO "Accept RFCs by Default" & Mandatory Basis Irredundancy
- **No agent may mark an RFC `Accepted` unilaterally.** Every new RFC, CLI subcommand, slash command, persisted journal/JSONL record shape, semantic palette tone, or Ring-0 kernel calculus change requires **explicit owner sign-off**.
- **Basis Admission Gate:** Any proposed command, tool primitive, overlay, or flag must name a concrete failing workflow in `docs/basis/tasks.toml` (`T01–T24`) that it moves from `FAIL` $\to$ `PASS` at $k \le 3$ (under closures **C1–C5**: `!scrapes_structured_prose && !requires_retype && !violates_c4`) **and** pass the `tests/basis.rs` **Tier-1 irredundancy check** (deleting any owned operator family must break $\ge 1$ task in `T01–T24`).
- If `tally`, `collet` (`seam`, `stride`, `reel`, `gauge`), `strop`, `kerf`, `gripsack`, `duckdb`, or `rg`/`fd`/`sd` already composes to solve the workflow in $k \le 3$ stages, **refuse the feature**.

### Iron Law 2 — Permanent Physical Scope (Zero KB, Zero Guest VM, Zero God-Objects)
- **Zero in-process KB, run-plan, goal, or policy database:** `haft` never links `tally` crates or opens `.tally/` SQLite files. Epistemic context and guardrails cross strictly via external CLI/JSONL seams (`tally packet --jsonl`, `< 15 ms` `tally hook`, `tally box`, `tally seal`).
- **Zero embedded scripting or plugin VM:** **NO** Starlark, **NO** Monty Python-subset guest, **NO** Lua/QuickJS/Wasm extension host. Multi-file concrete-syntax edits run via **`kerf`** or `exec` inside `tally box`.
- **Minimal 4-primitive model toolset:** `read`, `patch`, `exec`, `agent`. Do not rebuild custom search walkers, worktree managers, commit tools, or bug-report trackers in Rust.
- **Factored orthogonal state — zero god-objects:** Never recreate `Engine` (48 fields), `Scene` (38 duplicated fields), or `Present` (70 fields / 11 `Option` modals). Session and UI state stay factored into five small components (`TranscriptDag`, `FleetTurnMachine`, `ConsentQueue`, `PromptComposer`, `ViewportState`), modals are **one** closed `Overlay` sum type, and `haft_view::render(&SessionState, &UiState, Size) -> LaidFrame` is a pure function with zero duplicated `Scene` cache.

### Iron Law 3 — Zero-Ratchet Tauten v2.11 Discipline
- **Zero debt, zero ratchets, zero baselines — from commit 1 forever.** Never create `tauten-structure-ratchet.toml`, `tauten-modules-ratchet.toml`, or `tauten-baseline.json`. Never widen an effect budget or `external_deps` allowlist to silence a check; split over-budget types or functions in the same change.
- Pin `ghcr.io/tauten-dev/tauten-cli:v2.11.1` and `ghcr.io/tauten-dev/tauten-lean:v2.11.1` by immutable digest in `Dockerfile` and `proofs/Dockerfile`.
- `[dependencies_policy] deny = ["openssl", "openssl-sys", "native-tls"]` — static Linux x86_64 `musl` binary only (`PLATFORM-LINUX-X64`).
- **Enforced `[structure]` ceilings (`tauten.v2.toml`):**
  - `max_struct_fields = 16`
  - `max_enum_variants = 20`
  - `max_inherent_methods = 24`
  - `max_cognitive_complexity = 20`
  - `max_nesting_depth = 4`
  - `max_file_prod_sloc = 400`
  - `deny_panics = true`, `deny_indexing = true`, `allow_expect = false` (`overflow-checks = true` in release; `#![forbid(unsafe_code)]` across Rings 0, 1, 2, 4; zero `#[allow]`, zero `#[expect]` in Ring 0).
- **Enforced `[protocol]` & `[persisted]` contracts:**
  - `#[tauten::non_suspendable]` on `OwnerFrameGuard` across the synchronous screen-owner hot path (`TAU-A008`).
  - `#[tauten::must_finish]` on `JournalIntent`, `SseStreamHandle`, `ChildGroupHandle`, and `TtyLease` (`TAU-R006`).
  - `deny_join_handle_drop = true` (`TAU-A020`), `deny_extern_c_unwind = true` (`TAU-U003`).
  - `#[tauten::persisted]` locked in `tauten-persisted.lock` (`TAU-P001`, `TAU-P002`) on all journal v1 entries, `--jsonl`/`collet.loc.v1` machine records, and `tally` hook DTOs (read-only upstream OpenAI/Anthropic/Gemini SSE wire structs explicitly documented in `exempt_types`).
- Prove the gate is live via standalone non-workspace `tests/tauten-planted/` asserting exact detections of `TAU-E001` (direct & transitive), `TAU-M002`, `TAU-M004`, `TAU-M005`, `TAU-P002`, `TAU-R006`, `TAU-A008`, `TAU-A020`, and `TAU-U003`.

### Iron Law 4 — Screen-Owner Latency, Monotonic Streaming & Visual Craft
- **Synchronous hot path:** Keystroke $\to$ `step` $\to$ `render` never awaits I/O or blocks on child processes (`p50 < 1 ms`, `p99 < 2 ms`). Idle sessions return `due(state) == None` (`0` wakeups/sec).
- **Closed blocks never change; one line moves, and it is not in the transcript.** Unclosed Markdown spans/fences/tables render literal marks until closed; fleet column widths only grow during an active turn; unknown telemetry is omitted (never `0` or `n/a`).
- **Closed Swiss Grid semantic palette:** Every painted cell resolves through `SemanticTokens` ([`docs/design/palette.md`](docs/design/palette.md)) — zero raw `#rrggbb` literals outside the palette module. Every screen passes `FrameAuditor` (`INV-GRID`, `INV-KEYCAP`, `INV-ALIGN`, `INV-CONTRAST >= 4.5:1`, `INV-ACCENT`, `INV-NO-COLOR`) across 4 palettes (`Obsidian Graphite`, `Cotton Paper`, `Ansi16`, `NoColor`/ASCII) × 6 widths (`48, 60, 80, 100, 120, 140`).
- If a visual change alters a documented screen, update `docs/design/src/*.txt` and run `python3 docs/design/render.py` (`render.py --check` is gated in CI).

### Iron Law 5 — Quantitative SLOC Budgets
- **Total 6-crate workspace ceiling:** **`~23,500` prod Rust SLOC**:
  - Ring 0 `crates/haft-kernel`: **`~3,400` prod SLOC** (`#![no_std]`, `0` deps) across **5 pure calculi**:
    1. `cell_layout` (`~1,100` SLOC): `row::place`, `cut::keep`, `sticky::resolve`, `c4::{track_fill, stop_at, window_follow}`, `place::{locate, clip, copy_range}`
    2. `turn_machine` (`~750` SLOC): pure Mealy turn & parallel batch reducer, well-bracketed `Call -> Result` tombstone synthesis, child `Budget` fuel
    3. `transcript` (`~600` SLOC): append-only DAG cursor (`fork`, `rewind`), compaction `Cut(κ)` projector `project_ctx`, cross-provider `ProviderSig` filter, integer token fold
    4. `surface` (`~550` SLOC): frame-stamped `Owner` consent reducer (`drew`/`shown`/`gave`/`due`), prefix-free `KeyCanon` checker, UTF-8/C0/C1/bidi sanitizer
    5. `stream_acc` (`~400` SLOC): chunk-split-homomorphic SSE frame splitter & streaming JSON tool-argument framing tracker
  - Ring 1 `crates/haft-proto`: **`~2,800` prod SLOC**
  - Ring 2 `crates/haft-engine`: **`~5,600` prod SLOC**
  - Ring 3 `crates/haft-host`: **`~6,200` prod SLOC**
  - Ring 4 `crates/haft-view`: **`~4,700` prod SLOC**
  - Edge `crates/haft`: **`~800` prod SLOC**

---

## 2. Strict 6-Crate Ring DAG

Dependencies point strictly **inward** (`require_component_coverage = true`, closed `allowed_deps` and `external_deps`):

| Ring | Crate | Effects (`tauten.v2.toml`) | Allowed Deps | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| **Ring 0** | `crates/haft-kernel` | `[]` (`external_deps = []`) | `[]` | `#![no_std]`, `#![forbid(unsafe_code)]`, 0 deps, 0 floats/panics/indexing; 5 pure calculi (`cell_layout`, `turn_machine`, `transcript`, `surface`, `stream_acc`). |
| **Ring 1** | `crates/haft-proto` | `[]` | `["haft_kernel"]` | Closed newtypes (`SessionId`, `NodeId`, `AgentId`, `CallId`, `ConsultToken`, `Loc`), `#[tauten::persisted]` journal contract v1 (`Seq`, `Intent`, `Outcome`, `Cut`, `Uncertain`), `--jsonl` records (`Rec<Session>`, `Rec<Turn>`, `Rec<Usage>`, `Rec<Agent>`), external `tally` hook/packet DTOs, and 4-primitive tool schemas (`read`, `patch`, `exec`, `agent`). |
| **Ring 2** | `crates/haft-engine` | `[]` | `["haft_kernel", "haft_proto"]` | Narrow port traits (`ProviderPort`, `ExecPort`, `HookPort`, `JournalPort`, `TtyPort`, `ClockPort`, `ClipboardPort`), deterministic & crash-exploring fakes, 4 canonical provider wire codecs (`openai_responses`, `anthropic_messages`, `gemini_stream`, `openai_chat`), retry/cooldown admission, subagent tree & FIFO mailbox coordinator, single-owner `pump` + `due` driver. Never names `haft-host`. |
| **Ring 3** | `crates/haft-host` | `["net", "fs.read", "fs.write", "process", "clock", "env"]`; `host_pure` = `[]` | `["haft_kernel", "haft_proto", "haft_engine", "host_pure"]` | `Authority` slices minted once in `#[tauten::startup]`; `tokio` + `tokio-rustls` HTTPS/SSE client (`macros` disabled, zero `tokio::select!`), `0600` OAuth PKCE / API-key store, PGID child runner, `< 15 ms` external `tally` CLI/hook invoker, `fsync` `FileJournal` + lock-free `StreamReader` + SHA-256 blob store, `/dev/tty` `poll(0)` timestamped reader, synchronized `DECSTBM`/`DECSET 2026` ANSI writer, and `LendTty` (`strop`/`seam` handoff). |
| **Ring 4** | `crates/haft-view` | `[]` | `["haft_kernel", "haft_proto", "haft_engine"]` | Pure projection `render(&SessionState, &UiState, Size) -> LaidFrame`, Construct-Close Markdown, pure lexical 8-class `syntax` highlighter, closed Swiss Grid `SemanticTokens`, statusline + monotonic fleet table + `PasteChip` composer + closed `Overlay` sum views, CLI verbs (`run`, `resume`, `sessions`, `show`, `usage`, `login`, `gc`, `doctor`) writing only to injected `Output`. Never names `haft-host`. |
| **Edge** | `crates/haft` | Startup cap minting only | All internal crates | Thin `#[tauten::startup] fn main()`, terminal restoration signal hook, `JoinSet`-supervised Tokio edge runtime wiring Ring 3 adapters into Ring 2 & Ring 4. |

### Tauten v2.11 Trigger Table

| When you write… | Use | Enforced by |
| :--- | :--- | :--- |
| Network, filesystem, process, TTY, clipboard, or clock I/O in Rings 0–2 & 4 | Narrow port trait from `haft_engine::port` | `TAU-E001` |
| System I/O in `haft-host` | Narrow `tauten::cap::*` slice minted once in `#[tauten::startup]` in `crates/haft/src/main.rs` | `TAU-S050`, `TAU-S051`, `TAU-E001` |
| In-flight journal intent, SSE stream, child process group, or `/dev/tty` handoff | `#[tauten::must_finish]` linear handle (`JournalIntent`, `SseStreamHandle`, `ChildGroupHandle`, `TtyLease`) | `TAU-R006` |
| Synchronous screen-owner `step` / `render` guard | `#[tauten::non_suspendable]` `OwnerFrameGuard` | `TAU-A008` |
| Journal v1 entry, `--jsonl` record, `collet.loc.v1`, or `tally` hook DTO | `#[tauten::persisted]` + `cargo tauten persisted --record` (`tauten-persisted.lock`) | `TAU-P001`, `TAU-P002` |
| Read-only third-party provider SSE wire payload | Entry in `[persisted].exempt_types` with one-line reason | `TAU-P002` |
| Pure decision or state-machine transition | Pure function in `crates/haft-kernel` proved in Lean 4; elsewhere `#[tauten::pure]` | `proofs` gate, `TAU-E001` |

---

## 3. Non-Overlapping Formal Verification Matrix

Every failure class has **one** authoritative verifier — zero duplicate shadow models, zero proof theater (full contract in [RFC 2](docs/rfcs/2026-12-31-kernel-and-verification-boundaries.md)):

| # | Verifier | Exact Boundary Owned | Non-Vacuity / Calibration Rule |
| :--- | :--- | :--- | :--- |
| **1** | **Tauten v2.11 (`cargo tauten check`)** | Ring purity (`effects = []`), `rustls`-only (`deny = ["openssl", ...]`), inward DAG, `#[tauten::startup]`, `tauten-persisted.lock`, `#[tauten::must_finish]`, `#[tauten::non_suspendable]`, `[structure]` ceilings (`16/20/24`) | Zero ratchets/baselines + `tests/tauten-planted/` must trigger every planted rule ID |
| **2** | **Lean 4 Charon/Aeneas (`proofs/` + `Tauten.Calibrate`)** | Ring-0 state machines (`turn_machine`, `transcript`, `surface::owner`, `KeyCanon`): `dispatch_needs_pass`, `verdict_needs_token`, `batch_well_bracketed`, `fuel_monotone`, `rewind_preserves_ancestors`, `cut_preserves_dag`, `foreign_sig_stripped`, `box_seen_first`, `older_never_answers`, `only_a_word_gives`, `enter_after_a_box_is_dropped`, `keycanon_prefix_free` | Zero `sorry`/`native_decide`/`bv_decide`; axioms $\subseteq \{\text{propext}, \text{Classical.choice}, \text{Quot.sound}\}$; `CALIBRATE_SUMMARY ... failures=0` |
| **3** | **Lean 4 Native Oracle (`layout-calc`) + `proptest`** | Ring-0 integer layout & slice calculi (`cell_layout`: `Row` `R1–R6`, `Cut` `C1–C3`, `Sticky` `S1–S11`, `C4.1–C4.3`, `Place` `place_survives_the_width` & `cut_joins`) | Proved in Lean 4, compiled to `layout-calc`, locked 1:1 to Rust across 50,000 `proptest` vectors + `differential_vectors.in` |
| **4** | **TLA+ / TLC (`models/*.tla`)** | Multi-task/OS interleavings: `TurnCancel.tla` (`NoOrphanToolCall`, `NoDoubleDispatch`, `EveryTurnTerminates`), `SubagentTree.tla` (FIFO mail at turn boundaries, kill propagation), `ScreenStamp.tla` (`WakeLossFree`, `StaleKeyNeverApproves` across `LendTty`) | Passing `.cfg` reaches 0 errors **and** every `models/mutants/*.cfg` fails on its `\* expect:` invariant |
| **5** | **Surgical `#[cfg(kani)]` + `libFuzzer` + Crash Fakes** | Bit-precise chunk-split homomorphism (`feed(a++b) == feed(b) ∘ feed(a)`) on `stream_acc` SSE & JSON-delta framers, UTF-8/C0/C1/bidi sanitizer safety, journal v1 framing, and `MemJournal` exhaustive cut-point crash exploration | Bounded Kani proofs pass + `fuzz/{sse,json_delta,markdown,journal}` + zero crash double-execution |
| **6** | **Look-Plates (`FrameAuditor` + `VtLineSim`) & `tests/basis.rs`** | Visual/accessibility craft (`INV-GRID`, `INV-KEYCAP`, `INV-ALIGN`, `INV-CONTRAST`, `INV-ACCENT`, `INV-NO-COLOR` across 4 palettes × 6 widths), incremental VT scroll/diff cell parity, and `24/24` (`T01–T24`) $k \le 3$ basis irredundancy | Zero `!#rrggbb`, zero ghost glyphs, `render.py --check` clean, `24/24` PASS + 100% Tier-1 irredundancy |

### Writing Charon/Aeneas-Clean Ring 0 Rust (`turn_machine`, `transcript`, `surface`)
- Never shadow kernel module names (`turn_machine`, `transcript`, `surface`, `owner`) or Lean keywords (`given`, `match`, `end`, `where`) with local variables or parameters.
- Never use `==`/`!=` or `#[derive(PartialEq)]` on structs holding `Option`, or `?` on `Option` (use explicit `match` / `same_*` helpers).
- Never use closures, iterator combinators, `as` casts, slice indexing `s[i]`, or negated range bounds. Use explicit `while` loops with `slice.get(i)` and `checked_*`.
- Exclude `Debug` and test-only items in `[package.metadata.charon] exclude = [...]`.

---

## 4. Workflow & The Survival Rule

- **Model + RFC $\to$ Proof / Plate $\to$ Code:** Every behavioral change updates its RFC/model contract first, proves Ring-0 state/layout laws in Lean 4 or TLC, locks visual changes in `.plate` + `docs/design/`, and wires Ring 1–4 code and tests tagged with axiom (`H1..H7`, `M1..M3`) and basis task (`T01..T24`) IDs.
- **Every user-visible failure is a closed `Diagnostic`:** Permanent code (`E0xxx`), actionable help line, and golden text + JSON fixtures enforced by an `every_code` test (`CLI-2`). Commands write only to injected `Output` and return `Result<Outcome, Report>`.
- **The Survival Rule:** An artifact stays in the repo only if it is (1) a machine-checked proof or formal model about shipped code, (2) a test/plate guarding user-visible behavior or `T01–T24` completeness, or (3) a counterexample mutant that calibrates a check. No committed logs, trace debris, or scratch receipts.
- **Containerized Gates:** Once M1 container images land, run `test`, `proofs`, `model`, `audit`, and `e2e` inside pinned BuildKit images rather than relying on host toolchains.
