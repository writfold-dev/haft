# RFC 3: Append-Only Transcript DAG, `flock`/CRC32C Journal v1, 4 Provider Wires, Tool/Subagent Runtime & External `tally` Seam

- **Status:** Accepted (Clean-Slate 1.0 Baseline — Pre-M1 Bootstrap)
- **Date:** 2026-12-31
- **Owner:** Tarek Nawara
- **Axioms:** `M1`, `M2`, `H3–H5`, `H7`
- **Basis Tasks:** `T02`, `T05–T11`, `T13–T16`, `T19`, `T20`, `T22–T26`

---

## 1. Scope Across Rings 1, 2 & 3

This RFC defines the persisted schemas, pure engine drivers, and narrow capability adapters connecting Ring 0 (`haft-kernel`) to the physical world (advisory scale bands; modularity enforced by Tauten per-function complexity & nesting rules):
- **Ring 1 (`crates/haft-proto`, `~2.5k–3.5k` prod SLOC advisory band, `effects = []`):** Closed validated newtypes (`SessionId`, `NodeId`, `AgentId`, `CallId`, `ConsultToken`, `ProviderId`, `Loc`), `#[tauten::persisted]` CRC32C/length-framed Contract-v1 Journal entries, canonical `ModelItem` / `TurnNode` / `UsageLedger` IR, closed `Event` & `Effect` sums, 4-primitive tool schemas (`read`, `patch`, `exec`, `agent`), `--jsonl` / `collet.loc.v1` machine records, and external `tally` JSONL hook/packet DTOs.
- **Ring 2 (`crates/haft-engine`, `~4.5k–6.5k` prod SLOC advisory band, `effects = []`):** Narrow port traits + deterministic/crash-exploring fakes, 4 canonical provider wire codecs (`openai_responses`, `anthropic_messages`, `gemini_stream`, `openai_chat`), standalone `/compact` summary driver, subagent tree & FIFO mailbox coordinator, and the 4-stage `step` + `due` driver obeying the Lifting Contract (RFC 1 §3.3).
- **Ring 3 (`crates/haft-host`, `~5.0k–6.5k` prod SLOC advisory band, narrow `tauten::cap` slices; `host_pure` = `[]`):** `tokio` + `tokio-rustls` HTTPS/1.1 SSE client, `0600` OAuth PKCE / API-key credential store, `flock`-locked CRC32C + blob-before-reference `fsync` `FileJournal` + lock-free `StreamReader`, `setpgid` + `PR_SET_PDEATHSIG(SIGKILL)` subprocess runner, and `< 15 ms` external `tally` CLI/hook invoker.

---

## 2. Single-Writer `flock` + CRC32C Journal v1, Blob-Before-Reference & Replay Law (`Axioms H3, H5`, `AH1`)

### 2.1 Storage Layout & Single-Writer Lock (`$XDG_STATE_HOME/haft/`)
- `sessions/<session_id>.jsonl`: Append-only CRC32C/length-framed JSONL DAG journal (`0600` permissions).
- `sessions/<session_id>.lock`: Advisory exclusive writer lock (`flock(fd, LOCK_EX | LOCK_NB)`, wrapped in `#[tauten::must_finish] SessionFlock`). A second mutating process (`haft resume --last`) fails fast with `Diagnostic` `E0301` (`SessionLockedByPid`) instead of corrupting `seq`, while read-only observers (`haft show`, `haft sessions`, `haft usage`, `haft locs`) never acquire locks.
- `blobs/sha256/<ab>/<sha256>`: Immutable content-addressed blobs (`0600`) for tool outputs `> 4 KiB`, large folded pastes, and attached PNG/JPEG/WebP pictures. **Blob-before-reference ordering (`AH1`):** every blob is written to `blobs/tmp/<uuid>`, `fsync`ed, atomically `rename`d to `blobs/sha256/<ab>/<sha256>`, and parent-dir `fsync`ed **strictly before** appending any `JournalRecord` referencing `blob_sha256`. `haft gc` acquires a GC lock and skips blobs within an active creation grace window or referenced by any session journal.
- `auth/credentials.json`: `0600` private credential store written exclusively via temp-file + `fsync` + atomic `rename`.

