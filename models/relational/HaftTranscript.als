/*
 * Alloy 6 model of haft's transcript graph and of the requests made from it, while the operator
 * goes back, forks, cuts, changes the model and presses Esc at any time.
 *
 * Written from: RFC 1 section 3.1, RFC 2 section 2.3 (`T8`-`T14`), RFC 3 section 3.
 * Run with: models/relational/calibrate.py
 *
 * haft has no code. This is a statement about the design, within the bounds written on the
 * commands (at most 6 nodes and 8 steps for a check), and about no implementation. A check looks
 * at histories of exactly 8 states: a shorter one can be continued by idling, and no assert here
 * can be broken by idling alone. All asserts here serve O2 of docs/world-charter.md: a session
 * whose next request is refused, or whose way back is gone, does not take the next prompt. The
 * charter's D1 and D6 are still open, so every assert is provisional.
 *
 * READINGS, each a question for the owner
 *   - Going back, forking and cutting wait until no request and no batch is open. RFC 2 `T11`
 *     asks only for a target that is a boundary and does not say what happens to open calls.
 *   - A cut keeps nothing that came before it (RFC 1 section 3.1). A design page keeps the
 *     newest items.
 *   - Going back to before a cut brings the old context back: see the limit.
 *   - An append on a named branch moves its head. The RFCs rely on this and do not say it.
 *   - Calls that had closed when Esc ends a stream are kept and get tombstones; fragments go.
 *
 * ASSUMPTION  AH5 (RFC 1 section 2.3): a provider accepts a request whose calls and results are
 *   paired and whose signatures are its own. The asserts show those two, not the acceptance.
 *
 * NOT MODELLED
 *   - Crashes and replay of the graph. HaftSession has crashes, and no graph.
 *   - Sizes: whether a cut shrinks the context (`T12`, `E0308`), and a context that is full in the
 *     middle of a turn, for which the design has no answer.
 *   - The text of a summary or packet, thoughts without a signature, and the order of roles.
 *   - Deleting: `haft gc` removes whole sessions, and no text says what an expired closed one is.
 *   - Subagent graphs, steering, and files, which going back does not change.
 */
module HaftTranscript

// ============================================================================
// 1. The transcript graph and the requests made from it
// ============================================================================

sig Call {}
sig Target {}   // a provider together with its wire; model and effort do not matter here
sig Name {}     // branch names, given by the operator or made by haft (`detached/<id>`)

// A node never changes. `parent` is the node it was appended to.
abstract sig Node { parent: lone Node }
one sig Root extends Node {}
sig Prompt extends Node {}
// A model step with the calls that closed before it ended. Its replay signature is valid for
// `maker` (the truth); haft files it under `label`.
sig Step extends Node { calls: set Call, maker, label: one Target }
// The results of a step, tombstones included.
sig Batch extends Node { results: set Call }
// A summary that replaces everything before it in later requests.
sig Cut extends Node {}

enum Move { GoBack, Fork, CutHere }
one sig Operator {
  var tries: lone Move,   // what the operator asks for, allowed or not
  var aims: lone Node     // and for which node
}

one sig Session {
  var nodes: set Node,
  var heads: Name -> lone Node,
  var active: one Node,         // where the next node goes, once no batch is open
  var branch: lone Name,
  var target: one Target,
  var streaming: lone Target,   // the provider that is answering a request
  var pending: lone Step,       // a step whose calls are not all closed
  var closed: set Call          // calls of `pending` that have a result or a tombstone
}

// The last request: the nodes in it, and, at the moment it is sent, the steps whose signature it has.
one sig Wire { var carries: set Node, var signed: set Step }

pred boundary[n: Node] { n in Step implies no n.calls }

// RFC 1 section 3.1: from the node back to the newest cut, which is included.
fun context[h: Node]: set Node { h.*parent - (h.*parent & Cut).^parent }

// ============================================================================
// 2. Steps
// ============================================================================

pred idle { no Session.streaming and no Session.pending }

