# RFC 3: Append-Only Transcript DAG, Intent Journal v1, 4 Provider Wires, Tool/Subagent Runtime & External `tally` Seam

- **Status:** Accepted
- **Date:** 2026-12-31
- **Owner:** Tarek Nawara
- **Axioms:** `M1`, `M2`, `H3–H5`, `H7`
- **Basis Tasks:** `T02`, `T05–T11`, `T13–T16`, `T19`, `T20`, `T22–T24`

---

## 1. Scope Across Rings 1, 2 & 3

This RFC defines the wire schemas, pure engine drivers, and narrow capability adapters connecting Ring 0 (`haft-kernel`) to the physical world:
- **Ring 1 (`crates/haft-proto`, `~2,800` prod SLOC, `effects = []`):** Closed validated newtypes, `#[tauten::persisted]` Contract-v1 Journal entries, canonical `ModelItem` / `TurnNode` / `UsageLedger` IR, 4-primitive tool schemas (`read`, `patch`, `exec`, `agent`), `--jsonl` / `collet.loc.v1` machine records, and external `tally` JSONL hook/packet DTOs.
- **Ring 2 (`crates/haft-engine`, `~5,600` prod SLOC, `effects = []`):** Narrow port traits + deterministic/crash-exploring fakes, 4 canonical provider wire codecs (`openai_responses`, `anthropic_messages`, `gemini_stream`, `openai_chat`), retry/cooldown admission, subagent tree & FIFO mailbox coordinator, and the single-owner event-loop driver (`pump` + `due`).
- **Ring 3 (`crates/haft-host`, `~6,200` prod SLOC, narrow `tauten::cap` slices; `host_pure` = `[]`):** `tokio` + `tokio-rustls` HTTPS/1.1 SSE client, `0600` OAuth PKCE / API-key credential store, `fsync` `FileJournal` + lock-free `StreamReader` + SHA-256 blob store, dedicated-PGID subprocess runner, and `< 15 ms` external `tally` CLI/hook invoker.

---

## 2. Single-Stored Contract-v1 Journal & Content-Addressed Blob Store (`Axioms H3, H5`)

### 2.1 Storage Layout (`$XDG_STATE_HOME/haft/`)
- `sessions/<session_id>.jsonl`: Append-only newline-delimited JSONL DAG journal (`0600` permissions).
- `blobs/sha256/<ab>/<sha256>`: Immutable content-addressed blobs for tool outputs `> 4 KiB`, large folded pastes, and attached PNG/JPEG/WebP pictures (`chunks_digest` deduplication ensures identical outputs are stored once).
- `auth/credentials.json`: `0600` private credential store under `$XDG_CONFIG_HOME/haft/` (or `$XDG_STATE_HOME/haft/auth/`), written exclusively via temp-file + `fsync` + atomic `rename`.

### 2.2 Contract-v1 Journal Record Invariants (`#[tauten::persisted]`)
Every JSONL line in `sessions/<session_id>.jsonl` carries:
```rust
#[tauten::persisted]
pub struct JournalRecord {
    pub contract: u8,         // Always 1 (independent of binary crate version)
    pub seq: u64,             // Strictly consecutive 1, 2, 3, ... (gap = E0302)
    pub at_epoch_ms: u64,     // Archival display ONLY; ignored by engine replay (AH3)
    pub node_id: NodeId,
    pub parent_id: Option<NodeId>,
    pub entry: JournalEntry,
}
```
where `JournalEntry` is closed over:
1. `SessionOpen { worktree, git_head, model, mode, tally_present: bool }`
2. `UserPrompt { text, attachments: Vec<AttachmentReceipt>, steer_from: Option<u64> }`
3. `ModelTurn { provider, wire, model, effort, items: Vec<ModelItem>, stop: StopReason, usage: TurnUsage }`
4. `ToolIntent { call_id, tool: ToolKind, spec_sha256, consult: ConsultReceipt }` — **must be `fsync`ed via `#[tauten::must_finish] JournalIntent` before spawning any side effect!**
5. `ToolOutcome { call_id, status: OutcomeStatus, duration_ms: u64, inline_preview: String, blob_sha256: Option<Sha256>, failure_class: Option<FailureClass> }`
   - Closed 12-value `FailureClass`: `NonZeroExit | Timeout | Interrupted | HookRefused | OperatorDenied | PathNotFound | PatchConflict | SandboxDenied | BinaryOrOversize | SpawnFailed | IoError | ProtocolError`.
