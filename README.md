> **`haft` is a formally verified, pure-Mealy interactive coding-agent harness — coupling a monotonic zero-reflow terminal surface ($\mathcal{H}_{\text{tty}}$) and frame-stamped operator consent to an append-only branchable transcript DAG ($\mathcal{S}_{\text{tx}}$), a provider-agnostic canonical turn IR across four frontier streaming dialects ($\mathcal{L}_{\text{LLM}}$), and a minimal 4-primitive execution runtime ($\mathcal{T}_{\text{exec}}$) that composes in $k \le 3$ typed stages with `tally`, `collet`, `strop`, `kerf`, and `gripsack`.**

# haft

In a craftsman's workshop, **to haft a blade** is to fit raw cutting steel into a balanced, wedged hardwood grip so the human hand can drive and arrest the edge with sub-millimeter control.

An LLM plus a local shell is raw, stochastic cutting steel ($\mathcal{L}_{\text{LLM}} \times \mathcal{T}_{\text{exec}}$). **`haft`** is the ergonomic human grip ($\mathcal{H}_{\text{tty}}$) between the operator's eyes and hands on `/dev/tty` and that edge—distilling the genuine UX and formal-verification jewels of `writfold-agent` into a standalone **~23,500 prod Rust SLOC**, zero-ratchet 6-crate workspace while leaving epistemic governance to **[`tally`](https://github.com/writfold-dev/tally)**, diff/process/picker surfaces to **`collet` (`seam`, `stride`, `reel`, `gauge`)**, modal editing to **`strop`**, concrete-syntax refactoring to **`kerf`**, and hermetic environments to **`gripsack`**.

---

## Why `haft` Exists

Generic Node/Ink/ratatui coding-agent wrappers (`pi` and ad-hoc CLI loops) break down under real frontier-model workloads in predictable physical ways:

- **Streaming reflow jitter & scroll bounce (`¬H1`):** Re-parsing and re-wrapping open Markdown ASTs on every SSE delta causes rows above the active line to jump, flicker, and dislodge reading fixation.
- **Mushy keystrokes, idle battery drain & typeahead consent hijacks (`¬H2`):** Sharing an event thread across GC, JSON parsing, hooks, and terminal diffing produces `15–80 ms` typing spikes and `12–200 Hz` idle wakeups—while buffered `Enter` keystrokes queued before a permission box hit the glass inadvertently approve dangerous commands.
- **Destructive rewind & opaque compaction (`¬H3`):** Rewinding an unsuccessful approach truncates history, and compacting a 180k-token session turns prior reads and tool outputs into an unsearchable black box.
- **Multi-provider signature `400`s & token lies (`¬H4`):** Switching mid-session between OpenAI/Astra (`Responses`), Anthropic (`Messages`), and Google (`Gemini`) leaks foreign reasoning signatures (`HTTP 400`), while fabricated local BPE guesses masquerade as real token or prompt-cache telemetry.
- **Mid-turn `Ctrl-C` / steer wedges (`¬H5`):** Interrupting parallel tool calls leaves orphaned `tool_use` blocks without matching `tool_result` records (permanently bricking the session with `400`) or double-executes mutating calls on crash replay.
- **Gutter-poisoned copy & theme soup (`¬H6`):** Selecting wrapped code in a terminal TUI copies `│` gutters, line numbers, and hard-wrap breaks; light terminals suffer unreadable ANSI contrast; narrow splits clip footer hints mid-word.
- **In-process plugin bloat instead of Unix composition (`¬H7`):** Embedding guest scripting VMs, custom diff viewers, and epistemic databases balloons a harness past 250k LOC instead of speaking schema-locked `--jsonl` and lending `/dev/tty` cleanly.

---

## Key UX & Mathematical Guarantees

