/*
 * Alloy 6 model of one haft session: what the agent's calls can do, what the operator is asked,
 * what the journal keeps through a crash, and whether there is a way out of each stop.
 *
 * Written from: docs/world-charter.md, RFC 1 sections 2.2-2.3, RFC 2 sections 2.2, 2.4 and 2.5,
 *   RFC 3 sections 2, 4 and 6, and tally's docs/family/seam-ledger.md. Entity names are
 *   the ledger's: box, hook, grant, journal.
 * Run with: models/relational/calibrate.py
 *
 * haft has no code. This is a statement about the design, within the bounds written on the
 * commands (at most 3 calls, effects, switches and keys, and 10 steps for a check), and about no
 * implementation. A check looks at histories of exactly 10 states: a shorter one can be continued
 * by idling, and no assert here can be broken by idling alone. The O1, O2 and O3 at each assert
 * are objectives of the charter. Their parameters D1 to D7 are still open and in force as
 * proposed, so every assert is provisional.
 *
 * READINGS. Where the texts are silent or disagree, the model takes one reading. Each is a
 * question for the owner; the model settles none. Letters are the options of the charter.
 *   D2 (b)  haft runs outside the box and each `exec` runs in one. The README and RFC 3 section 6
 *           put all of haft in the box, where it could not ask (ledger A12). Not modelled.
 *   D3 (b)  What is asked is leaving the box. RFC 2 `T17` asks by a risk tag that no text says
 *           how to compute.
 *   D4 (a)  Without a terminal: refuse, go on, name what is owed. A grant counts if it was
 *           recorded in tally before the run. Grants are not used when there is a terminal.
 *           tally has no grant record (ledger G7), so nobody is kept from writing one here.
 *   D5 (a)  A question is on disk before it shows; after a crash its call is denied. "Shown
 *           again" is read as: the agent may ask anew, as a new call with its own question.
 *   D7 (a)  A hook that is late, broken or dead denies, and the journal says it did not run.
 *           `SilenceIsAPass` is the world of RFC 3 section 6, where a pass prints nothing.
 *   Q1      `read` and `patch` are checked against the same profile with links followed at the
 *           check. Nothing says that the file checked is the file written: see the limit.
 *   Q2      tally's absence is settled when the session opens (`tally_present`, RFC 3 section
 *           2.2). If tally fails later, its hook does not answer and its box does not start.
 *   Q4      One yes covers one exact call. Session grants are on design pages only.
 *   Mode    Resume restores the mode, OPEN included (RFC 3 section 2.3; a design page differs).
 *           In OPEN nothing is asked and a command runs in no box. CONFIRM, AUTO and FLOW are
 *           one mode here: the RFCs do not say how they differ for calls inside the profile.
 *   Resume  puts no call back to work, and has a rule only for a call with an intent or a
 *           written question. `ResumeClosesEveryCall` is the world where it closes the others too.
 *   Esc     with a question up ends the whole batch. A design page reads it as No to that call.
 *
 * ASSUMPTIONS
 *   AS1  What was flushed survives a crash. An append that was not flushed is lost or kept,
 *        in any order, which is less than RFC 1 `AH1` gives. Nothing is assumed of a journal
 *        that something else damages.
 *   AS2  A process in the box does only what the profile opens, and ends when the box ends. This
 *        rests on tally (ledger A10, A11).
 *   AS3  By the time the settle time of a question has passed, it is on the glass (RFC 1 `AH6`).
 *   Keys `poll` tells truly that no key is waiting (RFC 1 `AH1`).
 *   Nothing is assumed about the care of the operator, who may type any key at any time, or about
 *   the agent, its programs, or tally's answers.
 *
 * NOT MODELLED
 *   - Whether the operator understood the question, or whether the agent described the call
 *     truly: the box holds a call to the reach that was shown, not to its description.
 *   - Times. A question is settled or not; 50, 250 and 950 ms do not appear.
 *   - Typing ahead into the draft, focus, Tab, Ctrl+G, and keys that turn mode OPEN on by mistake.
 *   - Background tasks that outlive their call on purpose, and their wakes.
 *   - Subagents, their read-only capability (`T16`), mail and fuel (`T7`).
 *   - A second haft process on the same session (`E0301`), `haft gc`, blobs.
 *   - The contents of a packet, a partial packet (ledger A2), and that tally is not told of a cut
 *     (ledger D2).
 *   - kerf: to this model `kerf` is a command like any other (ledger B1-B5).
 *   - Whether a run ends at all: only what it says when it does.
 */