### 2.2 Contract-v1 Framed Journal Records (`#[tauten::persisted]`)
Every JSONL line in `sessions/<session_id>.jsonl` carries explicit framing and multi-agent stream ownership:
```rust
#[tauten::persisted]
pub struct JournalRecord {
    pub contract: u8,         // Always 1 (independent of binary crate version)
    pub seq: u64,             // Strictly consecutive 1, 2, 3, ... (gap = E0302)
    pub payload_len: u32,     // Canonical UTF-8 byte length of serialized entry
    pub crc32c: u32,          // CRC32C over (contract, seq, agent_id, node_id, parent_id, entry)
    pub at_epoch_ms: u64,     // Archival display ONLY; ignored by replay() (AH3)
    pub agent_id: AgentId,    // AgentId::MAIN for root DAG; child AgentId for subagent streams
    pub node_id: NodeId,
    pub parent_id: Option<NodeId>,
    pub entry: JournalEntry,
}
```
where `JournalEntry` is closed over:
1. `SessionOpen { worktree, git_head, provider_id, wire, model, effort, mode, tally_present: bool }`
2. `HostNote { kind: HostNoteKind, summary: String, blob_sha256: Option<Sha256> }` (`AGENTS.md` start receipt, `◆ Packet(tally)`, model capability notice)
3. `UserPrompt { text, attachments: Vec<AttachmentReceipt>, steer_from: Option<u64> }`
4. `ModelTurn { provider_id, wire, model, effort, items: Vec<ModelItem>, stop: StopReason, usage: TurnUsage }` (`StopReason` includes `Cancelled`, discarding any unclosed `Call` fragment)
5. `ToolIntent { call_id, tool: ToolKind, spec_sha256, consult: ConsultReceipt }` — **must be `fsync`ed via `#[tauten::must_finish] JournalIntent` before spawning any side effect!**
6. `ToolOutcome { call_id, status: OutcomeStatus, duration_ms: u64, inline_preview: String, blob_sha256: Option<Sha256>, failure_class: Option<FailureClass> }`
   - Closed 12-value `FailureClass`: `NonZeroExit | Timeout | Interrupted | HookRefused | OperatorDenied | PathNotFound | PatchConflict | SandboxDenied | BinaryOrOversize | SpawnFailed | IoError | ProtocolError`.
7. `ToolUncertain { call_id, reconciled_at_seq: u64 }` — appended on `resume` whenever an open `ToolIntent` has no matching `ToolOutcome` after `SIGKILL` or power loss. **Never re-executed automatically (`Axiom H5`).**
8. `BranchCursor { op: BranchOp, target_node: NodeId }` where `BranchOp ::= Rewind | Fork { branch_name: BranchName }` (`target_node` must satisfy `is_turn_boundary`).
9. `CompactionCut { cut_ancestor: NodeId, dropped_nodes: u32, summary: String, tally_packet_sha256: Option<Sha256> }` (`parent_id == Some(cut_ancestor)`, `is_turn_boundary(cut_ancestor)`).
10. `ConfigChange { model: Option<ModelSpec>, effort: Option<EffortSpec>, mode: Option<PermissionMode> }`
11. `SubagentEvent { child_id: AgentId, parent_call_id: CallId, kind: SubagentRecordKind }`

