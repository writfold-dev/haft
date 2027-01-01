> **[!IMPORTANT] Project Status — Design & Specification Phase (Pre-M1 Bootstrap)**
> The four foundational Haft 1.0 RFCs ([`docs/rfcs/`](docs/rfcs/README.md)), formal verification boundaries, `26/26` executable completeness basis ([`docs/basis/`](docs/basis/tasks.toml)), and Swiss Grid visual specifications ([`docs/design/`](docs/design/README.md)) are accepted by the repository owner as the clean-slate 1.0 baseline. **No Rust crates (`crates/`), Lean 4 proofs (`proofs/`), or TLA+ models (`models/`) have shipped yet**; implementation proceeds sequentially across Milestones `1.0-M1` through `1.0-M5` ([#1](https://github.com/writfold-dev/haft/issues/1)). Under **Iron Law 1**, all post-bootstrap RFCs and contract amendments require explicit owner sign-off and may never be marked `Accepted` unilaterally by an agent.

> **`haft` is a formally verified, pure-Mealy interactive coding-agent harness — coupling a monotonic zero-reflow terminal surface ($\mathcal{H}_{\text{tty}}$) and frame-stamped operator consent to an append-only branchable transcript DAG ($\mathcal{S}_{\text{tx}}$), a provider-agnostic canonical turn IR across four frontier streaming dialects ($\mathcal{L}_{\text{LLM}}$), and a minimal 4-primitive execution runtime ($\mathcal{T}_{\text{exec}}$) that composes in $k \le 3$ typed stages with `tally`, `collet`, `strop`, `kerf`, and `gripsack`.**

# haft

In a craftsman's workshop, **to haft a blade** is to fit raw cutting steel into a balanced, wedged hardwood grip so the human hand can drive and arrest the edge with sub-millimeter control.

An LLM plus a local shell is raw, stochastic cutting steel ($\mathcal{L}_{\text{LLM}} \times \mathcal{T}_{\text{exec}}$). **`haft`** is the ergonomic human grip ($\mathcal{H}_{\text{tty}}$) between the operator's eyes and hands on `/dev/tty` and that edge—distilling the genuine UX and formal-verification jewels of `writfold-agent` (`273,306` total `.rs` LOC) into a standalone **`~20k–30k` prod Rust SLOC** (advisory scale band, never a brittle CI line-count gate), zero-ratchet 6-crate workspace while leaving epistemic governance to **[`tally`](https://github.com/writfold-dev/tally)**, diff/process/picker surfaces to **`collet` (`seam`, `stride`, `reel`, `gauge`)**, modal editing to **`strop`**, concrete-syntax refactoring to **`kerf`**, and hermetic environments to **`gripsack`**.

---

## Why `haft` Exists

Generic Node/Ink/ratatui coding-agent wrappers (`pi` and ad-hoc CLI loops) break down under real frontier-model workloads in predictable physical ways:

- **Streaming reflow jitter & scroll bounce (`¬H1`):** Re-parsing unrestricted CommonMark (with retroactive setext underlines or reference link definitions) and re-wrapping open ASTs on every SSE delta causes rows above the active line to jump, flicker, and dislodge reading fixation.
- **Mushy keystrokes, idle battery drain & typeahead consent hijacks (`¬H2`):** Sharing an event thread across GC, JSON parsing, hooks, and terminal diffing produces `15–80 ms` typing spikes and `12–200 Hz` idle wakeups—while buffered `Enter` keystrokes queued before a permission box physically hit the display glass inadvertently approve dangerous commands.
- **Destructive rewind & opaque compaction (`¬H3`):** Rewinding an unsuccessful approach truncates abandoned branch nodes, and compacting a 180k-token session overwrites history into an unsearchable black box.
- **Multi-provider signature `400`s & token lies (`¬H4`):** Switching mid-session across OpenAI/Astra (`Responses`), Anthropic (`Messages`), Google (`Gemini`), and multi-origin OpenAI Chat endpoints (OpenAI, Kimi, Z.ai, local servers) leaks foreign `(provider_id, wire_kind)` reasoning signatures or sends unsigned thinking blocks (`HTTP 400`), while fabricated local BPE guesses masquerade as real token or prompt-cache telemetry.
- **Mid-turn `Esc` / steer wedges & parallel budget overspend (`¬H5`):** Interrupting streamed tool arguments or parallel tool batches leaves half-parsed JSON calls or orphaned `tool_use` blocks without matching `tool_result` records (permanently bricking the session with `400`), double-executes mutating calls on crash replay, or lets parallel subagents overspend parent request budgets.
- **Gutter-poisoned copy, invisible Unicode smuggling & theme soup (`¬H6`):** Selecting wrapped code in a terminal TUI copies `│` gutters, line numbers, 4-space expanded tabs, and soft-wrap breaks; incomplete denylists miss `LRM`/`RLM` bidi marks or Unicode Tag characters (`U+E0000..=U+E007F`); light terminals suffer unreadable ANSI contrast; narrow splits clip footer hints mid-word.
- **In-process plugin bloat instead of Unix composition (`¬H7`):** Embedding guest scripting VMs, custom diff viewers, and epistemic databases balloons a harness past 270k LOC instead of speaking schema-locked `--jsonl` and lending `/dev/tty` cleanly.

---

## Key UX & Mathematical Guarantees

| Guarantee | Physical / Formal Enforcement |
| :--- | :--- |
| **`< 1 ms` median keystroke echo (`p99 < 2 ms`) & `0` idle wakeups/sec** | Pure synchronous `step` + `render` (`effects = []`, `#[tauten::non_suspendable]` across `.await`) on a single screen-owner thread, paired with exact deadline sleeping `due(state) == None` at idle (`Axiom H2`). |
| **Monotonic streaming & Construct-Close Markdown (`CC-MD`)** | Closed blocks are immutable; `CC-MD` excludes retroactive setext underlines & reference link definitions, rendering unclosed inline spans and pipe tables literally until closed (`stream_equals_batch_on_close`); running calls fix at a 4-row tail; 2-row sticky prompt headers obey Lean-proved `Cells.Sticky` (`S1–S11`) (`Axiom H1`). |
| **Causal `t_last_empty` frame-stamped consent (`iff`)** | Lean-proved `Owner` reducer (`consent_accept_iff`, `only_a_word_gives`, `post_box_enter_dropped_chars_pass`): a valid key answers `OperatorBox(b)` **iff** `t_last_empty >= t_gave + δ(b)` where `t_last_empty` is sampled *before* the last empty `poll(tty_fd, 0) == 0` check and `δ(b) = δ_disp + δ_settle(b)` accounts for display presentation lag (`AH6`) + `1,000 ms` / `300 ms` settle (`Axiom H2`). |
| **4 frontier provider wires & `(provider_id, wire_kind)` signature isolation** | Native streaming codecs for **OpenAI Responses** (API key + ChatGPT/Astra OAuth PKCE), **Anthropic Messages**, **Google Gemini**, and **OpenAI Chat Completions**—retaining `ProviderSig` iff `(sig.provider_id, sig.wire_kind) == (target.provider_id, target.wire_kind)` and omitting unsigned `Thought { sig: None }` blocks cleanly per wire (`Axiom H4`). |
| **Honest provider-reported telemetry** | Exact `Reported(u64) \| Unknown` provenance for input/output/reasoning tokens, `cache_read` / `cache_write`, and `5H` / `WK` plan quota shares—unknown metrics are omitted, never `0` or `n/a` (`Axiom H4`). |
| **Append-only Transcript DAG, `Alt+T` `/tree` & monotone `Cut(κ)`** | Every prompt, model turn, tool batch, `rewind` (cursor move preserving named `heads`), `fork` (new named branch head), and `/compact` `Cut(κ)` appends to `$XDG_STATE_HOME/haft/sessions/<id>.jsonl` (`V ⊆ V'`, universal head reachability, `replay` equivalence); pre-cut blocks stay 100% browsable in `Ctrl+O` (`PRE-CUT`) (`Axiom H3`). |
| **Intent-before-dispatch crash safety, `project_ctx` bracketedness & fuel conservation** | `flock`-locked CRC32C/length-framed `FileJournal` + blob-before-reference writes + `#[tauten::must_finish] JournalIntent` (reconciling crashes to `Uncertain`, 0 double-exec), `StopReason::Cancelled` + turn-boundary invariant proving `project_ctx_well_bracketed` (no HTTP `400` under `AH5`), and reserve-at-spawn / refund-at-settle subagent fuel conservation (`Axiom H5`). |
| **Direct `Block.source` copy & `Place` round-trip resize** | `Place.byte_offset` indexes immutable UTF-8 source bytes of `Block.source(part)` (`resolve_W(locate_W(p)) == Some(p)` across widths `40..=300`), and `Selection::text` slices `Block.source` directly (`copy_W1 == copy_W2`) with zero gutters, soft wraps, or tab expansion drift (`Axioms H1, H6`). |
| **Positive Unicode allowlist, Swiss Grid palettes & `40..=300` `FrameAuditor`** | Closed Unicode allowlist sanitizer (rejecting C0/C1/ESC/DEL, all bidi incl. `LRM`/`RLM`/isolates, zero-width & Tag block `U+E0000..=U+E007F`), 30-tone / 11-fill **Obsidian Graphite** (`#131417`) & **Cotton Paper** (`#FAFAFB`) palettes, audited across **4 palettes × all 261 integer widths `40..=300`** (`Axiom H6`). |

---

## Workshop Composition ($k \le 3$ Stages, Zero Plugin VM)

`haft` exposes a minimal **4-primitive model toolset** (`read`, `patch`, `exec`, `agent`), schema-locked `--jsonl` / `locs` streams (`StreamRec<T>`, zero outer array envelopes), and zero-retyping `/dev/tty` `LendTty` handoffs:

```sh
# 1. Enter tally's OS RO-.git / RO-.tally + PID-namespace sandbox, run haft inside it, then seal (k = 3)
tally box --allow-agent-net -- haft
tally seal -m "feat: monotonic construct-close markdown" --cite record/arch/markdown

# 2. Pipe the last failed build output from Collet reel straight into a fresh turn (k = 2)
reel out -1 | haft --stdin-attachment

# 3. Fuzzy-pick an earlier session branch across worktrees with stride (zero jq) and resume (k = 3)
haft sessions --tree --jsonl \
  | stride pick --jsonl --show id,branch,updated_at,title \
  | haft resume --stdin-jsonl

# 4. Stream immutable transcript blocks of a saved session into stride pick (zero jq) (k = 2)
haft show 01JGF8K2 --jsonl | stride pick --jsonl --show seq,kind,preview

# 5. Query cross-session prompt-cache hit rates and provider token spend via DuckDB SQL (k = 2)
haft usage --jsonl \
  | duckdb -c "SELECT provider, model, sum(cache_read_tokens) AS cached, sum(output_tokens) AS out FROM read_json_auto('/dev/stdin') GROUP BY 1, 2"

# 6. Headless deterministic batch stream for CI / script orchestration (k = 1)
haft run --prompt "Fix failing doctest in src/cut.rs and run cargo test" --jsonl
```

Inside an interactive `haft` session:
- Open `/tree` via **`Alt+T`** (single prefix-free chord keeping `Esc` strictly 1-key prefix-free across every posture) to rewind or fork from any completed turn boundary.
- Jump from any transcript citation, tool receipt, or `haft locs` output directly into **`strop`** at exact `(path, line, col)` (`LendTty`, zero retyping).
- Open the turn or candidate worktree diff directly in **`seam`** (`/seam`, `LendTty`) to stage hunks or jump into `strop`.
- `/compact` works standalone in any repository (`T10`); when `.tally/` is present, `haft` opportunistically enriches session start and pre-compaction cuts with `tally packet --jsonl` and honors `< 15 ms` external `tally hook` pre-tool/stop checks—with **zero** in-process `tally` crate or SQLite coupling.

---

## 6-Crate Architecture & Complementary 7-Layer Verification Matrix

`haft` sits in an advisory **`~20k–30k` prod Rust SLOC** scale band (keeping `#![no_std]`, zero-dependency `haft-kernel` lean at `~3k–4k` SLOC across 6 pure calculi for `< 2 min` Lean 4 proof builds; modularity is enforced by Tauten per-function cognitive complexity & nesting rules rather than repo/crate SLOC walls), static Linux x86_64 `musl` (`rustls`-only), and **seven explicitly bounded, complementary verification layers**:

| Layer | Verifier | Exact Boundary & Connection to Shipped Code | Gate Contract |
| :--- | :--- | :--- | :--- |
| **1** | **Tauten v2.11 (`tauten.v2.toml`)** | Static MIR/HIR `effects = []` purity (Rings 0, 1, 2, 4, `host_pure`, `haft-basis-tests`), inward ring DAG, `#[tauten::startup]`, `#[tauten::persisted]`, `#[tauten::must_finish]`, `#[tauten::non_suspendable]`, `16/20/24` `[structure]` ceilings | Zero ratchets/baselines + live `tests/tauten-planted/` meta-test |
| **2** | **Lean 4 Charon/Aeneas (`proofs/Kernel/` + `Tauten.Calibrate`)** | **24 unbounded code-level safety, progress & `iff` theorems** directly over Aeneas-extracted shipped Rust (`turn_machine`, `transcript`, `policy`, `surface::{owner, key_canon}`, `stream_acc` per-byte homomorphism) | Zero `sorry`/`native_decide`/`bv_decide`, standard axioms only, `failures = 0` |
| **3** | **Lean 4 Differential Oracle (`layout-calc`) + 50k `proptest`** | Unbounded integer geometry & `Block.source` `Place` round-trip proofs (`proofs/Layout/{Row,Cut,Sticky,C4,Place}.lean`) compiled to native `layout-calc` and **locked 1:1 to `haft_kernel::cell_layout`** | 50,000 `proptest` vectors + `differential_vectors.in` + `Audit.lean` calibration |
| **4** | **Alloy 6.2 (`models/relational/*.als`) & TLA+ / TLC (`models/*.tla`, planned)** | Alloy: bounded checks of the design (no code exists that they could be compared with): `HaftSession.als` (calls, consent, tally's hook and box, journal, crash, Esc, resume; 9 asserts) and `HaftTranscript.als` (graph, requests, cut, signatures; 6 asserts) + planned multi-actor/OS/TTY concurrency protocols (`TurnCancel.tla`, `SubagentTree.tla`, `ScreenStamp.tla`) | Alloy: [`models/relational/calibrate.py`](models/relational/calibrate.py) runs every command against its `expect`, checks that the planted faults of `mutants.json` are caught by the asserts named there, and runs tauten's alloy-referee with the accepted findings of `referee-allow.json`. TLC (planned): `.cfg` 0 errors + `models/mutants/*.cfg` rejected |
| **5** | **Surgical `#[cfg(kani)]` + `libFuzzer`** | Bounded bit-precise UTF-8/CRLF/JSON-escape framing in `stream_acc`, Unicode allowlist enforcement in `sanitize_display`, and CRC32C/length journal record framing | All Kani harnesses pass + `fuzz/{sse,json_delta,markdown,journal}` clean |
| **6** | **Ring 2 Composed `step`, 4-Wire Replay & Crash Explorer** | Stateful `proptest` verifying the 4-stage `step` Lifting Contract, recorded SSE golden + cross-provider `(provider_id, wire_kind)` loopback replay across all 4 wire codecs, and `MemJournal::explore_cuts` crash recovery | Zero frame-condition leaks, zero wire `400`s, zero crash double-execution |
| **7** | **`CC-MD` Suite, `FrameAuditor` (`40..=300`), `VtLineSim` & Basis Gate** | `CC-MD` prefix-monotonicity & `stream_equals_batch_on_close` proptests, `.plate` goldens swept across **4 palettes × 261 widths (`40..=300`)**, `VtLineSim` ANSI diff parity, and `26/26` (`T01–T26`) $k \le 3$ basis irredundancy | Zero `!#rrggbb`, zero ghost glyphs, `26/26` PASS + `7/7` family & `27/27` operator irredundancy |

---

## Permanent Non-Goals

- **NO epistemic KB, ontology, run-plan, or gate database:** Epistemic judgments, witness pins, `tally box` containment, and `tally seal` commit verification belong exclusively to **[`tally`](https://github.com/writfold-dev/tally)**.
- **NO embedded Starlark / Monty / JS / Lua scripting or plugin VM:** Multi-file structural edits use **`kerf`** (concrete-syntax splice) and `exec` inside `tally box`.
- **NO built-in modal editor, custom diff pager, or SQL analytics DSL:** Those belong to **`strop`**, **`collet` (`seam`, `stride`, `reel`, `gauge`)**, and **`duckdb`** over `haft --jsonl`.
- **NO Tauten ratchets or god-objects:** Zero `tauten-*-ratchet.toml` files; state stays factored into six small orthogonal sub-structs across `SessionState × UiState` (`<= 16` fields, `<= 24` methods per struct).

---

## Documentation

- [AGENTS.md](AGENTS.md) — Iron Laws, 6-crate advisory scale bands (`~20k–30k` prod SLOC), zero-ratchet Tauten v2.11 rules, and 7-layer verification discipline.
- [Visual Design & Look-Plate Reference](docs/design/README.md) — Curated Swiss Grid design language, Obsidian Graphite & Cotton Paper palettes, syntax tones, and deterministic SVG mock plates (`render.py`).
- [RFC Registry](docs/rfcs/README.md) — The 4 accepted clean-slate RFCs governing Haft 1.0.
- [Decision brief](docs/decision-brief.md) and [world charter](docs/world-charter.md) — The brief is a draft awaiting the owner; the charter was accepted by the owner on 1 January 2027, as proposed. See also the [design inventory](docs/world-inventory.md) they cite.
- [The Living Model](docs/model/README.md) — Physical substrates, factored Mealy algebra, axioms (`M1–M3`, `H1–H7`), `T01–T26` completeness basis, visual laws, and verification boundaries.

## License

MIT — see [LICENSE](LICENSE).