pred append[n, after_: Node] {
  n not in Session.nodes
  n.parent = after_
  Session.nodes' = Session.nodes + n
  some Session.branch'
  some Session.branch implies Session.branch' = Session.branch
  no Session.branch implies no Session.heads[Session.branch']
  Session.heads' = Session.heads ++ Session.branch' -> n
}
pred sameGraph {
  Session.nodes' = Session.nodes and Session.heads' = Session.heads and Session.branch' = Session.branch
}
pred sameActive { Session.active' = Session.active }
pred sameWork { Session.streaming' = Session.streaming and Session.pending' = Session.pending }
pred sameWire { Wire.carries' = Wire.carries }

pred prompt[n: Prompt] {
  idle
  append[n, Session.active]
  Session.active' = n
  sameWork and sameWire
}

// After a prompt and after each batch. Asking again from another resting place is not kept out:
// the order of roles is not modelled.
pred request {
  idle
  Session.streaming' = Session.target
  Wire.carries' = context[Session.active]
  Wire.signed' = { s: Step & context[Session.active] | s.label = Session.target }
  no Session.pending'
  sameGraph and sameActive
}

// The stream ends, by itself or by Esc. Calls that had closed are kept, a fragment is dropped.
pred answer[n: Step] {
  some Session.streaming
  append[n, Session.active]
  n.maker = Session.streaming
  n.label = Session.streaming
  no Session.streaming'
  no n.calls implies (Session.active' = n and no Session.pending')
  some n.calls implies (sameActive and Session.pending' = n)
  sameWire
}

// Esc or a failure before anything came.
pred dropStream {
  no Session.streaming'
  Session.pending' = Session.pending
  sameGraph and sameActive and sameWire
}

pred closeBatch[n: Batch] {
  some Session.pending
  Session.pending.calls in Session.closed
  append[n, Session.pending]
  n.results = Session.closed
  Session.active' = n
  no Session.pending' and no Session.streaming'
  sameWire
}

pred goBack {
  Operator.tries = GoBack
  idle
  Operator.aims in Session.nodes
  boundary[Operator.aims]
  Session.active' = Operator.aims
  no Session.branch'
  Session.nodes' = Session.nodes
  Session.heads' = Session.heads
  sameWork and sameWire
}

pred fork[b: Name] {
  Operator.tries = Fork
  idle
  Operator.aims in Session.nodes
  boundary[Operator.aims]
  no Session.heads[b]
  Session.active' = Operator.aims
  Session.branch' = b
  Session.nodes' = Session.nodes
  Session.heads' = Session.heads + b -> Operator.aims
  sameWork and sameWire
}

pred cut[n: Cut] {
  Operator.tries = CutHere
  idle
  append[n, Session.active]
  Session.active' = n
  sameWork and sameWire
}

pred nothing { sameGraph and sameActive and sameWork and sameWire }

// At the same time as any step: calls finish in any order, and Esc closes all that are left.
// `/model` changes the target, also while a provider is answering: `target` is free.
pred callsClose { Session.closed' in Session.pending'.calls }

fact Traces {
  Session.nodes = Root and no Root.parent
  one Session.branch and Session.heads = Session.branch -> Root
  Session.active = Root
  idle
  always {
    callsClose
    request or dropStream or goBack or nothing
      or (some n: Prompt | prompt[n]) or (some n: Step | answer[n])
      or (some n: Batch | closeBatch[n]) or (some n: Cut | cut[n])
      or (some b: Name | fork[b])
  }
}

// ============================================================================
// 3. What must follow
// ============================================================================

pred sends { no Session.streaming and some Session.streaming' }

// O2. In every request, each step with calls is followed by exactly its results, and no result
// stands alone. A provider refuses anything else, and would refuse it at each retry (AH5).
assert EveryRequestPairsCallsWithResults {
  always (sends implies {
    all s: Wire.carries' & Step | some s.calls implies
      (one b: Wire.carries' & Batch | b.parent = s and b.results = s.calls)
    all b: Wire.carries' & Batch | b.parent in Wire.carries' & Step and b.results = b.parent.calls
  })
}

// O2. What a cut took out of the context stays out until the operator goes back to, or forks
// from, a place that is not after the cut: a full context that was cut does not fill up again
// with what was cut.
pred leavesCut[k: Cut] {
  Session.active' != Session.active and Session.nodes' = Session.nodes
  k not in Session.active'.*parent
}
assert WhatWasCutStaysOut {
  all k: Cut | always ((k not in Session.nodes and k in Session.nodes') implies
    after (leavesCut[k] releases (sends implies no Wire.carries' & k.^parent)))
}

// The other direction: nothing leaves the context by itself.
pred moves {
  some Operator.tries
  Session.active' != Session.active or Session.branch' != Session.branch
}
assert NothingElseLeavesTheContext {
  always ((sends and before ((not moves) since sends)) implies Wire.carries in Wire.carries')
}

// O2. An answer is filed after exactly what was asked, whatever the operator did meanwhile. If it
// were not, a later request would show the provider an answer to something else.
assert AnAnswerStaysWithItsRequest {
  always all n: Step & Session.nodes' - Session.nodes | Wire.carries = context[n.parent]
}

// O2. A request carries back a signature if, and only if, its own receiver made it.
assert SignaturesGoBackOnlyToTheirMaker {
  always (sends implies Wire.signed' = { s: Wire.carries' & Step | s.maker = Session.streaming' })
}

// O2. Every place the session has been at stays on some branch.
assert NoPlaceIsLost {
  all n: Node | always (n in Session.nodes implies always n in Session.heads[Name].*parent)
}

check EveryRequestPairsCallsWithResults for 3 but 6 Node, 2 Target, 8..8 steps expect 0
check WhatWasCutStaysOut for 3 but 6 Node, 1 Call, 1 Target, 8..8 steps expect 0
check NothingElseLeavesTheContext for 3 but 5 Node, 1 Call, 2 Target, 8..8 steps expect 0
check AnAnswerStaysWithItsRequest for 3 but 5 Node, 1 Call, 1 Target, 8..8 steps expect 0
check SignaturesGoBackOnlyToTheirMaker for 3 but 6 Node, 1 Call, 8..8 steps expect 0
check NoPlaceIsLost for 3 but 5 Node, 1 Call, 1 Target, 8..8 steps expect 0

// ============================================================================
// 4. Attacks: each is tried, reaches the guard it is named for, and is stopped there
// ============================================================================

pred refused { sameGraph and sameActive }

// Going back to a step whose results come after it.
run Attack_GoBackToACallingStep {
  eventually (idle and Operator.tries = GoBack and Operator.aims in Session.nodes & Step
    and not boundary[Operator.aims] and refused and after eventually sends)
} for 3 but 6 Node, 1..8 steps expect 1

// Going back, or cutting, while calls are open.
run Attack_GoBackWhileABatchIsOpen {
  eventually (some Session.pending and Operator.tries = GoBack and Operator.aims = Root
    and refused and after eventually sends)
} for 3 but 6 Node, 1..8 steps expect 1
run Attack_CutWhileABatchIsOpen {
  eventually (some Session.pending and Operator.tries = CutHere and refused and after
    (some Session.pending and eventually sends))
} for 3 but 6 Node, 1..8 steps expect 1

run Attack_GoBackWhileStreaming {
  eventually (some Session.streaming and Operator.tries = GoBack and Operator.aims = Root
    and Session.active != Root and refused and after eventually (some n: Step | answer[n]))
} for 3 but 6 Node, 1..8 steps expect 1

// The model is changed while the old provider is still answering; its step is filed under it.
run Attack_SwitchWhileStreaming {
  some n: Step | eventually (answer[n] and Session.target != Session.streaming
    and after eventually (sends and n in Wire.carries' and n not in Wire.signed'))
} for 3 but 6 Node, 1..8 steps expect 1

// Two lines from one place: going back and working on keeps the line that was left.
run Attack_GoBackAndOverwrite {
  some disj a, b: Prompt | a.parent = b.parent and eventually (prompt[a] and after eventually
    (goBack and after eventually (prompt[b] and after (a + b in Session.heads[Name].*parent))))
} for 3 but 6 Node, 1..8 steps expect 1

// ============================================================================
// 5. Limits and an example
// ============================================================================

// Going back to before a cut brings back all that was cut, and with it a full context.
run Limit_GoingBackUndoesACut {
  some k: Cut, n: Prompt | n in k.^parent and eventually (k in Session.nodes and n in Session.nodes
    and sends and n in Wire.carries')
} for 3 but 6 Node, 1..8 steps expect 1

// A provider's own earlier signatures are of use again when the operator switches back.
run Example_SwitchAwayAndBack {
  some disj a, b: Step | a.maker != b.maker and eventually (sends and a + b in Wire.carries'
    and Wire.signed' = a)
} for 3 but 6 Node, 1..9 steps expect 1

run Example_CallsCutAndNextPrompt {
  some s: Step | #s.calls = 2 and eventually (sends and s in Wire.carries' and after eventually
    (sends and s not in Wire.carries' and some Cut & Wire.carries'))
} for 3 but 7 Node, 1..10 steps expect 1