### 2.3 Deterministic `replay(journal)` Morphism, Torn-Tail Recovery & Lock-Free `StreamReader`
- **Exact `replay(records)` Mapping:**
  - `agent_id == AgentId::MAIN` records build root `TranscriptDag` (`SessionOpen` seeds root `v_0` and `heads["main"] = v_0`; `UserPrompt`, `HostNote`, and zero-call `ModelTurn` advance `active_head` at turn boundaries; calling `ModelTurn` opens pending batch slots `[c_1..c_m]` and advances `active_head` to `TurnNode::ToolBatch` once all $m$ `ToolOutcome | ToolUncertain` records close; `BranchCursor` applies `transcript::rewind` or `transcript::fork`; `CompactionCut` applies `transcript::append_cut`; `ConfigChange` updates `SessionConfig`).
  - `agent_id != AgentId::MAIN` and `SubagentEvent` records populate `dag.children[child_id]` (`ChildDag` anchored to `parent_call_id`).
  - **Central Replay Law:** At every resting turn boundary, `project_persistent(session_state) == replay(committed_journal)`.
- **Torn-Tail Reconciliation:** On `resume` (under `SessionFlock`), if the final bytes after the last `\n` lack a newline or fail `payload_len` / `crc32c` validation due to power loss (`AH1`), `FileJournal::reconcile` truncates only that torn final tail (any mid-file `crc32c` or `seq` mismatch aborts with `E0302`), appends `ToolUncertain` for every unclosed `ToolIntent` so `replay` lands cleanly on a turn boundary, and surfaces `! N uncertain calls` (`Tone::Warn`).
- **Lock-Free `StreamReader` (`Past -> Live -> Follow`):** Reads only `\n`-terminated, CRC32C-verified records (`Past` prefix $\to$ `Live` catch-up $\to$ `inotify`/poll `Follow`) with zero write locks.

---

## 3. Canonical `ModelItem` IR, `(provider_id, wire_kind)` Isolation & Standalone `/compact` (`Axioms H3, H4`)

### 3.1 The Four First-Class Wire Codecs (`haft_engine::providers`)

| Wire ID | Upstream Dialect & Distinct `ProviderId`s | Reasoning / Thought Replay Token | Prompt-Cache & Quota Telemetry Extracted |
| :--- | :--- | :--- | :--- |
| **`openai_responses`** | OpenAI `/v1/responses` (`provider_id = openai` API key **and** `chatgpt_plan` OAuth PKCE) | `reasoning` item `summary` + `encrypted_content` | `input_tokens_details.cached_tokens`, `output_tokens_details.reasoning_tokens`, rate-limit headers & ChatGPT `5H` / `WK` remaining quota windows |
| **`anthropic_messages`** | Anthropic `/v1/messages` (`provider_id = anthropic`) | `thinking` / `redacted_thinking` block + cryptographic `signature` | Automatic ephemeral cache-control breakpoints on system/prefix/`Cut(κ)` boundary; `cache_creation_input_tokens`, `cache_read_input_tokens`, `anthropic-ratelimit-*` windows |
| **`gemini_stream`** | Google Gemini `streamGenerateContent?alt=sse` (`provider_id = gemini` / `vertex_gemini`) | `thought: true` part + `thoughtSignature` (also echoed on paired `functionCall` parts) | `usageMetadata.{promptTokenCount, candidatesTokenCount, thoughtsTokenCount, cachedContentTokenCount}` |
| **`openai_chat`** | Multi-origin `/v1/chat/completions` (`provider_id = openai | kimi | zai | custom(<origin_sha256>)`) | `reasoning_content` delta (origin-specific) | `prompt_tokens_details.cached_tokens`, `x-ratelimit-*` / provider window headers |

