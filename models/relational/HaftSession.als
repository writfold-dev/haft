/*
 * HaftSession.als — Executable Alloy 6.2 relational & multi-step state specification for Haft 1.0.
 *
 * Bounded relational & multi-step state-machine checks (`bounded-model`, via `alloy exec -f`):
 *   1. Append-only Transcript DAG (`DagMonotoneAndReachable`): node monotonicity (`V in V'`),
 *      universal branch-head reachability (`T10`: every node in `V` is covered by `heads` at
 *      every step via eager `detached/<id>` head creation on detached appends), non-destructive
 *      `StepRewind` (preserves all existing `heads`), and `StepFork` (adds a fresh `NamedBranch`).
 *   2. Turn-Boundary Invariant, Mid-Turn `Esc` Cancellation & Monotone `Cut(kappa)` Projection
 *      (`ProjectCtxWellBracketedAndCutSound`): `activeHead` is unconditionally a turn boundary;
 *      `Rewind`, `Fork`, and `CutNode` target only turn boundaries; mid-stream `Esc` discards
 *      unclosed calls (`ModelCancelled`) while mid-batch `Esc` synthesizes an interrupted
 *      tombstone `ToolBatch` closing `inFlightModel`; `projectCtxNodes` stops at the nearest
 *      `CutNode`, excludes 100% of nodes `<= cutAncestor`, and preserves 1-to-1 `Call <-> Result`.
 *   3. `(provider_id, wire_kind)` Wire Emission Isolation (`ProviderSigTupleIsolated`):
 *      wire projection retains `ThoughtSig` iff `(sigProvider, sigWire) == (providerId, wireKind)`
 *      (isolating multi-origin `OpenAiChatWire` endpoints such as `Kimi` vs `Zai`).
 *   4. Subagent Fuel Conservation (`FuelConserved`): reserve/deduct child budget at spawn and
 *      refund unused remainder at settlement so parallel subagents never overspend root fuel.
 *   5. Causal `t_last_empty` Frame-Stamped Consent & Display Lag (`ConsentCausalSafetyAndProgress`):
 *      under `AH1`/`AH3`/`AH6`, acceptance implies `t_phys >= t_glass + delta_settle > t_glass`
 *      (safety) and any settled post-`t_last_empty` answer keystroke is accepted (progress).
 *
 * Calibration (`TAU-A105` Two-Law Soundness):
 *   - Zero inline `Mutant_*` predicates in this file; protocol guards live in step transitions
 *     under `fact SessionTraces` (never baked into static `Node` facts).
 *   - Non-Tautology Probe: stripping `fact SessionTraces` (or all `fact` blocks) flips 5/5
 *     `check` assertions from UNSAT to SAT.
 *   - True Single-Line Perturbation Mutants (`models/relational/mutants/M01..M21_*.als`):
 *     each drops/weakens one guard and executes the byte-identical `assert <Inv>` (`expect 1`).
 */
module HaftSession

open util/ordering[DagStep] as DS
open util/ordering[FuelStep] as FS

// ============================================================================
// 1. Transcript DAG Arena, Providers, Signatures & Context Projection
// ============================================================================

abstract sig ProviderId {}
one sig OpenAI, Anthropic, Kimi, Zai extends ProviderId {}

abstract sig WireKind {}
one sig ResponsesWire, AnthropicWire, OpenAiChatWire extends WireKind {}

sig ProviderTarget {
  providerId: one ProviderId,
  wireKind: one WireKind
}

sig ThoughtSig {
  sigProvider: one ProviderId,
  sigWire: one WireKind
}

sig CallId {}

abstract sig BranchName {}
sig NamedBranch extends BranchName {}
sig DetachedBranch extends BranchName {}

abstract sig Node {
  parent: lone Node,
  sigs: set ThoughtSig
}

sig RootNote, UserPrompt, ModelTextOnly, ModelCancelled extends Node {}