| Guarantee | Physical / Formal Enforcement |
| :--- | :--- |
| **`< 1 ms` median keystroke echo (`p99 < 2 ms`) & `0` idle wakeups/sec** | Pure synchronous `step` + `render` (`effects = []`, `#[tauten::non_suspendable]` across `.await`) on a single screen-owner thread, paired with exact deadline sleeping `due(state) == None` at idle (`Axiom H2`). |
| **Zero streaming reflow jitter & Construct-Close Markdown** | Closed blocks are immutable; unclosed Markdown spans/fences/tables render literal delimiters until closed; running calls fix at a 4-row tail; 2-row sticky prompt headers obey Lean-proved `Cells.Sticky` (`S1–S11`) (`Axiom H1`). |
| **Frame-stamped anti-typeahead consent** | Lean-proved `Owner` reducer (`box_seen_first`, `older_never_answers`, `enter_after_a_box_is_dropped`): a buffered key with unread-poll timestamp `came < t_gave` can **never** answer a newly painted approval box, plus a 1,000 ms / 300 ms post-box `Enter` bounce guard (`Axiom H2`). |
| **4 frontier provider wires over one canonical `ModelItem` IR** | Native streaming codecs for **OpenAI Responses** (API key + ChatGPT/Astra OAuth PKCE), **Anthropic Messages**, **Google Gemini**, and **OpenAI Chat Completions**—preserving same-wire opaque reasoning signatures & cache breakpoints while stripping foreign `ProviderSig` bytes cleanly on mid-session switch (`Axiom H4`). |
| **Honest provider-reported telemetry** | Exact `Reported(u64) \| Unknown` provenance for input/output/reasoning tokens, `cache_read` / `cache_write`, and `5H` / `WK` plan quota shares—unknown metrics are omitted, never `0` or `n/a` (`Axiom H4`). |
| **Append-only Transcript DAG & lossless `Cut(κ)`** | Every prompt, model turn, tool batch, steer return, `rewind`, `fork`, and `/compact` cut appends to `$XDG_STATE_HOME/haft/sessions/<id>.jsonl`; pre-cut blocks remain 100% browsable and searchable in `Ctrl+O` with `PRE-CUT` sticky badges (`Axiom H3`). |
| **Intent-before-dispatch crash safety & well-bracketed batches** | `fsync`ed `JournalIntent` (`#[tauten::must_finish]`) before every side effect (reconciling torn crashes to `Uncertain`, never double-executing), plus Lean-proved `batch_well_bracketed` synthesizing deterministic tombstones on `Esc`/crash so orphaned-`tool_use` `400` wedges are unreachable (`Axiom H5`). |
| **Logical `Place` resize & gutter-free copy** | `Place = (BlockId, Part, ByteOffset)` preserves scroll anchor and live selection across terminal width changes (`48..300` cols), and `Selection::text` (`cut_joins`) copies clean source lines with zero `│` gutters, line numbers, or soft-wrap newlines (`Axioms H1, H6`). |
| **Swiss Grid palettes & `FrameAuditor` Look-Plates** | Closed 30-tone / 11-fill semantic palette across **Obsidian Graphite** dark (`#131417`), **Cotton Paper** light (`#FAFAFB`, every word tone $\ge 5.6:1$ on white), ANSI-16, and `NO_COLOR`/ASCII—mechanically audited across 4 palettes × 6 widths (`48..140`) (`Axiom H6`). |

---

## Workshop Composition ($k \le 3$ Stages, Zero Plugin VM)

`haft` exposes a minimal **4-primitive model toolset** (`read`, `patch`, `exec`, `agent`), schema-locked `--jsonl` / `locs` streams (`Stream<Rec<s>>`, zero outer array envelopes), and zero-retyping `/dev/tty` `LendTty` handoffs:

```sh
# 1. Run an interactive haft session inside tally's OS RO-.git / RO-.tally sandbox, then seal (k = 2)
tally box --allow-agent-net -- haft
tally seal -m "feat: monotonic construct-close markdown" --cite record/arch/markdown

# 2. Pipe the last failed build output from Collet reel straight into a fresh turn (k = 2)
reel out -1 | haft --stdin-attachment

# 3. Fuzzy-pick an earlier session branch across worktrees with stride (zero jq) and resume (k = 3)
haft sessions --tree --jsonl \
  | stride pick --jsonl --show id,branch,updated_at,title \
  | haft resume --stdin-jsonl

# 4. Query cross-session prompt-cache hit rates and provider token spend via DuckDB SQL (k = 2)
haft usage --jsonl \
  | duckdb -c "SELECT provider, model, sum(cache_read_tokens) AS cached, sum(output_tokens) AS out FROM read_json_auto('/dev/stdin') GROUP BY 1, 2"

# 5. Headless deterministic batch stream for CI / script orchestration (k = 1)
haft run --prompt "Fix failing doctest in src/cut.rs and run cargo test" --jsonl
```

Inside an interactive `haft` session:
- Jump from any transcript citation, tool receipt, or compiler diagnostic directly into **`strop`** at exact `(path, line, col)` (`LendTty`, zero retyping).
- Open the turn or candidate worktree diff directly in **`seam`** (`/seam`, `LendTty`) to stage hunks or jump into `strop`.
- When `.tally/` is present in the worktree, `haft` automatically hydrates session start and pre-compaction cuts with `tally packet --jsonl` and honors `< 15 ms` external `tally hook` pre-tool/stop checks—with **zero** in-process `tally` crate or SQLite coupling.

---

## 6-Crate Architecture & Non-Overlapping Verification Matrix