### 3.2 Strict `(provider_id, wire_kind)` Signature Isolation & Unsigned `Thought { sig: None }` Rules
- **Tuple Equality Filter (`T14: provider_sig_isolated_iff`):** `haft_kernel::transcript::project_ctx` retains `ProviderSig` on `ModelItem::Thought` **if and only if** `(sig.provider_id, sig.wire_kind) == (target.provider_id, target.wire_kind)`. Switching between two `openai_chat` providers (e.g. `kimi` $\to$ `zai` or `openai` $\to$ local vLLM) or across distinct wires (`chatgpt_plan` $\to$ `anthropic` $\to$ `gemini`) strips foreign `ProviderSig` bytes to `sig: None` (`T06`).
- **Exact Per-Wire Handling of `Thought { summary, sig: None }` (Zero Unsigned-Thinking `HTTP 400`s):**
  - `anthropic_messages`: Never emits `"type": "thinking"` without a valid Anthropic `signature`; unsigned `Thought { sig: None }` items are omitted from wire `thinking` blocks (emitting minimal text `"[prior reasoning omitted across provider switch]"` **only** if an assistant turn would otherwise contain zero `Text` and zero `Call` blocks, preserving Anthropic's non-empty turn grammar in `AH5`).
  - `openai_responses`: Never emits stateless `reasoning` items without matching `encrypted_content`; omits `Thought { sig: None }` (with the same non-empty text fallback if the turn had no `Text`/`Call`).
  - `gemini_stream`: Never emits `thoughtSignature` from foreign targets; omits unsigned `Thought { sig: None }` `thought: true` parts (non-empty text fallback if turn had no other parts).
  - `openai_chat`: Never echoes `reasoning_content` across turns when `sig: None` (non-empty text fallback if turn had no `Text`/`Call`).
  - Locally, 100% of `Thought.summary` text remains permanently stored in the journal and viewable in the transcript and `Ctrl+O`.
- **Honest Accounting & Cooldowns:** `TurnUsage` records `Metric ::= Reported(u64) | Unknown` (`T15`). Transient `429` / `529` / `503` responses update `FleetTurnMachine.cooldowns[provider_id]` via `haft_kernel::policy::cooldown` (honoring `Retry-After` headers).

### 3.3 Standalone Context Compaction Driver (`/compact`, `T10`)
- `/compact` (or hitting `SessionConfig.cut_threshold_bps`, default `7,000` bps = `70%` of context window at turn rest) runs **standalone with zero requirement that `tally` be installed**:
  1. Verifies `is_turn_boundary(dag, active_head)`. If `.tally/` exists, opportunistically requests `tally packet --jsonl --budget 8192` (`2 s` timeout; `None` if absent or unavailable).
  2. Executes a bounded non-tool summarization request producing `summary`, constructs candidate `κ = { cut_ancestor: active_head, summary, tally_packet }`, and checks `T12` (`wire_tokens(CutContext(κ)) < wire_tokens(project_ctx(dag, active_head, target))`). If non-shrinking (e.g. tiny session), refuses cleanly with `Diagnostic` `E0308` (`CompactionWouldNotShrink`) without mutating `dag`.
  3. Commits `CompactionCut` (`parent(cut) == Some(κ.cut_ancestor)`), keeping all pre-cut nodes in `dag` (`Ctrl+O` + `PRE-CUT` sticky badges).

---

## 4. Minimal 4-Primitive Toolset, `policy::evaluate` & Reserve-Fuel Subagent Runtime (`Axiom H5`)

Every model-requested tool call first passes `haft_kernel::policy::evaluate(config.permission_mode, &classified_call, agent_cap)` (`T16–T18`), then optional `HookPort` (`PreToolUse`), then `ConsentQueue` (`OperatorBox` if `Ask`), and finally `#[tauten::must_finish] JournalIntent` before execution:

1. **`read` (`{ path, start_line?, end_line? }`):**
   - UTF-8 text slices (default `2,000` lines / `256 KiB` with `complete` / `partial` receipt) or directory listings, **or** validated `PNG | JPEG | WebP` images (`<= 5 MiB`, blob-before-ref SHA-256 + pixel receipt `picture · PNG W×H · KiB · sha256`, auto-stripping with a `◆` host notice on non-vision model switch).
2. **`patch` (`{ path, edits: [{ old, new }] }` or unified hunk splice):**
   - Denied unconditionally for `AgentCap::ReadOnly` children (`T16`). Atomic exact-match replacement (`temp + fsync + rename`), rejecting drifted context (`PatchConflict`) with line-numbered `+`/`-` diff receipts.
3. **`exec` (`{ command, cwd?, timeout_ms?, background?, wake? }`):**
   - Spawns `/bin/bash -lc` in a dedicated process group (`setpgid(0, 0)`) **plus Linux `prctl(PR_SET_PDEATHSIG, SIGKILL)` in `pre_exec`** (`AH2`), wrapped in `#[tauten::must_finish] ChildGroupHandle`.
   - Streams live stdout/stderr into the open block's 4-row tail while spooling full bytes to the SHA-256 blob store (`blob-before-reference` before `ToolOutcome`).
   - On `Esc` or timeout, `ChildGroupHandle::abort` sends `SIGTERM` then `SIGKILL` to `-pgid` (`AH2`; `setsid` escapes are contained when run inside `tally box` PID namespace).
   - `background: true` / `wake: true` jobs register in `FleetTurnMachine.bg_tasks` (`<= 3` autonomous wakes per operator prompt).
4. **`agent` (`{ action: "spawn" | "mail" | "wait" | "stop", name?, model?, effort?, cap?, budget_reqs?, prompt? }`):**
   - **Reserve at Spawn, Refund at Settle (`T7: fuel_conserved`):** Spawning child `c` checks `child_budget <= parent.remaining` and **immediately deducts** `parent.remaining -= child_budget`; settling child `c` refunds `parent.remaining += child.remaining`, preventing parallel subagent overspend.
   - `cap: "read_only"` enforces `AgentCap::ReadOnly` in `haft_kernel::policy::evaluate` (`T16`).
   - Child events write to `dag.children[child_id]`; parent/operator mail queues in `FleetTurnMachine.mailboxes[child_id]` and delivers strictly at the child's next turn boundary (`SubagentTree.tla`).

---

## 5. Structured Tokio + `tokio-rustls` Edge Shell (`crates/haft-host`)

Rings 0, 1, 2, and 4 are **100% synchronous and `tokio`-free**. Only Ring 3 (`haft-host`) and Edge (`haft`) use `tokio`:
- **Zero `tokio::select!` macros:** Compile `tokio` with `macros` feature disabled (`rt`, `net`, `process`, `time`, `sync`, `io-util` only).
- **Supervised `JoinSet` (`TAU-A020`):** Every background SSE stream reader, child pipe drainer, and hook waiter runs inside a `tokio::task::JoinSet` with a `Cancels` token map. Pressing `Esc` fires `Cancels::notify(req_id)`, dropping the in-flight `tokio-rustls` socket in `< 1 ms`.
- **Static `musl` footprint:** `rustls` + `webpki-roots` only (`openssl` and `rusqlite` banned in `tauten.v2.toml`).

---

## 6. Clean External `tally` Seam (`Axiom H7`, Zero Crate Coupling)

`haft` **never** links any `tally-*` crate or opens `.tally/` SQLite files. When `.tally/` exists in an ancestor of the worktree:
1. **Optional Start & Pre-Compaction Handover (`T14`, `T10`):** Invokes `tally packet --jsonl --budget 8192` (`2 s` timeout) at session cold-start (`T14`) and opportunistically before `/compact` (`T10`), degrading cleanly if `tally` is absent.
2. **Fast `< 15 ms` Boundary Hooks (`T15`):** `HookPort` invokes `tally hook {PreToolUse,PostToolUse,SubagentStop,Stop} --jsonl`. `Allow` prints nothing; `Deny { rule_id, owed, source, next }` aborts dispatch without opening an `OperatorBox` and renders the 4-part refusal receipt (`✗`, `owes`, `rule`, `next:`).
3. **OS Containment & Commit Sealing (`T13`, `T16`):** `tally box --allow-agent-net -- haft` wraps `haft` inside `bwrap` RO-`.git`/`.tally` + PID-namespace containment (`T13`), and `tally seal` promotes the verified candidate commit on the host (`T16`).