// Calling ModelStep that emitted >= 1 tool calls; NOT a resting turn boundary on its own.
sig ModelWithCalls extends Node {
  emittedCalls: some CallId
}

// ToolBatch (normal completion or synthesized Esc-interrupted tombstone batch); IS a turn boundary.
sig ToolBatch extends Node {
  closedCalls: some CallId,
  isTombstoneBatch: one Int
}

// Compaction Cut(kappa) node; parent == cutAncestor is enforced dynamically by StepCompactCut
// (never baked into static facts so `no_transitions` probes test cut soundness honestly!).
sig CutNode extends Node {
  cutAncestor: one Node
}

fact AcyclicParentGraph {
  no n: Node | n in n.^parent
}

fun ancestors[n: Node]: set Node {
  n.*parent
}

pred isTurnBoundary[n: Node] {
  n not in ModelWithCalls
}

fun cutsOnPath[h: Node]: set CutNode {
  ancestors[h] & CutNode
}

fun projectCtxNodes[h: Node]: set Node {
  ancestors[h] - ((ancestors[h] & CutNode).^parent)
}

// ============================================================================
// 2. Multi-Step Transcript DAG & Wire-Projection Evolution (Including Cancel!)
// ============================================================================

sig DagStep {
  nodes: set Node,
  heads: BranchName -> lone Node,
  activeHead: one Node,
  activeBranch: lone BranchName,
  inFlightModel: lone ModelWithCalls,
  wireTarget: one ProviderTarget,
  emittedWireSigs: set ThoughtSig
}

pred HeadCoversNode[s: DagStep, u: Node] {
  some br: BranchName | some s.heads[br] and u in ancestors[s.heads[br]]
}

// Wire projection filter at each step: retains only `(providerId, wireKind)`-matching signatures
// from the post-cut projected context window of `s.activeHead`.
pred ValidStepWireEmission[s: DagStep] {
  s.emittedWireSigs = {
    sg: (projectCtxNodes[s.activeHead]).sigs |
      sg.sigProvider = (s.wireTarget).providerId and
      sg.sigWire = (s.wireTarget).wireKind
  }
}

// Eager head update on append: advances `s.activeBranch` when on a branch, or eagerly allocates
// a fresh `DetachedBranch` `d` in `sn.heads[d] = newTip` when appending from a detached cursor
// (`no s.activeBranch`) so `T10` (`universal_head_reachability`) holds at every single step!
pred AdvanceOrAllocateBranchHead[s, sn: DagStep, newTip: Node] {
  some s.activeBranch => {
    sn.activeBranch = s.activeBranch
    sn.heads = s.heads ++ (s.activeBranch -> newTip)
  } else {
    some d: DetachedBranch {
      no s.heads[d]
      sn.activeBranch = d
      sn.heads = s.heads ++ (d -> newTip)
    }
  }
}

pred DagInit[s: DagStep] {
  one r: RootNote | one mainBr: NamedBranch {
    no r.parent
    s.nodes = r
    s.heads = mainBr -> r
    s.activeHead = r
    s.activeBranch = mainBr
    no s.inFlightModel
  }
}

pred StepAppendBoundary[s, sn: DagStep, n: Node] {
  no s.inFlightModel
  n in (UserPrompt + ModelTextOnly)
  n not in s.nodes
  n.parent = s.activeHead

  sn.nodes = s.nodes + n
  sn.activeHead = n
  no sn.inFlightModel
  AdvanceOrAllocateBranchHead[s, sn, n]
}

// Mid-stream `Esc` (`StopReason::Cancelled`) before a calling batch starts: discards any unclosed
// `Call` JSON fragment and commits a turn-boundary `ModelCancelled` node with 0 calls.
pred StepCancelMidStream[s, sn: DagStep, n: ModelCancelled] {
  no s.inFlightModel
  n not in s.nodes
  n.parent = s.activeHead

  sn.nodes = s.nodes + n
  sn.activeHead = n
  no sn.inFlightModel
  AdvanceOrAllocateBranchHead[s, sn, n]
}