`haft` targets **`~23,500` prod Rust SLOC** (`~3,400` SLOC in `#![no_std]`, zero-dependency `haft-kernel`), static Linux x86_64 `musl` (`rustls`-only), and **one authoritative formal verifier per failure class**:

| Verifier | Authoritative Failure Class Owned | Gate Contract |
| :--- | :--- | :--- |
| **1. Tauten v2.11 (`tauten.v2.toml`)** | Effect purity (`effects = []` on Rings 0, 1, 2, 4, `host_pure`, `haft-basis-tests`), inward ring DAG, `#[tauten::startup]`, `#[tauten::persisted]`, `#[tauten::must_finish]`, `#[tauten::non_suspendable]`, `[structure]` ceilings | Zero ratchets, zero baselines, live `tests/tauten-planted/` meta-test |
| **2. Lean 4 (`proofs/` + `Tauten.Calibrate`)** | Unbounded deductive correctness of Ring-0 state machines (`turn_machine`, `transcript`, `surface::owner`, `KeyCanon`) over Charon/Aeneas-extracted shipped Rust | Zero `sorry`, axioms $\subseteq \{\text{propext}, \text{Classical.choice}, \text{Quot.sound}\}$, `failures = 0` |
| **3. Lean 4 Native Oracle (`layout-calc`) + `proptest`** | Exact integer layout & slice laws (`cell_layout`: `Row`, `Cut`, `Sticky`, `Place`, `C4`) without Aeneas slice-loop WP bloat | Proved in Lean 4, compiled to `layout-calc`, locked 1:1 to Rust across 50,000 `proptest` vectors |
| **4. TLA+ / TLC (`models/*.tla`)** | Multi-task/OS concurrency & TTY interleavings (`TurnCancel.tla`, `SubagentTree.tla`, `ScreenStamp.tla`) | Passing `.cfg` reaches 0 errors + every `models/mutants/*.cfg` fails on its `\* expect:` invariant |
| **5. Surgical `#[cfg(kani)]` + `libFuzzer` + Crash Fakes** | Bit-precise chunk-split homomorphism (`feed(a++b) == feed(b) ∘ feed(a)`) on SSE/JSON-delta framers, UTF-8/bidi sanitizer safety, and `MemJournal` power-loss cut recovery | Bounded Kani proofs + `fuzz/{sse,json_delta,markdown,journal}` + zero crash double-execution |
| **6. Look-Plates (`FrameAuditor` + `VtLineSim`) & `tests/basis.rs`** | Visual/accessibility laws (`INV-GRID/KEYCAP/ALIGN/CONTRAST/ACCENT/NO-COLOR` across 4 palettes × 6 widths), incremental ANSI scroll/diff equivalence, and `24/24` (`T01–T24`) $k \le 3$ basis irredundancy | Zero unmapped `!#rrggbb`, 0 ghost glyphs, `24/24` PASS + 100% Tier-1 irredundancy |

---

## Permanent Non-Goals

- **NO epistemic KB, ontology, run-plan, or gate database:** Epistemic judgments, witness pins, `tally box` containment, and `tally seal` commit verification belong exclusively to **[`tally`](https://github.com/writfold-dev/tally)**.
- **NO embedded Starlark / Monty / JS / Lua scripting or plugin VM:** Multi-file structural edits use **`kerf`** (concrete-syntax splice) and `exec` inside `tally box`.
- **NO built-in modal editor, custom diff pager, or SQL analytics DSL:** Those belong to **`strop`**, **`collet` (`seam`, `stride`, `reel`, `gauge`)**, and **`duckdb`** over `haft --jsonl`.
- **NO Tauten ratchets or god-objects:** Zero `tauten-*-ratchet.toml` files; state stays factored into five small orthogonal components (`<= 16` fields, `<= 24` methods per struct).

---

## Documentation

- [AGENTS.md](AGENTS.md) — Iron Laws, 6-crate ring budgets (`~23,500` SLOC), zero-ratchet Tauten v2.11 rules, and 6-verifier gate discipline.
- [Visual Design & Look-Plate Reference](docs/design/README.md) — Curated Swiss Grid design language, Obsidian Graphite & Cotton Paper palettes, syntax tones, and deterministic SVG mock plates (`render.py`).
- [RFC Registry](docs/rfcs/README.md) — The 4 accepted clean-slate RFCs governing Haft 1.0.
- [The Living Model](docs/model/README.md) — Physical substrates, factored Mealy algebra, axioms (`M1–M3`, `H1–H7`), `T01–T24` completeness basis, visual laws, and verification boundaries.

## License

MIT — see [LICENSE](LICENSE).
