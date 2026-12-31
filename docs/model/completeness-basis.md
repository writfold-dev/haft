# Executable Completeness Basis (`T01–T26` at $k \le 3$)

Following `world-first-modeling`, `haft` grounds feature admission mechanically in two declarative files—[`docs/basis/tools.toml`](../basis/tools.toml) and [`docs/basis/tasks.toml`](../basis/tasks.toml)—verified today by [`scripts/check_basis.py`](../../scripts/check_basis.py) and in M1+ by a pure `effects = []` gate (`tests/basis.rs`).

---

## 1. Stage-Counting, Carrier Tightness & Calibrated Operational Closures

- **Tight, reusable typed carriers (`37` shared carriers across `43` operators & `26` tasks):** Untyped catch-all carriers (`""`, `"None"`, `"Any"`, `"SchemaJSON"`) and duplicate `(start_carrier, goal_carrier)` task pairs are rejected. Hub carriers (`ActiveSession` across 15 tasks, `PromptText` across 6, `StateStore` across 5, `RepoWorktree` across 4, `SessionRef` across 3) eliminate 1-to-1 bespoke carrier inflation. Streaming JSONL (`StreamRec<T>`) is distinguished from array envelopes (which would require a `+1` `jq` unpacking stage).
- **Stage bound ($k \le 3$):** Every invoked process (including reshaping glue like `jq`, `awk`, `sed`) counts as `1` stage; zero-fork argument/TTY handoffs (`LendTty`, `xargs -r`, `__collet_edit_loc`) count as `0` extra stages. Zero catalogue tasks are solvable by borrowed tools alone without `haft`.
- **Calibrated closure filters (Collet C1–C5):** Valid BFS edges must satisfy `!scrapes_structured_prose` (**C1**), `!requires_retype` (**C2**), and `!violates_c4` (**C4**), paired with `< 2 ms` p99 echo (**C3**) and Reified Effects / `#[tauten::persisted]` schemas (**C5**). Three planted `tier = "negative_control"` tools (`ansi_prose_scraper`, `manual_path_retyper`, `mutating_inspector`) verify that disabling C1, C2, or C4 immediately alters shortest-path BFS and fails calibration.

---

## 2. Seven Owned Tier-1 Families (`7/7`) & Individual Operator Irredundancy (`27/27`)

`scripts/check_basis.py` and `tests/basis.rs` verify **both** that deleting any owned `tier = "tier1"` family breaks $\ge 1$ task **and** that deleting **any single owned `haft.*` operator (`27/27`)** breaks $\ge 1$ task in `T01–T26`:

| Owned Tier-1 Family | Owned Operators (`27` Total) | Tasks Broken When Removed ($\ge 1$ Required) |
| :--- | :--- | :--- |
| **`haft_turn`** (`9`) | `interactive_turn`, `stdin_turn`, `hydrate_packet`, `sandboxed_turn`, `pre_tool_intent`, `consent_turn`, `exec_cmd`, `copy_selection`, `steer_or_cancel` | `T01, T02, T03, T04, T05, T12, T13, T14, T15, T16, T20, T21` (`12` tasks) |
| **`haft_composer`** (`2`) | `fold_paste`, `attach_media` | `T03, T04` (`2` tasks) |
| **`haft_model`** (`3`) | `switch_model`, `login_verify`, `logout_revoke` | `T06, T25` (`2` tasks) |
| **`haft_dag`** (`3`) | `branch_tree`, `resume_session`, `compact_cut` | `T08, T09, T10` (`3` tasks) |
| **`haft_fleet`** (`1`) | `delegate_fleet` | `T11` (`1` task) |
| **`haft_handoff`** (`3`) | `locs`, `emit_diff`, `plan_splice` | `T17, T18, T19` (`3` tasks) |
| **`haft_jsonl`** (`6`) | `run_jsonl`, `sessions_jsonl`, `show_jsonl`, `usage_jsonl`, `doctor_jsonl`, `gc_jsonl` | `T07, T09, T22, T23, T24, T26` (`6` tasks) |

Milestone activation advances monotonically: **`0/26` (baseline) $\to$ `9/26` (`M3`) $\to$ `14/26` (`M4`) $\to$ `26/26` (`M5`)**.

---

## 3. The 26 Daily Coding-Agent Workflows (`T01–T26`)