pred StepOpenCallingModel[s, sn: DagStep, m: ModelWithCalls] {
  no s.inFlightModel
  m not in s.nodes
  m.parent = s.activeHead

  sn.nodes = s.nodes + m
  sn.inFlightModel = m
  // `activeHead` remains at the last completed turn boundary while `m` is in flight!
  sn.activeHead = s.activeHead
  AdvanceOrAllocateBranchHead[s, sn, m]
}

pred StepCloseToolBatch[s, sn: DagStep, b: ToolBatch] {
  some m: s.inFlightModel {
    b not in s.nodes
    b.parent = m
    b.closedCalls = m.emittedCalls
    b.isTombstoneBatch = 0
    sn.nodes = s.nodes + b
    sn.activeHead = b
    no sn.inFlightModel
    sn.activeBranch = s.activeBranch
    all br: BranchName |
      sn.heads[br] = ((s.heads[br] = m) => b else s.heads[br])
  }
}

// Mid-batch `Esc` (`StopReason::Cancelled` while `inFlightModel = m` is awaiting tool completion):
// synthesizes an interrupted tombstone `ToolBatch` closing `m.emittedCalls` into a turn boundary!
pred StepCancelInFlightBatch[s, sn: DagStep, b: ToolBatch] {
  some m: s.inFlightModel {
    b not in s.nodes
    b.parent = m
    b.closedCalls = m.emittedCalls
    b.isTombstoneBatch = 1
    sn.nodes = s.nodes + b
    sn.activeHead = b
    no sn.inFlightModel
    sn.activeBranch = s.activeBranch
    all br: BranchName |
      sn.heads[br] = ((s.heads[br] = m) => b else s.heads[br])
  }
}

pred StepRewind[s, sn: DagStep, target: Node] {
  no s.inFlightModel
  target in s.nodes
  isTurnBoundary[target]

  sn.nodes = s.nodes
  sn.activeHead = target
  no sn.activeBranch
  no sn.inFlightModel
  // Preserves all existing named & detached heads intact without truncation!
  sn.heads = s.heads
}

pred StepFork[s, sn: DagStep, br: NamedBranch, target: Node] {
  no s.inFlightModel
  target in s.nodes
  isTurnBoundary[target]
  no s.heads[br]

  sn.nodes = s.nodes
  sn.activeHead = target
  sn.activeBranch = br
  no sn.inFlightModel
  sn.heads = s.heads ++ (br -> target)
}

pred StepCompactCut[s, sn: DagStep, c: CutNode] {
  no s.inFlightModel
  isTurnBoundary[s.activeHead]
  c not in s.nodes
  c.cutAncestor = s.activeHead
  c.parent = c.cutAncestor

  sn.nodes = s.nodes + c
  sn.activeHead = c
  no sn.inFlightModel
  AdvanceOrAllocateBranchHead[s, sn, c]
}

pred DagStutter[s, sn: DagStep] {
  sn.nodes = s.nodes
  sn.heads = s.heads
  sn.activeHead = s.activeHead
  sn.activeBranch = s.activeBranch
  sn.inFlightModel = s.inFlightModel
}

pred ValidDagStep[s, sn: DagStep] {
  (some n: Node | StepAppendBoundary[s, sn, n])
  or (some n: ModelCancelled | StepCancelMidStream[s, sn, n])
  or (some m: ModelWithCalls | StepOpenCallingModel[s, sn, m])
  or (some b: ToolBatch | StepCloseToolBatch[s, sn, b])
  or (some b: ToolBatch | StepCancelInFlightBatch[s, sn, b])
  or (some target: Node | StepRewind[s, sn, target])
  or (some br: NamedBranch, target: Node | StepFork[s, sn, br, target])
  or (some c: CutNode | StepCompactCut[s, sn, c])
  or DagStutter[s, sn]
}