6. `ToolUncertain { call_id, reconciled_at_seq: u64 }` — appended on `resume` whenever an open `ToolIntent` has no matching `ToolOutcome` (e.g. after `SIGKILL` or power loss). **Never re-executed automatically (`Axiom H5`).**
7. `BranchCursor { kind: BranchOp, target_node: NodeId }` (`Rewind | Fork`)
8. `CompactionCut { cut_ancestor: NodeId, dropped_items: u32, summary: String, tally_packet_sha256: Option<Sha256> }`
9. `SubagentEvent { child_id: AgentId, kind: SubagentRecordKind }`

### 2.3 Torn-Tail Reconciliation & Lock-Free `StreamReader` (`Past -> Live -> Follow`)
- On `resume`, if the final line lacks a trailing `\n` or fails JSON parsing due to power loss during writeback (`AH1`), `FileJournal::reconcile` truncates only the torn final partial line, appends `ToolUncertain` for any unclosed `ToolIntent`, and surfaces `! N uncertain calls` in `Tone::Warn` on the statusline and opening receipt.
- External readers (`haft show --follow --jsonl`, subagent inspectors) use a lock-free 3-phase `StreamReader` (`Past` committed prefix $\to$ `Live` catch-up $\to$ `inotify`/poll `Follow`) requiring zero write locks against the active session.

---

## 3. Canonical `ModelItem` IR & Four Frontier Provider Wire Codecs (`Axiom H4`)

### 3.1 The Four First-Class Wire Codecs (`haft_engine::providers`)

| Wire ID | Upstream Dialect & Auth Modes | Reasoning / Thought Replay Token | Prompt-Cache & Quota Telemetry Extracted |
| :--- | :--- | :--- | :--- |
| **`openai_responses`** | OpenAI `/v1/responses` (API key **and** ChatGPT/Astra OAuth PKCE browser sign-in) | `reasoning` item `summary` + `encrypted_content` (`ProviderSig::Responses`) | `input_tokens_details.cached_tokens`, `output_tokens_details.reasoning_tokens`, rate-limit headers & ChatGPT `5H` / `WK` remaining quota windows |
| **`anthropic_messages`** | Anthropic `/v1/messages` (API key, SSE `message_start`..`content_block_delta`..`message_delta`) | `thinking` block + cryptographic `signature` (`ProviderSig::Anthropic`) | Automatic ephemeral cache-control breakpoints on system/prefix/cut boundary; `cache_creation_input_tokens`, `cache_read_input_tokens`, `anthropic-ratelimit-*` windows |
| **`gemini_stream`** | Google Gemini `streamGenerateContent?alt=sse` (API key / Vertex-compatible endpoint) | `thought: true` part + `thoughtSignature` (`ProviderSig::Gemini`) | `usageMetadata.{promptTokenCount, candidatesTokenCount, thoughtsTokenCount, cachedContentTokenCount}` |
| **`openai_chat`** | OpenAI `/v1/chat/completions` & compatible providers (Kimi Code, Z.ai GLM, local vLLM/llama.cpp) | `reasoning_content` delta (when emitted) | `prompt_tokens_details.cached_tokens`, `x-ratelimit-*` / provider window headers |

### 3.2 Cross-Provider Switch Invariant & Honest Accounting
- Every response lifts into canonical `Vec<ModelItem>` + `TurnUsage { input: Metric, output: Metric, reasoning: Metric, cache_read: Metric, cache_write: Metric, quota_windows: Vec<QuotaWindow> }` where `Metric ::= Reported(u64) | Unknown`.
- When switching `/model` mid-session (e.g. from `gpt-6.3-astra` on `openai_responses` to `claude-opus-4-6` on `anthropic_messages` or `gemini-3.1-pro` on `gemini_stream`), `haft_kernel::transcript::project_ctx` strips every `ProviderSig` whose `wire_kind != target_wire` while keeping the human-readable thought summary/text and complete `Call -> Result` tool history intact—eliminating cross-provider signature `HTTP 400` errors (`T06`).
- Transient `429` / `529` / `503` responses pass through pure kernel retry/cooldown calculation (respecting `Retry-After` headers) and display honest status without corrupting the transcript.

---

## 4. Minimal 4-Primitive Toolset & Subagent Runtime (`Axiom H5`)

`haft` exposes **four** closed, high-leverage tools to the model (`crates/haft-proto/src/tools.rs`):

1. **`read` (`{ path, start_line?, end_line? }`):**
   - Reads UTF-8 text slices (default cap `2,000` lines / `256 KiB` with `partial · L1-L2000 · K lines left` coverage receipt) or directory listings, **or** attaches validated `PNG | JPEG | WebP` images (`<= 5 MiB`, recording pixel dimensions + SHA-256 digest receipt `picture · PNG W×H · KiB · sha256`, stripping automatically with a `◆` host notice if a subsequent model lacks vision capability).