| ID | Workflow | Typed Morphism Path (`start -> goal`) | $k$ | Witness Chain |
| :--- | :--- | :--- | ---: | :--- |
| **`T01`** | Stream multi-block `CC-MD` Markdown + code + table while scrolled up with zero upward reflow | `PromptText -> ActiveSession` | 1 | `haft.interactive_turn` |
| **`T02`** | Queue mid-turn steer or `Esc` / `TakeBack` abort (`StopReason::Cancelled`) without HTTP `400` wedge | `ActiveSession -> SteeredOrAbortedTurn` | 1 | `haft.steer_or_cancel` |
| **`T03`** | Paste 300-line log as foldable `PasteChip`, inspect/edit inline, and send into a live turn | `ClipboardBlob -> ActiveSession` | 2 | `haft.fold_paste -> haft.interactive_turn` |
| **`T04`** | Attach `@shot.png` + `@src/view.rs:40-90` slice with SHA-256 image digest receipt | `MediaAttachment -> ActiveSession` | 2 | `haft.attach_media -> haft.interactive_turn` |
| **`T05`** | Pipe last failed build output from Collet `reel` into a fresh turn (`--stdin-attachment`) | `PtySession -> ActiveSession` | 2 | `reel.last_block -> haft.stdin_turn` |
| **`T06`** | Switch mid-session across OpenAI/Astra, Anthropic, Gemini & Kimi/Z.ai Chat isolating `(provider_id, wire_kind)` | `ActiveSession -> SwitchedModelSession` | 1 | `haft.switch_model` |
| **`T07`** | Inspect provider-reported prompt-cache hits & `5H`/`WK` quota windows as JSONL | `StateStore -> StreamRec<UsageLedger>` | 1 | `haft.usage_jsonl` |
| **`T08`** | Rewind or fork from a turn-boundary node via `Alt+T` / `/tree` keeping all branch heads reachable | `ActiveSession -> BranchedSession` | 1 | `haft.branch_tree` |
| **`T09`** | Fuzzy-pick an earlier session branch via `stride pick` (zero `jq`) and resume at its exact leaf | `StateStore -> ActiveSession` | 3 | `haft.sessions_jsonl -> stride.pick_session -> haft.resume_session` |
| **`T10`** | Compact an oversized session standalone via `Cut(κ)` (optional `tally` enrichment) keeping pre-cut blocks in `Ctrl+O` | `ActiveSession -> CompactedSession` | 1 | `haft.compact_cut` |
| **`T11`** | Fan out parallel subagents with reserve-at-spawn / refund-at-settle fuel, monitor strip, open `AgentInspector` | `ActiveSession -> FleetSession` | 1 | `haft.delegate_fleet` |
| **`T12`** | Evaluate high-risk tool intent and approve/deny in `t_last_empty >= t_gave + δ` frame-stamped box | `PromptText -> ConsentedExecution` | 2 | `haft.pre_tool_intent -> haft.consent_turn` |
| **`T13`** | Enter `tally box` (`bwrap` RO `.git`/`.tally` + PID namespace) and run contained `haft` session inside it | `RepoWorktree -> SandboxedCandidate` | 2 | `tally.box_enter -> haft.sandboxed_turn` |
| **`T14`** | Cold-start interactive `haft` session hydrated with `< 8 KiB` `tally packet` | `RepoWorktree -> ActiveSession` | 2 | `tally.packet -> haft.hydrate_packet` |
| **`T15`** | Pre-tool edit impact & witness drift check via `< 15 ms` external `tally hook` JSONL seam | `PromptText -> HookVerdict` | 2 | `haft.pre_tool_intent -> tally.hook_guard` |
| **`T16`** | Run contained `haft` session inside `tally box` and promote verified candidate onto host branch via `tally seal` | `RepoWorktree -> SealedCommit` | 3 | `tally.box_enter -> haft.sandboxed_turn -> tally.seal` |
| **`T17`** | Emit structured `collet.loc.v1` citations/diagnostics via `haft locs` (or `LendTty`) and open `strop` at `(path, line, col)` | `SessionRef -> EditorAtLoc` | 2 | `haft.locs -> strop.open_loc` |
| **`T18`** | Open live session candidate `UnifiedPatch` in Collet `seam` (`/seam`) and jump from diff hunk into `strop` | `ActiveSession -> EditorAtLoc` | 3 | `haft.emit_diff -> seam.locate_nul -> strop.open_loc` |
| **`T19`** | Plan multi-file AST refactor in `haft`, execute concrete-syntax splice via `kerf`, and stage hunks in `seam` | `RepoWorktree -> StagedHunks` | 3 | `haft.plan_splice -> kerf.splice_ast -> seam.review_patch` |
| **`T20`** | Dispatch project test/linter command from a `haft` tool call into a hermetic `gripsack` environment (`grip run`) | `ActiveSession -> PipeBlob` | 2 | `haft.exec_cmd -> grip.run_env` |
| **`T21`** | Copy 60-line wrapped Rust block by slicing immutable `Block.source` bytes directly to clipboard | `ActiveSession -> ClipboardBlob` | 1 | `haft.copy_selection` |
| **`T22`** | Deterministic headless batch run (`haft run --jsonl`) streaming turn/tool events to CI/scripts | `PromptText -> StreamRec<TurnEvent>` | 1 | `haft.run_jsonl` |
| **`T23`** | Cross-session SQL analytics over `haft usage --jsonl` via `duckdb` | `StateStore -> AnalyticsTable` | 2 | `haft.usage_jsonl -> duckdb.sql_usage` |
| **`T24`** | Stream immutable transcript blocks of a saved session via `haft show --jsonl` into `stride pick` (zero `jq`) | `SessionRef -> SelectedRec<TranscriptBlock>` | 2 | `haft.show_jsonl -> stride.pick_block` |
| **`T25`** | Verify and store `0600` OAuth PKCE / `--api-key-stdin` credentials (`haft login`) and revoke cleanly (`haft logout`) | `StateStore -> RevokedAuthStore` | 2 | `haft.login_verify -> haft.logout_revoke` |
| **`T26`** | Audit `/dev/tty`, `0600` auth store & peers (`haft doctor --jsonl`), then reclaim unreferenced blobs (`haft gc --jsonl`) | `StateStore -> StreamRec<GcReceipt>` | 2 | `haft.doctor_jsonl -> haft.gc_jsonl` |