pred ValidDagTrace {
  DagInit[DS/first]
  all s: DagStep | ValidStepWireEmission[s]
  all s: (DagStep - DS/last) | ValidDagStep[s, s.next]
}

// ============================================================================
// 3. Multi-Step Subagent Fuel Reservation & Refund Evolution
// ============================================================================

sig ChildAgent {}

sig FuelStep {
  rootInitFuel: one Int,
  parentRem: one Int,
  parentConsumed: one Int,
  activeChildren: set ChildAgent,
  childRem: ChildAgent -> lone Int,
  childConsumed: ChildAgent -> one Int
}

pred FuelInit[f: FuelStep] {
  f.rootInitFuel >= 1
  f.rootInitFuel <= 5
  f.parentRem = f.rootInitFuel
  f.parentConsumed = 0
  no f.activeChildren
  no f.childRem
  all c: ChildAgent | f.childConsumed[c] = 0
}

pred StepParentConsume[f, fn: FuelStep] {
  f.parentRem > 0
  fn.rootInitFuel = f.rootInitFuel
  fn.parentRem = minus[f.parentRem, 1]
  fn.parentConsumed = plus[f.parentConsumed, 1]
  fn.activeChildren = f.activeChildren
  fn.childRem = f.childRem
  fn.childConsumed = f.childConsumed
}

pred StepSpawnChild[f, fn: FuelStep, c: ChildAgent, budget: Int] {
  c not in f.activeChildren
  f.childConsumed[c] = 0
  budget > 0
  budget <= f.parentRem

  fn.rootInitFuel = f.rootInitFuel
  fn.parentRem = minus[f.parentRem, budget]
  fn.parentConsumed = f.parentConsumed
  fn.activeChildren = f.activeChildren + c
  fn.childRem = f.childRem ++ (c -> budget)
  fn.childConsumed = f.childConsumed
}

pred StepChildConsume[f, fn: FuelStep, c: ChildAgent] {
  c in f.activeChildren
  f.childRem[c] > 0

  fn.rootInitFuel = f.rootInitFuel
  fn.parentRem = f.parentRem
  fn.parentConsumed = f.parentConsumed
  fn.activeChildren = f.activeChildren
  fn.childRem = f.childRem ++ (c -> minus[f.childRem[c], 1])
  fn.childConsumed = f.childConsumed ++ (c -> plus[f.childConsumed[c], 1])
}

pred StepSettleChild[f, fn: FuelStep, c: ChildAgent] {
  c in f.activeChildren

  fn.rootInitFuel = f.rootInitFuel
  fn.parentRem = plus[f.parentRem, f.childRem[c]]
  fn.parentConsumed = f.parentConsumed
  fn.activeChildren = f.activeChildren - c
  fn.childRem = f.childRem - (c -> Int)
  fn.childConsumed = f.childConsumed
}

pred FuelStutter[f, fn: FuelStep] {
  fn.rootInitFuel = f.rootInitFuel
  fn.parentRem = f.parentRem
  fn.parentConsumed = f.parentConsumed
  fn.activeChildren = f.activeChildren
  fn.childRem = f.childRem
  fn.childConsumed = f.childConsumed
}

pred ValidFuelStep[f, fn: FuelStep] {
  StepParentConsume[f, fn]
  or (some c: ChildAgent, b: Int | StepSpawnChild[f, fn, c, b])
  or (some c: ChildAgent | StepChildConsume[f, fn, c])
  or (some c: ChildAgent | StepSettleChild[f, fn, c])
  or FuelStutter[f, fn]
}

pred ValidFuelTrace {
  FuelInit[FS/first]
  all f: (FuelStep - FS/last) | ValidFuelStep[f, f.next]
}

// ============================================================================
// 4. Causal `t_last_empty` Frame-Stamped Consent & AH6 Display Presentation Lag
// ============================================================================

