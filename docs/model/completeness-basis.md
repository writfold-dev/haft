# Executable Completeness Basis (`T01–T24` at $k \le 3$)

Following `world-first-modeling`, `haft` grounds feature admission mechanically in two declarative files—[`docs/basis/tools.toml`](../basis/tools.toml) and [`docs/basis/tasks.toml`](../basis/tasks.toml)—verified at compile/test time by a pure `effects = []` gate (`tests/basis.rs`).

---

## 1. Stage-Counting & Operational Closure Rules

- **Strict typed carriers:** Untyped catch-all carriers (`""`, `"None"`, `"Any"`, `"SchemaJSON"`) are rejected. Streaming JSONL (`StreamRec<T>`) is distinguished from array envelopes (which would require a `+1` `jq` unpacking stage).
- **Stage bound ($k \le 3$):** Every invoked process (including reshaping glue like `jq`, `awk`, `sed`) counts as `1` stage; zero-fork argument/TTY handoffs (`LendTty`, `xargs -r`, `__collet_edit_loc`) count as `0` extra stages.
- **Closure filters (Collet C1–C5):** Valid BFS edges must satisfy `!scrapes_structured_prose` (**C1**), `!requires_retype` (**C2**), and `!violates_c4` (**C4**), with `< 2 ms` p99 echo (**C3**) and Reified Effects / `#[tauten::persisted]` schemas (**C5**).

---

## 2. The Seven Owned Tier-1 Instrument Families & Irredundancy Proof

`tests/basis.rs` deletes each owned `tier = "tier1"` family one at a time and asserts that $\ge 1$ task in `T01–T24` fails BFS reachability within $k \le 3$:

| Owned Tier-1 Family | Physical Responsibility | Tasks Broken When Removed ($\ge 1$ Required) |
| :--- | :--- | :--- |
| **`haft_turn`** | Pure-Mealy streaming turn, Construct-Close Markdown, frame-stamped consent, gutter-free copy, steer/cancel | `T01, T02, T03, T04, T05, T12, T13, T14, T15, T20, T21` |
| **`haft_composer`** | Folded `PasteChip` table, `@path:L1-L2` slice picker, PNG/JPEG/WebP image attachment | `T03, T04` |
| **`haft_model`** | Live 4-wire provider & `/effort` switcher stripping foreign `ProviderSig` bytes | `T06` |
| **`haft_dag`** | Append-only Transcript DAG `rewind`/`fork`/`resume` (`/tree`) & lossless `Cut(κ)` projector | `T08, T09, T10` |
| **`haft_fleet`** | Scoped parallel subagent tree, attenuated fuel, FIFO mailboxes, monotonic fleet strip, `AgentInspector` | `T11` |
| **`haft_handoff`** | Zero-retyping `/dev/tty` `LendTty` & structured `ColletLoc` / `UnifiedPatch` emitters (`strop`, `seam`, `tally seal`) | `T16, T17, T18, T19` |
| **`haft_jsonl`** | Schema-locked `#[tauten::persisted]` `StreamRec<T>` headless & inspection streams (`run`, `sessions`, `show`, `usage`) | `T07, T09, T22, T23` |

---

## 3. The 24 Daily Coding-Agent Workflows (`T01–T24`)

