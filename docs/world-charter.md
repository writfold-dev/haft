# World charter: haft

Status:    accepted by the owner on 1 January 2027, as proposed (section 6);
           sections 2 and 3 are provisional on D1
Brief:     docs/decision-brief.md, unsigned
Inventory: docs/world-inventory.md at 6793c7b, design only
Code read: none. All is intended; every fact is [read], nothing was run.
Ledger:    tally docs/family/seam-ledger.md

## 1. The world

### Entities
| Entity (inventory) | What it is |
|---|---|
| Session (N1, N2) | a conversation in one work tree, journaled |
| Step (N9, N15) | a model answer; it ends when each call has a result |
| Call record (N16) | intent before an effect, outcome after |
| Question (N31) | what the operator is asked |
| Mode (N28) | how much is asked; OPEN: nothing |
| Grant (N42) | permission wider than one call |
| Box (X1, X28) | tally's containment, with its profile |
| Packet, hook reply (N39) | tally's opening text; its yes or no |

33 others: inventory A.

### Outside actors
| Actor (inventory) | What it can change without haft |
|---|---|
| The agent (A2) | asks for any call, with any text |
| Child process (A5) | files in reach; outlives its parent |
| Operator's hands (A3) | keys typed before a question shows |
| Crash, power loss (A6) | stops between any two writes |
| Editor, git, user (A8) | files in the work tree |
| tally (A9) | late, broken, absent, or refuses |

8 others: inventory B.

### Verbs
| Intended verb | Reads | Writes | Emits | C/O/B | Serves |
|---|---|---|---|---|---|
| `haft` (V1) | settings, packet | journal | screen | B | T1, T6 |
| `haft resume` (V2) | journal | journal | screen | B | T3 |
| `haft run` (V3) | prompt | journal | records | B | T4 |
| answer (V21) | question | journal | reply | C | T2 |
| cancel (V15) | step | journal | screen | C | T1 |
| rewind (V17) | session | journal | screen | C | T3 |
| agent's `read` (V34) | files | nothing | text | O | T1 |
| agent's `patch` (V35) | file | file | diff | C | T1 |
| agent's `exec` (V36) | its reach | its reach | output | C | T2, T7 |

46 others: inventory C.

### Seams
| Sibling | haft needs | haft provides | Ledger | Status |
|---|---|---|---|---|
| tally | a box per command | command, profile | A9-A11 | agrees; silent on many boxes, one tree |
| tally | terminal, state, sign-in in the box | | A12, A13, A15 | provider contradicts; moot under D2 (b) |
| tally | hook request, reply | calls, reach | A3-A6, D3, D4 | provider contradicts |
| tally | packet at start, cut | both events | A1, A2, D1, D2 | agrees; silent on a partial packet |
| tally | a way out of the box; a grant record | candidate's path; the answer | A16, G7 | provider silent |
| kerf | edits per file | digest, span, text | B1-B3 | provider contradicts: five formats |
| both | to exist | | A21, B5 | consumer assumes it |

### Assumptions
AS1. Flushed data survives a crash, but for a torn last line.
AS2. A boxed process cannot act outside its profile.
AS3. A screen shows what was written within 50 ms.

## 2. Objectives

### O1. Safety: nothing leaves the box unasked
Statement:  Whatever the agent asks for, no effect outside the granted box profile happens without
            a consent recorded before it.
Protects:   T2, T4.
Parameter:  D2, D3, D4.
Status:     proposed (in force as proposed, provisional)
Evidence today: none.
Check to write: an invariant against the actors' moves (method 4; Alloy).

### O2. Controllability: every stop has a way out
Statement:  From every state in which haft waits or refuses, some operation open to the operator
            leads to a session that takes the next prompt; a run with no terminal ends and names
            what it was owed.
Protects:   T1, T3, T4.
Parameter:  D4, D5, D6.
Status:     proposed (in force as proposed, provisional)
Evidence today: none.
Check to write: enabled and decreasing, over inventory E (method 4; Alloy).

### O3. Closure: what crosses a seam is understood
Statement:  Whatever haft sends tally or kerf lies within what they accept; whatever comes back,
            late, broken or nothing, is handled by a stated rule.
Protects:   T6, T7.
Parameter:  D7, Q3.
Status:     proposed (in force as proposed, provisional)
Evidence today: none.
Check to write: producer within consumer, on shared examples (method 4; tests).