sig ConsentScenario {
  hasShown: one Int,
  hasGave: one Int,
  tGave: one Int,
  deltaDisp: one Int,
  deltaSettle: one Int,
  tGlass: one Int,
  tLastEmpty: one Int,
  tPhys: one Int,
  accepted: one Int
}

pred OwnerAcceptsAnswer[sc: ConsentScenario] {
  sc.hasShown = 1
  sc.hasGave = 1
  sc.tLastEmpty >= plus[sc.tGave, plus[sc.deltaDisp, sc.deltaSettle]]
}

pred ValidConsentEvaluation[sc: ConsentScenario] {
  sc.hasShown in (0 + 1)
  sc.hasGave in (0 + 1)
  sc.accepted in (0 + 1)
  sc.tGave >= 0 and sc.tGave <= 2
  sc.deltaDisp >= 1 and sc.deltaDisp <= 2
  sc.deltaSettle >= 1 and sc.deltaSettle <= 2
  // AH6: display pixels appear on glass within deltaDisp of writer flush tGave.
  sc.tGlass >= sc.tGave
  sc.tGlass <= plus[sc.tGave, sc.deltaDisp]
  // AH1 + AH3: tLastEmpty sampled before last empty poll(0) == 0 is a lower bound on tPhys!
  sc.tLastEmpty >= 0
  sc.tLastEmpty <= sc.tPhys
  // Owner reducer acceptance decision:
  (sc.accepted = 1) <=> OwnerAcceptsAnswer[sc]
}

fact SessionTraces {
  ValidDagTrace
  ValidFuelTrace
  all sc: ConsentScenario | ValidConsentEvaluation[sc]
}

// ============================================================================
// 5. Positive Soundness Assertions (ALL 5 MUST BE UNSAT -> expect 0)
// ============================================================================

assert DagMonotoneAndReachable {
  all s: (DagStep - DS/last) {
    s.nodes in (s.next).nodes
    (some target: Node | StepRewind[s, s.next, target]) =>
      (all br: BranchName | (s.next).heads[br] = s.heads[br])
  }
  all s: DagStep, u: s.nodes | HeadCoversNode[s, u]
}
check DagMonotoneAndReachable for 4 but 5 DagStep, 1 FuelStep, 3 BranchName, 1 CallId, 1 ConsentScenario, 4 Int expect 0

assert ProjectCtxWellBracketedAndCutSound {
  // Unconditional resting turn-boundary invariant on `activeHead` (even while `inFlightModel` streams!):
  all s: DagStep | isTurnBoundary[s.activeHead]

  all s: DagStep | no s.inFlightModel => {
    all br: BranchName | some s.heads[br] => isTurnBoundary[s.heads[br]]

    all h: (s.activeHead + s.heads[BranchName]) {
      let proj = projectCtxNodes[h] {
        proj in s.nodes
        lone (proj & CutNode)
        all c: cutsOnPath[h] | no (proj & ancestors[c.cutAncestor])
        all m: (proj & ModelWithCalls) | one b: (proj & ToolBatch) | b.parent = m and b.closedCalls = m.emittedCalls
        all b: (proj & ToolBatch) | b.parent in (proj & ModelWithCalls)
      }
    }
  }
}
check ProjectCtxWellBracketedAndCutSound for 5 but 5 DagStep, 1 FuelStep, 3 BranchName, 2 CallId, 1 ThoughtSig, 1 ConsentScenario, 4 Int expect 0

assert ProviderSigTupleIsolated {
  all s: DagStep {
    all sg: s.emittedWireSigs |
      sg in (projectCtxNodes[s.activeHead]).sigs and
      sg.sigProvider = (s.wireTarget).providerId and
      sg.sigWire = (s.wireTarget).wireKind
    all sg: (projectCtxNodes[s.activeHead]).sigs |
      (sg.sigProvider = (s.wireTarget).providerId and sg.sigWire = (s.wireTarget).wireKind)
        => sg in s.emittedWireSigs
  }
}
check ProviderSigTupleIsolated for 4 but 3 DagStep, 1 FuelStep, 2 BranchName, 1 CallId, 1 ConsentScenario, 4 Int expect 0