| ID | Workflow | Typed Morphism Path (`start -> goal`) | $k$ | Witness Chain |
| :--- | :--- | :--- | ---: | :--- |
| **`T01`** | Stream multi-block markdown + code + table while scrolled up with zero reflow jitter | `PromptInput -> StableViewport` | 1 | `haft.interactive_turn` |
| **`T02`** | Queue mid-turn steer or `Esc` / `TakeBack` abort without HTTP `400` wedge | `LiveSession -> SteeredOrAbortedSession` | 1 | `haft.steer_or_cancel` |
| **`T03`** | Paste 300-line log as foldable `paste 1 · log · 300 lines` chip, inspect/edit, send | `ClipboardBlob -> LiveSession` | 2 | `haft.fold_paste -> haft.session_turn` |
| **`T04`** | Attach `@shot.png` + `@src/view.rs:40-90` slice with SHA-256 image receipt | `MediaSource -> LiveSession` | 2 | `haft.attach_media -> haft.session_turn` |
| **`T05`** | Pipe last failed build output from Collet `reel` into a fresh turn | `PtySession -> LiveSession` | 2 | `reel.last_block -> haft.stdin_turn` |
| **`T06`** | Switch mid-session across OpenAI/Astra, Anthropic, Gemini & Chat with `/effort` and zero `400`s | `ModelSwitchReq -> SwitchedProviderSession` | 1 | `haft.switch_model` |
| **`T07`** | Inspect provider-reported prompt-cache hits & `5H`/`WK` quota windows as JSONL | `UsageQuery -> StreamRec<UsageLedger>` | 1 | `haft.usage_jsonl` |
| **`T08`** | Rewind 2 failed turns and fork while preserving abandoned branch in `/tree` | `BranchCursor -> BranchedSession` | 1 | `haft.branch_tree` |
| **`T09`** | Fuzzy-pick an earlier session branch via `stride pick` (zero `jq`) and resume | `SessionQuery -> LiveSession` | 3 | `haft.sessions_jsonl -> stride.pick_session -> haft.resume_selected` |
| **`T10`** | Compact 180k-token session re-anchoring `tally packet` & keeping pre-cut blocks in `Ctrl+O` | `WorktreeRef -> CompactedSession` | 2 | `tally.packet -> haft.compact_cut` |
| **`T11`** | Fan out 3 read-only + 1 writer subagents, monitor monotonic columns, open `AgentInspector` | `FleetBrief -> MonitoredFleetSession` | 1 | `haft.delegate_fleet` |
| **`T12`** | Approve/deny high-blast-radius command in frame-stamped anti-typeahead box | `ToolIntent -> JudgedExecution` | 1 | `haft.consent_turn` |
| **`T13`** | Run interactive `haft` session inside `tally box` (`bwrap` RO `.git`/`.tally`) | `PromptInput -> ContainedSession` | 2 | `haft.session_turn -> tally.box_wrap` |
| **`T14`** | Cold-start session hydrated with `< 8 KiB` `tally packet` | `WorktreeRef -> LiveSession` | 2 | `tally.packet -> haft.packet_turn` |
| **`T15`** | Pre-tool edit impact & witness drift check via `< 15 ms` external `tally hook` | `PromptInput -> HookVerdict` | 2 | `haft.pre_tool_intent -> tally.hook_guard` |
| **`T16`** | Seal contained candidate session onto host Git branch via `tally seal` | `ContainedSession -> SealedCommit` | 2 | `haft.contained_diff -> tally.seal` |
| **`T17`** | Jump from tool receipt or `@path:line` straight into `strop` at `(path, line, col)` | `LiveSession -> EditorSession` | 2 | `haft.emit_loc -> strop.open_loc` |
| **`T18`** | Open turn/candidate diff in Collet `seam`, stage hunks, or jump to `strop` | `LiveSession -> EditorSession` | 3 | `haft.emit_diff -> seam.locate_nul -> strop.open_nul_loc` |
| **`T19`** | Multi-file AST refactor via `kerf` inside agent turn and review diff in `seam` | `SpliceSpec -> ReviewedHunks` | 3 | `kerf.splice_ast -> haft.patch_in_turn -> seam.review_patch` |
| **`T20`** | Run tests/linters inside pinned hermetic `gripsack` environment (`grip run`) | `EnvCmd -> LiveSession` | 2 | `grip.run_env -> haft.env_turn` |
| **`T21`** | Copy 60-line wrapped Rust block with zero `│` gutters or hard-wrap breaks | `LiveSession -> CleanSourceText` | 1 | `haft.copy_selection` |
| **`T22`** | Deterministic headless batch run (`haft run --jsonl`) piped to CI/scripts | `BatchPrompt -> StreamRec<TurnEvent>` | 1 | `haft.run_jsonl` |
| **`T23`** | Cross-session SQL analytics over `haft usage --jsonl` via `duckdb` | `UsageQuery -> AnalyticsTable` | 2 | `haft.usage_jsonl -> duckdb.sql_usage` |
| **`T24`** | Inspect live tool/subagent process cgroups & memory in Collet `gauge` | `ProcQuery -> StreamRec<Proc>` | 1 | `gauge.tree_jsonl` |