### 2b. Why each objective is here          (not given to the writer of its check)
O1: the agent runs a project script that looks ordinary and pushes the branch; no question shows.
O2: power fails while a question waits; on resume nothing ends the step, and rewind refuses (R4).
O3: the hook dies before it answers, and haft cannot tell that from a pass (X15).
Others: inventory G and E.

## 3. Decisions

### 3a. Asked now
| id | Question | Options | Proposed | Against the proposal | Answer |
|---|---|---|---|---|---|
| D1 (contested) | Is section 1 the world? | yes; or what is wrong | yes | Files written to mislead the agent are no actor here. No RFC has grants (N42). | |
| D2 (contested) | Who contains a command? | (a) tally's box around all of haft. (b) haft outside, each command in tally's box. (c) haft's own sandbox. | b: haft keeps terminal, journal, sign-in | README:50 and RFC 3 section 6, marked accepted, say (a). Under (b) `read` and `patch` run in no box. | |
| D3 (contested) | What makes a call asked? | (a) a risk tag from its text. (b) leaving the box. (c) a declared effect, checked afterwards. | b: text does not show effects | RFC 2 `T17` says (a). tally's box has one network switch: once on, a push looks like a download and goes unasked. | |
| D4 (contested) | A question with no terminal? | (a) refuse, go on, end with "owed consent"; a grant recorded beforehand in tally passes. (b) stop there. (c) wait. | a: nothing runs unasked, and the gap shows | tally has no grant record (G7). writfold met 24 questions in 93 calls: many runs would end owing. | |
| D5 (contested) | A crash while a question waits? | (a) written down before shown; then denied, and shown again. (b) denied only. (c) step dropped. | a: nothing ran, nothing is lost | The journal has no entry for a question (N16). Files may have changed since. | |
| D6 (contested) | A way out leads where? | (a) the same session. (b) any session, even new. (c) a new one with the history. | a: (b) would excuse O2's failure | A journal damaged in its middle is refused (R2); (a) demands a repair nobody designed. | |
| D7 (contested) | Who defines the hook; what does silence mean? | (a) tally; late or broken denies; "did not run" shows. (b) haft; late asks. (c) late allows. | a: a guard that did not run must not pass | 104 of 960 writfold guard decisions stayed undecided under load; each would block work. | |

### 3b. Stated defaults
| id | Choice | Default | Why this default |
|---|---|---|---|
| Q1 | `read`, `patch` | effects too: same profile, links followed first | O1 would miss them |
| Q2 | No tally present | no box; every `exec` is asked | RFC 3 section 6 |
| Q3 | Pairings in O3 | the Seams table | narrowest |
| Q4 | One yes covers | one exact call; in OPEN, the session | RFC 2 `T17` |
| Q5 | A key answers | if shown, in focus, old enough | RFC 2 `T19` |
| Q6 | Family conventions | local receipts shown as local; tally's neutral record; SHA-256 of raw bytes; Collet's exit statuses, prefix `HAFT_` | ledger Q4-Q6, Q10 |

### 3c. Deferred
| id | Question | Decided when | Until then, checks assume |
|---|---|---|---|
| Q7 | How work leaves the box | tally's charter answers ledger Q8 | the operator stages on the host |
| Q8 | Which refusals are permanent | an O2 check reports one | R11, R12 |
| Q9 | Ways out of R8, R14, R24 | an RFC proposes them | none |

## 4. Menu entries not chosen
Faithfulness (N16, A8), idempotence (inventory F): present; not now.

## 5. Pointers
Documents disagree or are silent in 34 places: inventory C3, not yet filed.
Strong statements: inventory I. Other concerns: inventory H.
Earlier claims, not evidence: `models/relational/`, `docs/model/`, `docs/basis/`.

## 6. Acceptance record
| id | Answer | The owner's words | Date | Where said |
|---|---|---|---|---|
| 3b | not struck | the quotation below | 1 January 2027 | in the working session |

Accepted by the owner on 1 January 2027, as proposed. The owner's words:

> "for the charters mark them as accepted please and if I find anything missing while going through them I'll come back here to brainstorm"

Every option marked as proposed is in force. The owner may reopen any row. A change to an accepted charter is an amendment proposed to the owner, never made by an agent.

**Contested rows, left for the owner: D1, D2, D3, D4, D5, D6 and D7.** A general acceptance does not answer a contested row; only the owner's answer by row id does. Until then each stays open, its proposed option is in force provisionally under the general acceptance, and a check written on it is marked `provisional`. One message can answer them all.

The deferred rows (3c) stay deferred until their deciding events.

## 7. Amendment log
| # | Date | What changed | Why (evidence) | Signed |
|---|---|---|---|---|
