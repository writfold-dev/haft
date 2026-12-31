# 6-Crate Zero-Ratchet Architecture (`~23,500` Prod SLOC)

`haft` is structured into **five strict inward rings plus a thin startup edge binary** ([`AGENTS.md`](../../AGENTS.md), [RFC 2](../rfcs/2026-12-31-kernel-and-verification-boundaries.md), [RFC 3](../rfcs/2026-12-31-providers-transcript-and-runtime.md), [RFC 4](../rfcs/2026-12-31-surface-visuals-and-look-plates.md)), locked by `tauten.v2.toml` with **zero ratchet or baseline files**.

---

## 1. Crate & Ring Budget Matrix

| Ring | Crate | `tauten.v2.toml` Effects | Prod SLOC Budget | Core Responsibilities |
| :--- | :--- | :--- | ---: | :--- |
| **Ring 0** | `crates/haft-kernel` | `[]`, `external_deps = []` (`#![no_std]`) | **`~3,400`** | 5 pure calculi: `cell_layout` (`~1,100`), `turn_machine` (`~750`), `transcript` (`~600`), `surface` (`~550`), `stream_acc` (`~400`). `#![forbid(unsafe_code)]`, 0 deps, 0 floats/panics/indexing. |
| **Ring 1** | `crates/haft-proto` | `[]` | **`~2,800`** | Validated newtypes, `#[tauten::persisted]` Contract-v1 Journal entries, canonical `ModelItem` / `TurnNode` / `UsageLedger` IR, 4-primitive tool schemas (`read`, `patch`, `exec`, `agent`), `--jsonl` / `collet.loc.v1` records, external `tally` hook/packet DTOs. |
| **Ring 2** | `crates/haft-engine` | `[]` | **`~5,600`** | Narrow ports (`ProviderPort`, `ExecPort`, `HookPort`, `JournalPort`, `TtyPort`, `ClockPort`, `ClipboardPort`), crash-exploring fakes, 4 canonical provider wire codecs (`openai_responses`, `anthropic_messages`, `gemini_stream`, `openai_chat`), retry/cooldown admission, subagent tree & FIFO mailboxes, single-owner `pump` + `due` driver. |
| **Ring 3** | `crates/haft-host` | `["net", "fs.read", "fs.write", "process", "clock", "env"]`; `host_pure` = `[]` | **`~6,200`** | `Authority` slices minted once in `#[tauten::startup]`; `tokio` + `tokio-rustls` SSE client (`macros` off, zero `select!`), `0600` OAuth PKCE / API-key store, PGID child runner, `< 15 ms` external `tally` CLI/hook invoker, `fsync` `FileJournal` + lock-free `StreamReader` + SHA-256 blob store, `/dev/tty` `poll(0)` timestamped reader, synchronized `DECSTBM`/`DECSET 2026` writer, and `LendTty` (`strop`/`seam`). |
| **Ring 4** | `crates/haft-view` | `[]` | **`~4,700`** | Pure `render(&SessionState, &UiState, Size) -> LaidFrame`, Construct-Close Markdown, pure 8-class lexical `syntax` scanner, Swiss Grid `SemanticTokens`, statusline + monotonic fleet table + `PasteChip` composer + closed `Overlay` views, CLI handlers (`run`, `resume`, `sessions`, `show`, `usage`, `locs`, `login`, `gc`, `doctor`) over injected `Output`. |
| **Edge** | `crates/haft` | Startup cap minting only | **`~800`** | `#[tauten::startup] fn main()`, signal restoration hook, `JoinSet`-supervised Tokio edge runtime wiring Ring 3 adapters into Ring 2 & Ring 4; static Linux x86_64 `musl` binary. |
| **Total** | **6 crates** | **Zero ratchets** | **`~23,500`** | **90.5% smaller than legacy `writfold-agent` (`248k` `src/` LOC), 4 provider wires, 0 architectural debt.** |

---

## 2. XDG State & Security Boundaries

- **`$XDG_STATE_HOME/haft/sessions/<session_id>.jsonl` (`0600`):** Contract-v1 append-only DAG journal (`JournalIntent` `fsync`ed before side effects; torn tails reconciled to `ToolUncertain`).
- **`$XDG_STATE_HOME/haft/blobs/sha256/<ab>/<sha256>` (`0600`):** Content-addressed deduplicated outputs (`> 4 KiB`), folded pastes, and attached PNG/JPEG/WebP pictures, reclaimed safely via `haft gc`.
- **`$XDG_CONFIG_HOME/haft/config.toml` & `$XDG_STATE_HOME/haft/auth/credentials.json` (`0600`):** User theme/model defaults and atomic `0600` OAuth PKCE / API-key tokens (never printed, never accepted via CLI argv).
- **Zero `.git/` or worktree pollution:** `haft` writes zero state files into the target repository unless an explicit `patch` or `exec` call mutates tracked worktree files.

---

## 3. Clean Workshop Boundaries

- **`haft` $\leftrightarrow$ [`tally`](https://github.com/writfold-dev/tally):** External JSONL/CLI only (`tally packet --jsonl`, `< 15 ms` `tally hook`, `tally box -- haft`, `tally seal`). Zero `tally-*` or `rusqlite` crate dependencies.
- **`haft` $\leftrightarrow$ `collet` & `strop`:** `LendTty` opens `strop` at `collet.loc.v1` `(path, line, col)` and `seam` on candidate `UnifiedPatch` diffs (`Event::Back` resets frame-stamped consent on return); `haft --jsonl` pipes directly into `stride pick` and `duckdb` with zero `jq`.
- **`haft` $\leftrightarrow$ `kerf` & `gripsack`:** Multi-file concrete-syntax edits execute via `kerf` and hermetic project builds execute via `grip run`.
