# Decision brief: haft

The world charter written from this brief was accepted by the owner on 1 January 2027; the brief itself has not been signed separately.

Status: draft, unsigned. Written by an agent from the project's documents, for the owner to change.

"Quoted" lines are from documents dated 2026-12-31 that say the owner accepted them. They are not
the owner's words until the owner says so. The numbers T1 to T7 belong to this brief; they are not
the `T01` to `T26` of `docs/basis/tasks.toml`.

## 1. The problem

Quoted:

- "An LLM plus a local shell is raw, stochastic cutting steel"; haft is "the ergonomic human grip"
  (README:8-10, shortened).
- Existing harnesses "break down under real frontier-model workloads in predictable physical ways":
  rows that jump, keys typed early that approve a command, history lost by a rewind, sessions stuck
  after an interrupt (README:16-24).
- The predecessor's harness grew to 273,306 lines (`docs/rfcs/2026-12-31-model-and-completeness-basis.md:13`).

Not stated: who has the problem, how often, what it costs. Questions B1 and B3.

## 2. Tasks to be served

Candidates, drawn from the 26 in `docs/basis/tasks.toml`. None has the owner as its source yet: B2.

| T | Task | Source |
|---|---|---|
| T1 | Work with an agent in a terminal: prompt, correct it mid-turn, stop it | `T01`, `T02` |
| T2 | Let it run commands, and allow or refuse what is dangerous | `T12`, `T13` |
| T3 | Pick up an earlier session, go back in it, shorten it | `T08` to `T10` |
| T4 | Run a task without a terminal, from CI or a script | `T22` |
| T5 | Change model or provider mid-session | `T06`, `T25` |
| T6 | Start from tally's handover, and be stopped by its rules | `T14`, `T15` |
| T7 | Open a place or a diff in the editor or viewer; make a structured edit through kerf | `T17` to `T19` |

## 3. Non-goals

Quoted from README, "Permanent Non-Goals":

- "NO epistemic KB, ontology, run-plan, or gate database"
- "NO embedded ... scripting or plugin VM"
- "NO built-in modal editor, custom diff pager, or SQL analytics DSL"

## 4. What exists already

| Alternative | Serves | Falls short |
|---|---|---|
| The predecessor: writfold's harness | T1 to T5; it already starts each command in a sandbox and has a mode that asks only to leave it (writfold `docs/guide/harness.md`) [read] | Size and structure, by haft's own account (first RFC, section 1) [read] |
| Other coding-agent harnesses | haft's design pages compare single features with them (`docs/design/paths.md`, `pastes.md`, `effort.md`) [read] | Never weighed as something to use instead; the seven failures come with no measurement [read] |
| tally, kerf | T6 and part of T7, when built | No code yet [read] |

Cheapest step that could serve T1 to T3: go on with the predecessor in that mode. [inferred]

## 5. What would cancel this

Not stated in any document: B6.

## 6. Effort before looking again

Not stated: B7.

Signed: (open)

## Log

(empty)

---

# Questions to the owner

This part is not the brief. It goes away when the answers are written above. **No proposal here is an
answer.** To answer, name the row: "B3: a".

| id | Question | Options | Proposed, and why | Strongest evidence against |
|---|---|---|---|---|
| B1 | Who will use haft, and what do they use today? | (a) the owner alone, with writfold's harness. (b) the owner and named others. (c) the public | (a). It is the only use the record shows | No document of haft says who its users are; README speaks of "the operator" |
| B2 | Which tasks are real, and in what order? | (a) T1, T2, T3, then T4, T6; T5, T7 last. (b) all seven alike. (c) T3 alone | (a). Nothing else can be used without the first three | writfold found "the only strong, first-hand signal of value" in resuming work across sessions (writfold `docs/writfold/mission.md:33`): that is T3, not T1 or T2 |
| B3 | Which measurable benefit is haft for? | (a) the same daily work from about a tenth of the code, so that a change costs less. (b) fewer questions, with nothing leaving the box unasked. (c) no work lost after a crash or a pause | (a), with (b) as the floor: no more questions than the predecessor, and nothing outside unasked. The predecessor's guide already describes (b) and resuming; size is the difference haft's documents claim | Less code is no benefit a user sees. writfold's own draft on a fresh start says "Most of it would be built the same way again" and "No rewrite is proposed" (RFC `2026-12-24-clean-slate`). Seven of its pilots found "no measurable benefit over ordinary tools with good notes" (`mission.md:36`) |
| B4 | What is the smallest pilot that would show it? | (a) No haft code: ten real tasks, half with the predecessor in its sandbox-only mode, half with an ordinary harness, a sandbox and notes. Count tasks finished, questions per 100 calls, minutes the operator waited, effects outside. (b) Then the headless skeleton (#23) on the same ten, and one small change made in both code bases, timed. (c) None | (a), then (b). (a) gives the figure to beat; the record has one already, 24 requests in 93 calls (writfold RFC `2026-12-24-session-friction`). No verb of haft is built before this row is answered, and none but the skeleton before (b) is read | The skeleton has no terminal and asks nothing, so (b) says little about T1 and T2. Ten tasks by one person is a small count |
| B5 | What happens to writfold's harness? Issue #1 says haft exists "so the 273,306-LOC `writfold-agent` subsystem ... can retire permanently" | (a) Both run side by side until haft's pilot shows the benefit; retiring is then a separate decision of the owner, and no document here schedules it. (b) Retire it when haft 1.0 is out. (c) Keep both for good | (a). Nothing shows yet that haft is better for any task. The sentence in issue #1 becomes a wish and not a plan | Issue #1 gives the retirement as the purpose, and two harnesses cost upkeep twice. writfold's own documents never mention haft |
| B6 | What would cancel haft, or shrink it? | (a) In pilot (a) of B4 the ordinary harness does as well as the predecessor: stop, or keep only what it did not cover. (b) After a month of use the owner still reaches for the old harness. (c) Both | (c). Each can be seen to have happened | An ordinary harness may win on ten tasks and still fail in long sessions, which the pilot does not reach |
| B7 | How much effort before looking again? | (a) Pilot (a) of B4, then decide. (b) The headless skeleton (#23). (c) The five milestones of issue #1 | (a). It costs least and can end the work | None found; looked in README, the RFCs and issues #1 to #25, which give milestones and no effort |
| B8 | Must haft be useful without tally? | (a) Yes: with no box, every command is asked. (b) No: haft needs tally for T2. (c) Yes, with a sandbox of its own | (a). The RFCs make tally an extra, and one sandbox in the family is enough | Without tally the operator is asked most, which breaks the floor in B3 |
| B9 | What moves over from writfold? | (a) Nothing; old sessions stay readable in writfold. (b) Old sessions are imported | (a). No document describes an import | Resuming earlier work is the one use with shown value, and (a) starts it from nothing |
