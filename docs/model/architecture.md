# 6-Crate Zero-Ratchet Architecture (`~20k–30k` Prod SLOC Advisory Band)

`haft` is structured into **five strict inward rings plus a thin startup edge binary** ([`AGENTS.md`](../../AGENTS.md), [RFC 2](../rfcs/2026-12-31-kernel-and-verification-boundaries.md), [RFC 3](../rfcs/2026-12-31-providers-transcript-and-runtime.md), [RFC 4](../rfcs/2026-12-31-surface-visuals-and-look-plates.md)), locked by `tauten.v2.toml` with **zero ratchet or baseline files**. Total and per-crate SLOC figures are **flexible advisory architectural scale bands** (never rigid CI failure caps); modularity is enforced locally by Tauten's per-function cognitive-complexity (`20`), nesting (`4`), and ADT (`16/20/24`) ceilings.

---

## 1. Crate & Ring Advisory Scale Matrix

| Ring | Crate | `tauten.v2.toml` Effects | Advisory Prod SLOC Band | Core Responsibilities |
| :--- | :--- | :--- | ---: | :--- |
| **Ring 0** | `crates/haft-kernel` | `[]`, `external_deps = []` (`#![no_std]`) | **`~3.0k–4.0k`** *(lean for `< 2 min` Lean proofs)* | 6 pure calculi: `cell_layout` (`~1.0k–1.2k`), `turn_machine` (`~650–850`), `transcript` (`~550–750`), `policy` (`~150–250`), `surface` (`~500–650`), `stream_acc` (`~350–450`). `#![forbid(unsafe_code)]`, 0 deps, 0 floats/panics/indexing. |
| **Ring 1** | `crates/haft-proto` | `[]` | **`~2.5k–3.5k`** | Validated newtypes (`ProviderId`, `NodeId`, `AgentId`, `CallId`, `ConsultToken`, `Loc`), `#[tauten::persisted]` CRC32C/length-framed Contract-v1 Journal entries, canonical `ModelItem` / `TurnNode` / `UsageLedger` IR, closed `Event`/`Effect` sums, 4-primitive tool schemas (`read`, `patch`, `exec`, `agent`), `--jsonl` / `collet.loc.v1` records, external `tally` DTOs. |
| **Ring 2** | `crates/haft-engine` | `[]` | **`~4.5k–6.5k`** | Narrow ports (`ProviderPort`, `ExecPort`, `HookPort`, `JournalPort`, `TtyPort`, `ClockPort`, `ClipboardPort`), crash-exploring fakes, 4 canonical provider wire codecs (`openai_responses`, `anthropic_messages`, `gemini_stream`, `openai_chat`), standalone `/compact` summary driver, subagent tree & FIFO mailboxes, 4-stage `step` + `due` driver obeying the Lifting Contract. |
| **Ring 3** | `crates/haft-host` | `["net", "fs.read", "fs.write", "process", "clock", "env"]`; `host_pure` = `[]` | **`~5.0k–6.5k`** | `Authority` slices minted once in `#[tauten::startup]`; `tokio` + `tokio-rustls` SSE client (`macros` off, zero `select!`), `0600` OAuth PKCE / API-key store, `setpgid` + `PR_SET_PDEATHSIG(SIGKILL)` child runner, `< 15 ms` external `tally` CLI/hook invoker, `flock` + CRC32C + blob-before-ref `fsync` `FileJournal` + lock-free `StreamReader`, `/dev/tty` `t_last_empty` `poll(0)` reader, synchronized `DECSTBM`/`DECSET 2026` writer, and `LendTty` (`strop`/`seam`). |
| **Ring 4** | `crates/haft-view` | `[]` | **`~6.0k–8.5k`** | Pure `render(&SessionState, &UiState, ThemeSpec, TermSize, MonoMs) -> LaidFrame`, immutable `Block.source` direct slice copy, `CC-MD` Construct-Close Markdown, pure 8-class 16-language lexical `syntax` scanner, Swiss Grid `SemanticTokens`, statusline + monotonic fleet table + `PasteChip` composer + closed `Overlay` views (`Alt+T` `/tree`), CLI handlers (`run`, `resume`, `sessions`, `show`, `usage`, `locs`, `login`, `logout`, `gc`, `doctor`) over injected `Output`. |
| **Edge** | `crates/haft` | Startup cap minting only | **`~0.6k–1.0k`** | `#[tauten::startup] fn main()`, signal restoration hook, `JoinSet`-supervised Tokio edge runtime wiring Ring 3 adapters into Ring 2 & Ring 4; static Linux x86_64 `musl` binary. |
| **Total** | **6 crates** | **Zero ratchets** | **`~20k–30k`** | **~90% smaller than legacy `writfold-agent` (`273,306` total `.rs` LOC = `248,093` `src/` + `24,752` `tests/` + `461` `bench/build`), 4 provider wires, 0 architectural debt.** |

---

## 2. XDG State & Security Boundaries

- **`$XDG_STATE_HOME/haft/sessions/<session_id>.{jsonl,lock}` (`0600`):** Advisory single-writer `flock` (`E0301` on concurrent writer) + CRC32C/length-framed Contract-v1 DAG journal (`JournalIntent` `fsync`ed before side effects; torn tails reconciled to `ToolUncertain`; `project_persistent(session) == replay(journal)`).
- **`$XDG_STATE_HOME/haft/blobs/sha256/<ab>/<sha256>` (`0600`):** Blob-before-reference content-addressed outputs (`> 4 KiB`), folded pastes, and attached PNG/JPEG/WebP pictures, audited via `haft doctor --jsonl` and reclaimed safely via `haft gc --jsonl`.
- **`$XDG_CONFIG_HOME/haft/config.toml` & `$XDG_STATE_HOME/haft/auth/credentials.json` (`0600`):** User theme/model defaults and atomic `0600` OAuth PKCE / `--api-key-stdin` tokens (`haft login` / `haft logout`; never printed, never accepted via CLI argv).
- **Zero `.git/` or worktree pollution:** `haft` writes zero state files into the target repository unless an explicit `patch` or `exec` call mutates tracked worktree files.

---

## 3. Clean Workshop Boundaries

- **`haft` $\leftrightarrow$ [`tally`](https://github.com/writfold-dev/tally):** Optional external JSONL/CLI only (`tally packet --jsonl`, `< 15 ms` `tally hook`, `tally box --allow-agent-net -- haft`, `tally seal`). Zero `tally-*` or `rusqlite` crate dependencies; standalone `/compact` works without `tally`.
- **`haft` $\leftrightarrow$ `collet` & `strop`:** `LendTty` opens `strop` at `collet.loc.v1` `(path, line, col)` (`haft locs`) and `seam` on candidate `UnifiedPatch` diffs (`Event::TtyReturned` resets frame-stamped consent on return); `haft --jsonl` pipes directly into `stride pick` and `duckdb` with zero `jq`.
- **`haft` $\leftrightarrow$ `kerf` & `gripsack`:** Multi-file concrete-syntax edits execute via `kerf` and hermetic project builds execute via `grip run`.