2. **`patch` (`{ path, edits: [{ old, new }] }` or unified hunk splice):**
   - Atomic exact-match replacement (`temp + fsync + rename`), rejecting ambiguous or drifted context (`PatchConflict`) with exact line-numbered `+`/`-` diff receipts. (For multi-file AST refactoring, the model invokes `kerf` via `exec` inside `tally box`, `T19`.)
3. **`exec` (`{ command, cwd?, timeout_ms?, background?, wake? }`):**
   - Spawns `/bin/bash -lc` in a dedicated process group (`setpgid(0, 0)`) wrapped in `#[tauten::must_finish] ChildGroupHandle`.
   - Streams non-blocking stdout/stderr pipes into the open block's 4-row tail while spooling full output to the SHA-256 blob store (`Ctrl+O` views all lines).
   - On `Esc` or timeout, `ChildGroupHandle::abort` sends `SIGTERM` followed after grace window by `SIGKILL` to `-pgid` (`AH2`), preventing zombie grandchildren (`A8`).
   - Background tasks (`background: true`) appear in the statusline fleet/task strip; `wake: true` tasks wake an idle agent on completion (bounded to at most 3 autonomous wakes per operator prompt, pausing if a key arrived within 60s).
4. **`agent` (`{ action: "spawn" | "mail" | "wait" | "stop", name?, model?, effort?, mode?, prompt? }`):**
   - Spawns scoped child `AgentTurn` instances inside the same engine with attenuated `FuelBudget` (`fuel(child) <= remaining_fuel(parent)`) and tool permissions (`read_only` research children cannot call `patch` or mutating `exec`).
   - Parent and operator (`m` in fleet list) send asynchronous messages into the child's FIFO mailbox, delivered deterministically at the child's next provider request boundary (`SubagentTree.tla`).

---

## 5. Structured Tokio + `tokio-rustls` Edge Shell (`crates/haft-host`)

Rings 0, 1, 2, and 4 are **100% synchronous and `tokio`-free**. Only Ring 3 (`haft-host`) and Edge (`haft`) use `tokio`:
- **Zero `tokio::select!` macros:** Compile `tokio` with `macros` feature disabled (`rt`, `net`, `process`, `time`, `sync`, `io-util` only), eliminating `select!` cancellation-safety bugs and macro expansion bloat.
- **Supervised `JoinSet` (`TAU-A020`):** Every background SSE stream reader, child pipe drainer, and hook waiter runs inside a `tokio::task::JoinSet` with a `Cancels` token map (`BTreeMap<ReqId, CancellationToken>`). Pressing `Esc` fires `Cancels::notify(req_id)`, dropping the in-flight `tokio-rustls` TCP/SSE socket in `< 1 ms`.
- **Static `musl` footprint:** `rustls` + `webpki-roots` only (`openssl` banned in `tauten.v2.toml`).

---

## 6. Clean External `tally` Seam (`Axiom H7`, Zero Crate Coupling)

`haft` **never** links any `tally-*` crate or opens `.tally/` SQLite databases (`rusqlite` is banned in `tauten.v2.toml` `[dependencies_policy].deny`). When `.tally/` exists in an ancestor of the worktree:

1. **Start & Pre-Compaction Handover (`T10`, `T14`):** At session start and immediately before `/compact` appends `Cut(κ)`, `haft-host` invokes `tally packet --jsonl --budget 8192` (timeout `2 s`). If `tally` returns a packet, `haft` records `◆ Packet(tally)` as a `HostNote` and embeds it in `Cut(κ).tally_packet` so active decisions, negative findings, and owed gates survive compaction without rot.
2. **Fast `< 15 ms` Boundary Hooks (`T15`):** Before dispatching `patch`/`exec` (`PreToolUse`), after completion (`PostToolUse`), on child completion (`SubagentStop`), and on turn settle (`Stop`), `HookPort` invokes `tally hook <event> --jsonl` over stdin/stdout pipes.
   - `Allow` prints nothing (*"a pass prints nothing"*).
   - `Deny { rule_id, owed, source, next }` aborts dispatch without prompting the operator (*"a rule's deny is never a box"*) and renders the standard 4-part refusal block (`✗`, `owes`, `rule`, `next:`).
3. **OS Containment & Commit Sealing (`T13`, `T16`):** `tally box --allow-agent-net -- haft` runs the entire harness inside `bwrap` RO-`.git` / RO-`.tally` containment transparently (`haft` detects `[sandbox] external = "tally-box"` and surfaces it cleanly in `/status`), and `/seal` hands off to `tally seal` on the host.