assert FuelConserved {
  all f: FuelStep {
    f.parentRem >= 0
    f.parentConsumed >= 0
    all c: f.activeChildren | f.childRem[c] >= 0
    all c: ChildAgent | f.childConsumed[c] >= 0
    plus[
      plus[f.parentRem, f.parentConsumed],
      plus[
        (sum c: f.activeChildren | f.childRem[c]),
        (sum c: ChildAgent | f.childConsumed[c])
      ]
    ] = f.rootInitFuel
  }
}
check FuelConserved for 4 but 5 FuelStep, 1 DagStep, 2 ChildAgent, 1 ConsentScenario, 4 Int expect 0

assert ConsentCausalSafetyAndProgress {
  all sc: ConsentScenario {
    // Safety: accepted answer occurred strictly after pixels appeared on glass + settle window
    (sc.accepted = 1) => (
      sc.hasShown = 1 and
      sc.hasGave = 1 and
      sc.tPhys >= plus[sc.tGlass, sc.deltaSettle] and
      sc.tPhys > sc.tGlass
    )
    // Progress: a settled keystroke whose pre-empty-poll timestamp cleared disp + settle is never falsely dropped
    (sc.hasShown = 1 and sc.hasGave = 1 and
     sc.tLastEmpty >= plus[sc.tGave, plus[sc.deltaDisp, sc.deltaSettle]])
      => (sc.accepted = 1)
  }
}
check ConsentCausalSafetyAndProgress for 3 but 1 DagStep, 1 FuelStep, 2 ConsentScenario, 4 Int expect 0

// ============================================================================
// 6. Non-Vacuity HappyPath Witnesses (ALL 3 MUST BE SAT -> expect 1)
// ============================================================================

run HappyPathDagCutAndRewind {
  some s: (DagStep - DS/last), m: ModelWithCalls | StepOpenCallingModel[s, s.next, m]
  some s: (DagStep - DS/last), b: ToolBatch | StepCloseToolBatch[s, s.next, b]
  some s: (DagStep - DS/last), t: Node | StepRewind[s, s.next, t]
  some s: (DagStep - DS/last), n: Node | no s.activeBranch and StepAppendBoundary[s, s.next, n]
  some s: (DagStep - DS/last), c: CutNode | StepCompactCut[s, s.next, c]
  no (DS/last).inFlightModel
} for 6 but 6 DagStep, 1 FuelStep, 3 BranchName, 1 CallId, 1 ThoughtSig, 1 ConsentScenario, 4 Int expect 1

run HappyPathMidTurnCancelAndFork {
  some s: (DagStep - DS/last), n: ModelCancelled | StepCancelMidStream[s, s.next, n]
  some s: (DagStep - DS/last), m: ModelWithCalls | StepOpenCallingModel[s, s.next, m]
  some s: (DagStep - DS/last), b: ToolBatch | StepCancelInFlightBatch[s, s.next, b]
  some s: (DagStep - DS/last), br: NamedBranch, t: Node | StepFork[s, s.next, br, t]
  some s: DagStep | some s.emittedWireSigs
} for 6 but 6 DagStep, 1 FuelStep, 3 BranchName, 1 CallId, 2 ThoughtSig, 1 ConsentScenario, 4 Int expect 1

run HappyPathFuelAndConsent {
  some f: (FuelStep - FS/last), c: ChildAgent, b: Int | StepSpawnChild[f, f.next, c, b]
  some f: (FuelStep - FS/last), c: ChildAgent | StepChildConsume[f, f.next, c]
  some f: (FuelStep - FS/last), c: ChildAgent | StepSettleChild[f, f.next, c]
  some sc: ConsentScenario | sc.accepted = 1
} for 3 but 4 FuelStep, 1 DagStep, 2 ChildAgent, 1 ConsentScenario, 4 Int expect 1