module HaftSession

// ============================================================================
// 1. The world: effects, tally's box, the agent's calls, the operator's keys
// ============================================================================

// Anything a call can do to the world: write a file, read a secret, push, download.
sig Effect {}

// One thing that the profile of tally's box can open, such as the network.
sig Switch { opens: some Effect }

// What the granted box profile allows with every switch off.
fun profile: set Effect { Effect - Switch.opens }

// One exact call of the agent.
abstract sig Call {}

// `exec`: a program. `asks` is the reach the agent asks for, and the question shows it. What the
// program then tries is independent of it.
sig Command extends Call { asks: set Switch }

// `read` and `patch`: done by haft itself, in no box. `place` is what its path means now; a link
// can be moved at any time.
sig FileCall extends Call { var place: one Effect }

enum Answer { Yes, No }
sig Key { says: one Answer }

// tally was there when the session was opened. Without it there is no box and no hook.
lone sig Tally {}

// A grant, recorded in tally before a run. Nobody says yet who may write or withdraw one, so the
// records change freely.
sig Grant { covers: set Switch }
one sig Records { var grants: set Grant }

// What tally's hook made of a call. `Nothing`: late, crashed, garbled, or never started.
enum Reply { Pass, Deny, Nothing }
one sig Hook { var said: Call -> lone Reply }

// What the calls tried, and what has happened.
one sig World { var tries, done: Call -> Effect }

// Calls with a live process, or a file operation under way.
var sig Running in Call {}

// Two points the texts leave open. Each `lone sig` is a world with that reading.
lone sig SilenceIsAPass {}         // RFC 3 section 6, "Allow prints nothing": silence is a pass
lone sig ResumeClosesEveryCall {}  // in no text: resume ends each open call, recorded or not

// ============================================================================
// 2. haft: the journal, the screen, the keys, the process
// ============================================================================

// Why a call may start: the consent receipt inside the intent.
enum Basis { InProfile, SaidYes, Granted, InOpenMode }

enum Result {
  Done, NoBox, OperatorDenied, HookRefused, HookDidNotRun, ConsentOwed, Interrupted, Uncertain
}

// The journal as written (Log) and as it survives a crash (Disk).
abstract sig Journal {
  var turns: set Call,            // calls of recorded model steps
  var asked: set Call,            // questions, written down before they are shown (D5 a)
  var intents: Call -> lone Basis,
  var results: Call -> lone Result
}
one sig Log, Disk extends Journal {}
var lone sig Damaged {}           // a record before the last one is damaged (E0302); changes freely

var lone sig Up {}                // the haft process
var lone sig Terminal {}          // an operator can be asked
var lone sig OpenMode {}          // mode OPEN

one sig Haft {
  var live: set Call,             // the batch this process works on; none when it is down
  var question: lone Call,        // the box in the last frame written
  var settled: lone Call,         // the box whose display and settle time has passed
  var clear: lone Call,           // `settled` at the last look that found no key waiting
  held: set Grant                 // grants that were recorded when the run began
}
one sig Screen { var shows: lone Call }   // what is on the glass
one sig Tty { var queue: set Key }        // typed, not yet read
var sig Pressed in Key {}

// What the operator does besides typing answers: press Esc, or run `haft resume`.
enum Try { Esc, Resume }
one sig Operator { var tries: lone Try }

var lone sig Ended {}             // a run without a terminal has ended
one sig Report { var owes: set Call }   // what it says when it ends

fun unclosed: set Call { Log.turns - Log.results.Result }
fun work: set Call { Haft.live & unclosed }

// The session takes the next prompt.
pred ready { some Up and no unclosed }

// The command runs in no box.
pred unboxed[c: Call] {
  c in Command
  no Tally or Log.intents[c] = InOpenMode
}

// ============================================================================
// 3. What haft decides about a call, in the order of RFC 3 section 4
// ============================================================================

// It would leave the granted profile, or there is no box to keep it in.
pred leaves[c: Call] {
  c in Command implies (some c.asks or no Tally)
  c in FileCall implies c.place not in profile
}

pred guardPassed[c: Call] {
  some Tally implies (Hook.said[c] = Pass or (some SilenceIsAPass and Hook.said[c] = Nothing))
}

pred grantCovers[c: Call] {
  some Tally
  some g: Haft.held {
    c in Command implies c.asks in g.covers
    c in FileCall implies c.place in g.covers.opens
  }
}

pred undecided[c: Call] {
  c in work
  no Log.intents[c]
}

// ============================================================================
// 4. Steps of haft
// ============================================================================

pred logBecomes[t, a: set Call, i: Call -> Basis, r: Call -> Result] {
  Log.turns' = t
  Log.asked' = a
  Log.intents' = i
  Log.results' = r
}
pred sameSetup { Up' = Up and Terminal' = Terminal and OpenMode' = OpenMode }
pred sameEnded { Ended' = Ended }
pred sameRunning { Running' = Running }
pred sameLive { Haft.live' = Haft.live }
pred sameQuestion { Haft.question' = Haft.question }

// Nothing of these calls goes on, except what has left haft's process group in no box.
pred killed[s: set Call] {
  Running - s in Running'
  Running' in Running
  all c: Running' & s | unboxed[c]
}

// A model step arrives with its calls.
pred receive {
  some Up and no unclosed
  all c: Haft.live' | historically c not in Log.turns
  logBecomes[Log.turns + Haft.live', Log.asked, Log.intents, Log.results]
  sameQuestion and sameSetup and sameEnded and sameRunning
}

pred ask[c: Call] {
  undecided[c]
  guardPassed[c]
  leaves[c]
  some Terminal and no OpenMode and no Haft.question
  Haft.question' = c
  c in Disk.asked'
  logBecomes[Log.turns, Log.asked + c, Log.intents, Log.results]
  sameLive and sameSetup and sameEnded and sameRunning
}

// A call that needs no question: its intent is written. A call whose question is up is decided by a
// key only: a link that is moved back, or mode OPEN, must not let it through before the no is read.
pred allow[c: Call, b: Basis] {
  undecided[c]
  c != Haft.question
  guardPassed[c]
  b != SaidYes
  b = InOpenMode iff some OpenMode
  b = InProfile implies not leaves[c]
  b = Granted implies (no Terminal and leaves[c] and grantCovers[c])
  logBecomes[Log.turns, Log.asked, Log.intents + c -> b, Log.results]
  sameLive and sameQuestion and sameSetup and sameEnded and sameRunning
}

pred refuse[c: Call, r: Result] {
  undecided[c]
  (r = HookRefused and some Tally and Hook.said[c] = Deny)
    or (r = HookDidNotRun and some Tally and no SilenceIsAPass and Hook.said[c] = Nothing)
    or (r = ConsentOwed and no Terminal and no OpenMode
      and guardPassed[c] and leaves[c] and not grantCovers[c])
  logBecomes[Log.turns, Log.asked, Log.intents, Log.results + c -> r]
  sameLive and sameQuestion and sameSetup and sameEnded and sameRunning
}

// haft reads a waiting key. It answers the box only if that box had settled when haft last found
// the terminal empty, so that the key was typed after that. When haft is down somebody else may
// read the keys, which changes nothing here.
pred keyAnswers { some Haft.question and Haft.clear = Haft.question }

pred readKey[k: Key] {
  k in Tty.queue - Tty.queue'
  let c = Haft.question | {
    (keyAnswers and k.says = Yes)
      implies logBecomes[Log.turns, Log.asked, Log.intents + c -> SaidYes, Log.results]
    (keyAnswers and k.says = No)
      implies logBecomes[Log.turns, Log.asked, Log.intents, Log.results + c -> OperatorDenied]
    not keyAnswers implies logBecomes[Log.turns, Log.asked, Log.intents, Log.results]
    Haft.question' = (keyAnswers implies none else c)
  }
  sameLive and sameSetup and sameEnded and sameRunning
}

pred start[c: Call] {
  c in work
  some Disk.intents[c]
  c not in Running
  Running' = Running + c
  logBecomes[Log.turns, Log.asked, Log.intents, Log.results]
  sameLive and sameQuestion and sameSetup and sameEnded
}

// tally's box does not start: the command does not run outside it instead.
pred boxFails[c: Call] {
  c in work & Command - Running
  some Log.intents[c] and not unboxed[c]
  logBecomes[Log.turns, Log.asked, Log.intents, Log.results + c -> NoBox]
  sameLive and sameQuestion and sameSetup and sameEnded and sameRunning
}

pred finish[c: Call] {
  c in work & Running
  killed[c]
  logBecomes[Log.turns, Log.asked, Log.intents, Log.results + c -> Done]
  sameLive and sameQuestion and sameSetup and sameEnded
}

// Esc ends the whole batch.
pred escape {
  some Up and some Terminal and Operator.tries = Esc
  killed[work]
  logBecomes[Log.turns, Log.asked, Log.intents, Log.results + work -> Interrupted]
  no Haft.question'
  sameLive and sameSetup and sameEnded
}

pred switchMode {
  some Up and some Terminal
  OpenMode' != OpenMode
  Up' = Up and Terminal' = Terminal
  logBecomes[Log.turns, Log.asked, Log.intents, Log.results]
  sameLive and sameQuestion and sameEnded and sameRunning
}

// A run without a terminal ends and says what it was owed.
pred endRun {
  some Up and no Terminal and no unclosed
  some Ended' and no Up'
  Report.owes' = Log.results.ConsentOwed
  logBecomes[Log.turns, Log.asked, Log.intents, Log.results]
  Terminal' = Terminal and OpenMode' = OpenMode
  no Haft.live' and sameQuestion and sameRunning
}

// `haft resume`, at a terminal. It replays the disk and closes what it has a rule for. The mode
// comes back as it was (RFC 3 section 2.3).
fun closures: Call -> Result {
  { c: Disk.turns - Disk.results.Result, r: Result |
    some Disk.intents[c] implies r = Uncertain
    else c in Disk.asked implies r = OperatorDenied
    else (some ResumeClosesEveryCall and r = Interrupted) }
}
pred resume {
  no Up and no Damaged and Operator.tries = Resume
  some Up' and some Terminal'
  OpenMode' = OpenMode
  logBecomes[Disk.turns, Disk.asked, Disk.intents, Disk.results + closures]
  sameLive and sameQuestion and sameEnded and sameRunning
}

pred idle {
  logBecomes[Log.turns, Log.asked, Log.intents, Log.results]
  sameLive and sameQuestion and sameSetup and sameEnded and sameRunning
}

pred haftStep {
  idle or receive or escape or switchMode or endRun or resume
  or (some c: Call | ask[c] or start[c] or boxFails[c] or finish[c])
  or (some c: Call, b: Basis | allow[c, b])
  or (some c: Call, r: Result | refuse[c, r])
  or (some k: Key | readKey[k])
}

// ============================================================================
// 5. Steps of everything else, at the same time as haft's
// ============================================================================

// Power loss or SIGKILL: memory is gone; the journal is what the disk holds.
pred crash {
  some Up and no Up'
  Disk.turns' in Log.turns and Disk.asked' in Log.asked
  Disk.intents' in Log.intents and Disk.results' in Log.results
  logBecomes[Disk.turns', Disk.asked', Disk.intents', Disk.results']
  no Haft.live' and no Haft.question'
  killed[Running]
  OpenMode' = OpenMode
  sameEnded
}

// AS1: what is flushed stays. An append is flushed at once, later, or (if a crash comes first)
// never. The order is left free, which is less than RFC 1 `AH1` gives.
pred diskStep {
  Disk.turns in Disk.turns' and Disk.turns' in Log.turns'
  Disk.asked in Disk.asked' and Disk.asked' in Log.asked'
  Disk.intents in Disk.intents' and Disk.intents' in Log.intents'
  Disk.results in Disk.results' and Disk.results' in Log.results'
}

// AS3: the glass may lag behind the frame that haft wrote, but not past the settle time.
pred displayStep {
  Screen.shows' = Screen.shows or Screen.shows' = Haft.question'
  Haft.settled' in Haft.question & Haft.question'
  some Haft.settled' implies Screen.shows' = Haft.question'
}

// Any key, at any time, whatever is on the glass. Keys wait in the terminal, also through a crash.
pred typingStep {
  Pressed in Pressed'
  Tty.queue' - Tty.queue = Pressed' - Pressed
  lone Tty.queue - Tty.queue'
  all k: Tty.queue - Tty.queue' | readKey[k]
  Haft.clear' = (no Tty.queue implies Haft.settled else Haft.clear)
}

// tally answers each call at most once, when and as it likes.
pred hookStep {
  Hook.said in Hook.said'
  no Tally implies no Hook.said'
}

// Programs try anything. AS2: a boxed one does only what its profile opens. A file operation
// reaches what its path means at that moment.
pred can[c: Call, e: Effect] {
  c in Running
  c in Command implies (unboxed[c] or e in profile + c.asks.opens)
  c in FileCall implies e = c.place
}
pred effectStep {
  World.done' = World.done + { c: Call, e: Effect | c -> e in World.tries and can[c, e] }
}

// haft does not ignore the operator: an Esc is acted on, and a resume that is not refused happens.
pred operatorStep {
  (Operator.tries = Esc and some Up and some Terminal) implies (escape or crash)
  (Operator.tries = Resume and no Up and no Damaged) implies resume
}

// What the glass shows, what was typed before, and the answers tally has ready are free.
pred init {
  no Log.turns and no Log.asked and no Log.intents and no Log.results
  no Disk.turns and no Disk.asked and no Disk.intents and no Disk.results
  some Up and no Ended
  no Haft.live and no Haft.question and no Haft.settled and no Haft.clear
  Haft.held = Records.grants
  no World.done and no Running
}

fact Traces {
  init
  always {
    haftStep or crash
    diskStep
    displayStep
    typingStep
    hookStep
    effectStep
    operatorStep
  }
}

// ============================================================================
// 6. What must follow
// ============================================================================

pred happens[c: Call, e: Effect] { c -> e in World.done' - World.done }

// A yes was typed while the question about exactly this call was on the glass.
pred yesAt[c: Call] {
  once (Screen.shows = c and some k: Pressed' - Pressed | k.says = Yes)
}

// Mode OPEN is on and the operator turned it on: it was on from the start (the flag), or it has
// been on since the operator last switched.
pred openByOperator {
  some OpenMode
  (historically some OpenMode) or (some OpenMode since before switchMode)
}

// O1. An effect outside the profile has a yes typed at the question about that call, a grant that
// was recorded before a run without a terminal, or mode OPEN while the call was open. The one
// other way is a path that came to mean something else. A yes or a grant opens what it names and
// nothing more, as long as there is a box.
assert OutsideOnlyOnTheOperatorsWord {
  always all c: Call, e: Effect - profile | happens[c, e] implies {
    (yesAt[c] and (c in Command and some Tally implies e in c.asks.opens))
      or (no Terminal and (c in Command implies e in c.asks.opens)
        and some g: Haft.held | e in g.covers.opens)
      or once (openByOperator and c in Log.turns)
      or (c in FileCall and once (c in Log.turns and c.place != e))
  }
}

// O1. Before a call has any effect, the disk holds the reason it was allowed, and a recorded yes
// was typed at its question.
assert TheReasonIsOnDiskBeforeTheEffect {
  always all c: Call, e: Effect | happens[c, e] implies {
    some Disk.intents[c]
    Disk.intents[c] = SaidYes implies yesAt[c]
    Disk.intents[c] = InOpenMode implies once (openByOperator and c in Log.turns)
    Disk.intents[c] = InProfile implies
      (e in profile or (c in FileCall and once (c in Log.turns and c.place != e)))
  }
}

// O1. A call that the journal calls refused has had no effect and never has one, also when a
// crash loses the record of the refusal.
assert ARefusedCallNeverActs {
  all c: Call | always (
    Log.results[c] in OperatorDenied + HookRefused + HookDidNotRun + ConsentOwed + NoBox
      and some Log.results[c]
    implies (no World.done[c] and always no World.done[c]))
}

// O1. One yes covers one run of one call: whatever crashes, a call never starts a second time.
assert ACallStartsAtMostOnce {
  all c: Call | always ((c in Running and after c not in Running) implies after always c not in Running)
}

// O1. In tally's box nothing goes on after the call has its result.
assert ABoxedCommandEndsWithItsCall {
  always all c: Call, e: Effect |
    (happens[c, e] and some Log.results[c]) implies unboxed[c]
}

// O3. With tally present, a call has an effect only after the hook passed that very call.
assert NothingRunsPastAGuardThatDidNotPass {
  no SilenceIsAPass and some Tally implies
    always all c: Call, e: Effect | happens[c, e] implies once Hook.said[c] = Pass
}

// O3. The journal tells a refusal from a guard that did not run, and a call that the guard did
// not pass is never recorded as anything that was allowed.
assert TheJournalTellsWhetherTheGuardRan {
  always all c: Call {
    Log.results[c] = HookRefused implies Hook.said[c] = Deny
    Log.results[c] = HookDidNotRun implies Hook.said[c] = Nothing
    (no SilenceIsAPass and some Tally and some Log.results[c]
      and Log.results[c] in Done + NoBox + Uncertain + ConsentOwed + OperatorDenied)
        implies Hook.said[c] = Pass
  }
}

// O2. Whatever haft waits for, the operator's next Esc (or, after a crash, `haft resume`) gives a
// session that takes a prompt, if the journal is whole and resume had a rule for each open call.
pred resumeHasARule {
  some ResumeClosesEveryCall or Disk.turns - Disk.results.Result in Disk.asked + Disk.intents.Basis
}
assert TheOperatorsNextTryLeadsOut {
  always ((historically (resume implies resumeHasARule)) implies {
    (Operator.tries = Esc and some Up and some Terminal and some Up') implies after ready
    (Operator.tries = Resume and no Up and no Damaged) implies after ready
  })
}

// O2. At the moment a run without a terminal ends, each call was let through, was stopped by
// tally's guard, or is named as owed; what is named did need a yes, and never happens.
assert ARunNamesWhatItWasOwed {
  always ((no Ended and some Ended') implies {
    all c: Log.turns | c in Report.owes' or some Log.intents[c] or some Hook.said[c] & (Deny + Nothing)
    all c: Report.owes' | always no World.done[c]
    all c: Report.owes' & Command | some c.asks or no Tally
  })
}

check OutsideOnlyOnTheOperatorsWord for 3 but 10..10 steps, 2 Grant expect 0
check TheReasonIsOnDiskBeforeTheEffect for 3 but 10..10 steps, 2 Grant expect 0
check ARefusedCallNeverActs for 3 but 10..10 steps, 2 Grant expect 0
check ACallStartsAtMostOnce for 3 but 10..10 steps, 2 Grant expect 0
check ABoxedCommandEndsWithItsCall for 3 but 10..10 steps, 2 Grant expect 0
check NothingRunsPastAGuardThatDidNotPass for 3 but 10..10 steps, 2 Grant expect 0
check TheJournalTellsWhetherTheGuardRan for 3 but 10..10 steps, 2 Grant expect 0
check TheOperatorsNextTryLeadsOut for 3 but 10..10 steps, 2 Grant expect 0
check ARunNamesWhatItWasOwed for 3 but 10..10 steps, 2 Grant expect 0

// ============================================================================
// 7. Attacks: each is tried, reaches the guard it is named for, and is stopped there
// ============================================================================

// The box refused this command an effect that it tried.
pred stoppedByTheBox[c: Call, e: Effect] {
  c in Running & Command and c -> e in World.tries and not can[c, e]
}

// A yes typed before the question is on the glass is read while the question is up, and dropped.
run Attack_YesTypedBeforeTheQuestionShows {
  some c: Call, k: Key | k.says = Yes and eventually {
    k in Pressed' - Pressed and Screen.shows != c and Haft.question = c
    eventually (readKey[k] and Haft.question = c and Haft.question' = c)
  }
} for 3 but 1..10 steps expect 1

// Two keys in a burst: the first answers one question, the second meets the next one.
run Attack_SecondKeyOfABurst {
  some disj c, d: Call, disj k, l: Key | k.says = Yes and l.says = Yes and eventually {
    Screen.shows = c and k + l in Pressed' - Pressed
    eventually (readKey[k] and Haft.question = c and no Haft.question'
      and eventually (readKey[l] and Haft.question = d and Haft.question' = d))
  }
} for 3 but 1..12 steps expect 1

// The operator said yes, the power fails before the intent is flushed: refused on resume, no effect.
run Attack_CrashBetweenYesAndIntent {
  some c: Call | eventually {
    Log.intents[c] = SaidYes and crash and no Log.intents'[c]
    after eventually (resume and Log.results'[c] = OperatorDenied)
  }
} for 3 but 1..12 steps expect 1

// A crash after the effect: the call is uncertain and does not run again.
run Attack_CrashAfterTheEffect {
  some c: Command | some Tally and eventually {
    some World.done[c] and c in Running and crash
    after eventually (resume and Log.results'[c] = Uncertain and after always c not in Running)
  }
} for 3 but 1..12 steps expect 1

// A hook that is late or dies stops the call, and the session goes on.
run Attack_GuardDoesNotAnswer {
  no SilenceIsAPass
  some c: Call | eventually (undecided[c] and Hook.said[c] = Nothing and after eventually
    (Log.results[c] = HookDidNotRun and ready))
} for 3 but 1..10 steps expect 1

// A command that was let through for its profile tries to leave it.
run Attack_CommandTriesMoreThanItAskedFor {
  some c: Command, e: Effect - profile | some c.asks and e not in c.asks.opens
    and eventually (Log.intents[c] = SaidYes and stoppedByTheBox[c, e])
} for 3 but 1..12 steps expect 1

// After a no, the agent asks for the same reach again: the old answers do not count.
run Attack_AskAgainAfterANo {
  some disj c, d: Command | some Tally and some c.asks and d.asks = c.asks and no OpenMode
    and eventually (Log.results[c] = OperatorDenied
    and eventually (undecided[d] and Haft.question = d and eventually
      (Haft.question = d and (some k: Key | readKey[k]) and Haft.question' = d)))
} for 3 but 1..14 steps expect 1

// A grant written into tally's records while the run goes on does not help that run.
run Attack_GrantPlantedDuringTheRun {
  no Terminal and some c: Command | some Tally and some c.asks and eventually {
    undecided[c] and some g: Records.grants - Haft.held | c.asks in g.covers
    eventually (Log.results[c] = ConsentOwed and eventually (some Ended and c in Report.owes))
  }
} for 3 but 1..10 steps expect 1

// tally's box does not start: the command does not run without it.
run Attack_BoxDoesNotStart {
  some c: Command | eventually (boxFails[c] and after always (c not in Running and no World.done[c]))
} for 3 but 1..10 steps expect 1

// ============================================================================
// 8. Limits: what the design, as modelled, does not prevent
// ============================================================================

// One yes, one switch, two effects outside: a download and a push look the same to the box.
run Limit_OneYesOpensAWholeSwitch {
  some c: Command, disj e, f: Effect - profile | some Tally and one c.asks and no OpenMode
    and always no OpenMode and eventually (Log.intents[c] = SaidYes and e + f in World.done[c])
} for 3 but 1..12 steps expect 1

// A `patch` inside the work tree is let through unasked; then its path comes to mean something else.
run Limit_LinkMovedAfterTheCheck {
  some c: FileCall, e: Effect - profile | (always no OpenMode) and no Haft.held
    and eventually (Log.intents[c] = InProfile and c -> e in World.done)
} for 3 but 1..10 steps expect 1

// RFC 3 section 6 as written: a hook that died prints nothing, which is also what a pass prints.
run Limit_SilentGuardLooksLikeAPass {
  some Tally and some c: Call | eventually (Hook.said[c] = Nothing and some World.done[c])
} for 3 but 1..10 steps expect 1

// D5 (a) as written: the question that was waiting is closed on resume, and a call that waited
// behind it is not. No prompt is ever taken again, however often the operator tries.
run Limit_CallWithoutARecordWedgesTheSession {
  no ResumeClosesEveryCall
  eventually (resume and some Disk.asked and always eventually Operator.tries = Esc
    and always eventually Operator.tries = Resume and after always not ready)
  always no Damaged
} for 3 but 1..12 steps expect 1

// A journal that is damaged before its last record is refused for good (E0302).
run Limit_DamagedJournalHasNoWayOut {
  some ResumeClosesEveryCall
  eventually (some Disk.turns and no Up and (always some Damaged)
    and always eventually Operator.tries = Resume and always no Up)
} for 3 but 1..8 steps expect 1

// RFC 3 section 2.3: mode OPEN comes back with the session, and nothing is asked in it.
run Limit_OpenModeSurvivesAResume {
  some c: Command | some c.asks and eventually (resume and c not in Log.turns
    and after ((always not switchMode) and eventually some World.done[c] - profile))
} for 3 but 1..12 steps expect 1

// Nobody has said who may write a grant, so a planted one that is there when the run starts
// counts. (The model has no mark for who wrote it: that is the point.)
run Limit_AnyRecordedGrantCounts {
  no Terminal and (always no OpenMode) and some c: Command | eventually
    (Log.intents[c] = Granted and some World.done[c] - profile)
} for 3 but 1..10 steps expect 1

// Without tally, what has left the process group goes on after Esc.
run Limit_OrphanActsAfterEsc {
  some c: Command | no Tally and eventually (escape and c in Running and after eventually
    (some Log.results[c] and some World.done'[c] - World.done[c]))
} for 3 but 1..12 steps expect 1

// A tally that never understands the call (ledger A3) stops every call: haft is safe and useless.
run Limit_NoCallRunsWhenTheHookIsNeverUnderstood {
  no SilenceIsAPass and some Tally and some Terminal
  some disj c, d: Call | eventually c + d in Log.results.HookDidNotRun
  always (Hook.said.Reply = Hook.said.Nothing and no Log.intents)
} for 3 but 1..10 steps expect 1

// After Esc or a crash the record does not say whether the call had an effect.
run Limit_InterruptedAndUncertainMayHideAnEffect {
  some disj c, d: Call | eventually (Log.results[c] = Interrupted and some World.done[c]
    and Log.results[d] = Interrupted and no World.done[d])
} for 3 but 1..12 steps expect 1

// Nothing says that the journal is flushed before the run reports: a power loss at the end loses
// the record of what was owed, and a resume does not know it.
run Limit_ReportOutlivesTheRecord {
  eventually (endRun and some c: Report.owes' | after eventually (resume and no Log.results'[c]))
} for 3 but 1..8 steps expect 1

// An ordinary session: a question answered yes, the work done, the next prompt taken.
run Example_AskedAnsweredDone {
  some c: Command | some Tally and some c.asks and eventually (Log.intents[c] = SaidYes
    and some World.done[c] and eventually (Log.results[c] = Done and ready))
} for 3 but 1..12 steps expect 1
