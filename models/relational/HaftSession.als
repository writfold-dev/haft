/*
 * HaftSession.als — Executable Alloy 6.2 relational & multi-step state specification for Haft 1.0.
 *
 * Mechanically checks (via `/home/tarek/.local/bin/alloy exec -f`) the five core relational
 * and multi-step invariants of Haft across bounded traces:
 *   1. Append-only Transcript DAG: node monotonicity (V in V'), universal branch-head reachability,
 *      and exact distinction between Rewind (moves activeHead := target without mutating existing
 *      named heads, archiving detached tips if uncovered) vs Fork (creates a new named branch head).
 *   2. Turn-Boundary Invariant & Monotone Cut(kappa) Context Projection: Rewind, Fork, and CutNode
 *      may target only completed turn-boundary nodes (never a bare calling ModelWithCalls separated
 *      from its ToolBatch); projectCtx stops at the nearest CutNode (parent = cutAncestor), excludes
 *      100% of nodes <= cutAncestor, and preserves exact 1-to-1 Call <-> Result bracketing (A3).
 *   3. (provider_id, wire_kind) ProviderSig Tuple Isolation: multi-origin endpoints sharing a wire
 *      dialect (e.g. Kimi vs Z.ai on OpenAiChat) never leak opaque signatures across origins (A5).
 *   4. Subagent Fuel Conservation: reserve/deduct child budget at spawn and refund unused remainder
 *      at settlement so parallel children can never overspend root fuel (C8).
 *   5. Causal t_last_empty Frame-Stamped Consent (iff) & Display Lag (AH6): answerAccepted holds iff
 *      shown & gave & t_last_empty >= t_gave + (delta_disp + delta_settle), guaranteeing t_phys > t_glass.
 *
 * Calibration summary:
 *   - Positive assertions (all 5 must be UNSAT / expect 0):
 *       1. DagMonotoneAndReachable
 *       2. ProjectCtxWellBracketedAndCutSound
 *       3. ProviderSigTupleIsolated
 *       4. FuelConserved
 *       5. ConsentBidirectionalAndAfterGlass
 *   - Non-vacuity HappyPath probes (must be SAT / expect 1):
 *       * HappyPathDagAndCut
 *       * HappyPathFuelAndConsent
 *   - Negative-control mutants (all 5 must be SAT / expect 1 counterexample found):
 *       1. Mutant_RewindOverwritesBranchHead
 *       2. Mutant_CutOrRewindOnBareCallingModel
 *       3. Mutant_WireKindOnlySigFilter
 *       4. Mutant_CheckFuelWithoutSpawnDeduct
 *       5. Mutant_UpperBoundPollTimestampHijack
 */
module HaftSession

open util/ordering[DagStep] as DS
open util/ordering[FuelStep] as FS

// ============================================================================
// 1. Transcript DAG, Providers, Signatures & Context Projection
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

sig RootNote, UserPrompt, ModelTextOnly extends Node {}

// ModelStep that emitted >= 1 tool calls; NOT a resting turn boundary on its own!
sig ModelWithCalls extends Node {
  emittedCalls: some CallId
}

// ToolBatch closing the exact calls of its parent ModelWithCalls; IS a turn boundary.
sig ToolBatch extends Node {
  closedCalls: some CallId
}

// Compaction Cut(kappa) node: parent equals cutAncestor (the sealed turn boundary).
sig CutNode extends Node {
  cutAncestor: one Node
}

fact StaticNodeStructure {
  // Acyclic parent forest; only RootNote lacks a parent.
  no n: Node | n in n.^parent
  all n: Node | (n in RootNote) <=> (no n.parent)

  // Every ToolBatch sits directly under a ModelWithCalls and closes its exact call set.
  all b: ToolBatch {
    b.parent in ModelWithCalls
    b.closedCalls = (b.parent).emittedCalls
  }

  // Every CutNode's parent is its sealed cutAncestor.
  all c: CutNode | c.parent = c.cutAncestor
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

// Monotone one-way context projection project_ctx(G, h):
// Because ancestors[h] is a linear parent chain and c.parent = c.cutAncestor,
// subtracting (cutsOnPath[h]).^parent stops at the nearest (newest) CutNode c on ancestors[h],
// keeping c + every node strictly newer than c while excluding 100% of ancestors[c.cutAncestor]
// (including any older CutNodes). When no CutNode lies on ancestors[h], returns ancestors[h].
fun projectCtxNodes[h: Node]: set Node {
  ancestors[h] - ((ancestors[h] & CutNode).^parent)
}

// Strict tuple filter on (provider_id, wire_kind).
fun retainedSigs[n: Node, target: ProviderTarget]: set ThoughtSig {
  { sg: n.sigs | sg.sigProvider = target.providerId and sg.sigWire = target.wireKind }
}

// ============================================================================
// 2. Multi-Step Transcript DAG Evolution (Append, Call/Batch, Rewind, Fork, Cut)
// ============================================================================

sig DagStep {
  nodes: set Node,
  heads: BranchName -> lone Node,
  activeHead: one Node,
  activeBranch: lone BranchName,
  inFlightModel: lone ModelWithCalls
}

pred HeadCoversNode[s: DagStep, u: Node] {
  some br: BranchName | some s.heads[br] and u in ancestors[s.heads[br]]
}

pred ArchiveDetachedIfUncovered[s, sn: DagStep, extraChanged: set BranchName] {
  HeadCoversNode[s, s.activeHead] => {
    all br: (BranchName - extraChanged) | sn.heads[br] = s.heads[br]
  } else {
    some d: (DetachedBranch - extraChanged) {
      no s.heads[d]
      sn.heads[d] = s.activeHead
      all br: (BranchName - extraChanged - d) | sn.heads[br] = s.heads[br]
    }
  }
}

pred DagInit[s: DagStep] {
  one r: RootNote | one mainBr: NamedBranch {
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

  some s.activeBranch => {
    sn.activeBranch = s.activeBranch
    sn.heads = s.heads ++ (s.activeBranch -> n)
  } else {
    some d: DetachedBranch {
      no s.heads[d]
      sn.activeBranch = d
      ArchiveDetachedIfUncovered[s, sn, d]
      sn.heads[d] = n
    }
  }
}

pred StepOpenCallingModel[s, sn: DagStep, m: ModelWithCalls] {
  no s.inFlightModel
  m not in s.nodes
  m.parent = s.activeHead

  sn.nodes = s.nodes + m
  sn.inFlightModel = m
  sn.activeHead = s.activeHead

  some s.activeBranch => {
    sn.activeBranch = s.activeBranch
    sn.heads = s.heads ++ (s.activeBranch -> m)
  } else {
    some d: DetachedBranch {
      no s.heads[d]
      sn.activeBranch = d
      ArchiveDetachedIfUncovered[s, sn, d]
      sn.heads[d] = m
    }
  }
}

pred StepCloseToolBatch[s, sn: DagStep, b: ToolBatch] {
  some m: s.inFlightModel {
    b not in s.nodes
    b.parent = m
    sn.nodes = s.nodes + b
    sn.activeHead = b
    no sn.inFlightModel
    some br: BranchName | s.heads[br] = m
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
  ArchiveDetachedIfUncovered[s, sn, none]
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
  ArchiveDetachedIfUncovered[s, sn, br]
  sn.heads[br] = target
}

pred StepCompactCut[s, sn: DagStep, c: CutNode] {
  no s.inFlightModel
  isTurnBoundary[s.activeHead]
  c not in s.nodes
  c.cutAncestor = s.activeHead

  sn.nodes = s.nodes + c
  sn.activeHead = c
  no sn.inFlightModel

  some s.activeBranch => {
    sn.activeBranch = s.activeBranch
    sn.heads = s.heads ++ (s.activeBranch -> c)
  } else {
    some d: DetachedBranch {
      no s.heads[d]
      sn.activeBranch = d
      ArchiveDetachedIfUncovered[s, sn, d]
      sn.heads[d] = c
    }
  }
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
  or (some m: ModelWithCalls | StepOpenCallingModel[s, sn, m])
  or (some b: ToolBatch | StepCloseToolBatch[s, sn, b])
  or (some target: Node | StepRewind[s, sn, target])
  or (some br: NamedBranch, target: Node | StepFork[s, sn, br, target])
  or (some c: CutNode | StepCompactCut[s, sn, c])
  or DagStutter[s, sn]
}

pred ValidDagTrace {
  DagInit[DS/first]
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

// Reserve child budget immediately at spawn!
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

// Refund unused child remainder on settlement!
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
// 4. Causal t_last_empty Frame-Stamped Consent & AH6 Display Presentation Lag
// ============================================================================

sig ConsentScenario {
  hasShown: one Int,
  hasGave: one Int,
  tGave: one Int,
  deltaDisp: one Int,
  deltaSettle: one Int,
  tGlass: one Int,
  tLastEmpty: one Int,
  tPhys: one Int
}

pred PhysicalConsentAssumptions[sc: ConsentScenario] {
  sc.hasShown in (0 + 1)
  sc.hasGave in (0 + 1)
  sc.tGave >= 0 and sc.tGave <= 2
  sc.deltaDisp >= 1 and sc.deltaDisp <= 2
  sc.deltaSettle >= 1 and sc.deltaSettle <= 2
  // AH6: display pixels appear on glass within deltaDisp of writer flush tGave.
  sc.tGlass >= sc.tGave
  sc.tGlass <= plus[sc.tGave, sc.deltaDisp]
  // B7 / AH1 + AH3: tLastEmpty sampled before last empty poll(0) == 0 is a lower bound on tPhys!
  sc.tLastEmpty >= 0
  sc.tLastEmpty <= sc.tPhys
}

pred OwnerAcceptsAnswer[sc: ConsentScenario] {
  sc.hasShown = 1
  sc.hasGave = 1
  sc.tLastEmpty >= plus[sc.tGave, plus[sc.deltaDisp, sc.deltaSettle]]
}

// ============================================================================
// 5. Positive Soundness Assertions (All 5 Must Verify UNSAT / expect 0)
// ============================================================================

assert DagMonotoneAndReachable {
  ValidDagTrace => {
    all s: (DagStep - DS/last) {
      s.nodes in (s.next).nodes
      (some target: Node | StepRewind[s, s.next, target]) =>
        (all br: NamedBranch | (s.next).heads[br] = s.heads[br])
    }
    all s: DagStep, u: s.nodes | HeadCoversNode[s, u]
  }
}
check DagMonotoneAndReachable for 4 but 4 DagStep, 1 FuelStep, 3 BranchName, 2 CallId, 4 Int expect 0

assert ProjectCtxWellBracketedAndCutSound {
  ValidDagTrace => {
    all s: DagStep | no s.inFlightModel => {
      isTurnBoundary[s.activeHead]
      all br: BranchName | some s.heads[br] => isTurnBoundary[s.heads[br]]

      all h: (s.activeHead + s.heads[BranchName]) {
        let proj = projectCtxNodes[h] {
          proj in s.nodes
          // At most one CutNode (the nearest cut) ever survives into proj, and 0 nodes <= its cutAncestor survive!
          lone (proj & CutNode)
          all c: (cutsOnPath[h]) | no (proj & ancestors[c.cutAncestor])
          // Zero orphaned tool_use: every calling ModelWithCalls in proj has its closing ToolBatch in proj.
          all m: (proj & ModelWithCalls) | one b: (proj & ToolBatch) | b.parent = m and b.closedCalls = m.emittedCalls
          // Zero orphaned tool_result: every ToolBatch in proj has its parent ModelWithCalls in proj.
          all b: (proj & ToolBatch) | b.parent in (proj & ModelWithCalls)
        }
      }
    }
  }
}
check ProjectCtxWellBracketedAndCutSound for 5 but 5 DagStep, 1 FuelStep, 3 BranchName, 2 CallId, 1 ThoughtSig, 4 Int expect 0

assert ProviderSigTupleIsolated {
  all n: Node, t: ProviderTarget, sg: ThoughtSig |
    (sg in retainedSigs[n, t]) <=>
      (sg in n.sigs and sg.sigProvider = t.providerId and sg.sigWire = t.wireKind)
}
check ProviderSigTupleIsolated for 4 but 1 DagStep, 1 FuelStep, 4 Int expect 0

assert FuelConserved {
  ValidFuelTrace => {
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
}
check FuelConserved for 4 but 5 FuelStep, 1 DagStep, 2 ChildAgent, 4 Int expect 0

assert ConsentBidirectionalAndAfterGlass {
  all sc: ConsentScenario | PhysicalConsentAssumptions[sc] => {
    (OwnerAcceptsAnswer[sc] <=>
      (sc.hasShown = 1 and sc.hasGave = 1 and sc.tLastEmpty >= plus[sc.tGave, plus[sc.deltaDisp, sc.deltaSettle]]))
    OwnerAcceptsAnswer[sc] => (sc.tPhys >= plus[sc.tGlass, sc.deltaSettle] and sc.tPhys > sc.tGlass)
  }
}
check ConsentBidirectionalAndAfterGlass for 3 but 1 DagStep, 1 FuelStep, 4 Int expect 0

// ============================================================================
// 6. Non-Vacuity HappyPath Probes (Both Must Verify SAT / expect 1)
// ============================================================================

pred HappyPathDagAndCut {
  ValidDagTrace
  some s: (DagStep - DS/last), m: ModelWithCalls | StepOpenCallingModel[s, s.next, m]
  some s: (DagStep - DS/last), b: ToolBatch | StepCloseToolBatch[s, s.next, b]
  some s: (DagStep - DS/last), br: NamedBranch, t: Node | StepFork[s, s.next, br, t]
  some s: (DagStep - DS/last), t: Node | StepRewind[s, s.next, t]
  some s: (DagStep - DS/last), c: CutNode | StepCompactCut[s, s.next, c]
  no (DS/last).inFlightModel
}
run HappyPathDagAndCut for 5 but 6 DagStep, 1 FuelStep, 3 BranchName, 1 CallId, 1 ThoughtSig, 4 Int expect 1

pred HappyPathFuelAndConsent {
  ValidFuelTrace
  some f: (FuelStep - FS/last), c: ChildAgent, b: Int | StepSpawnChild[f, f.next, c, b]
  some f: (FuelStep - FS/last), c: ChildAgent | StepChildConsume[f, f.next, c]
  some f: (FuelStep - FS/last), c: ChildAgent | StepSettleChild[f, f.next, c]
  some sc: ConsentScenario | PhysicalConsentAssumptions[sc] and OwnerAcceptsAnswer[sc]
}
run HappyPathFuelAndConsent for 3 but 4 FuelStep, 1 DagStep, 2 ChildAgent, 1 ConsentScenario, 4 Int expect 1

// ============================================================================
// 7. Planted Negative-Control Mutants (All 5 Must Verify SAT / expect 1)
// ============================================================================

pred BrokenRewindOverwritesHead[s, sn: DagStep, target: Node] {
  no s.inFlightModel
  some s.activeBranch
  target in s.nodes
  isTurnBoundary[target]
  sn.nodes = s.nodes
  sn.activeHead = target
  sn.activeBranch = s.activeBranch
  no sn.inFlightModel
  sn.heads = s.heads ++ (s.activeBranch -> target) // BUG: overwrites branch tip, orphaning descendants!
}

assert Mutant_RewindOverwritesBranchHead {
  (DagInit[DS/first] and all s: (DagStep - DS/last) |
    (ValidDagStep[s, s.next] or (some t: Node | BrokenRewindOverwritesHead[s, s.next, t])))
  => (all s: DagStep, u: s.nodes | HeadCoversNode[s, u])
}
check Mutant_RewindOverwritesBranchHead for 4 but 4 DagStep, 1 FuelStep, 2 BranchName, 4 Int expect 1

pred BrokenRewindAllowsBareCall[s, sn: DagStep, target: Node] {
  target in (s.nodes & ModelWithCalls) // BUG: missing isTurnBoundary[target]!
  sn.nodes = s.nodes
  sn.activeHead = target
  no sn.activeBranch
  no sn.inFlightModel
  sn.heads = s.heads
}

assert Mutant_CutOrRewindOnBareCallingModel {
  (DagInit[DS/first] and all s: (DagStep - DS/last) |
    (ValidDagStep[s, s.next] or (some t: Node | BrokenRewindAllowsBareCall[s, s.next, t])))
  => (all s: DagStep | no s.inFlightModel =>
        (let proj = projectCtxNodes[s.activeHead] |
          all m: (proj & ModelWithCalls) | one b: (proj & ToolBatch) | b.parent = m))
}
check Mutant_CutOrRewindOnBareCallingModel for 4 but 4 DagStep, 1 FuelStep, 2 BranchName, 1 CallId, 4 Int expect 1

fun brokenWireOnlySigs[n: Node, target: ProviderTarget]: set ThoughtSig {
  { sg: n.sigs | sg.sigWire = target.wireKind } // BUG: ignores providerId!
}

assert Mutant_WireKindOnlySigFilter {
  all n: Node, t: ProviderTarget, sg: ThoughtSig |
    (sg in brokenWireOnlySigs[n, t]) => (sg.sigProvider = t.providerId)
}
check Mutant_WireKindOnlySigFilter for 3 but 1 DagStep, 1 FuelStep, 4 Int expect 1

pred BrokenSpawnNoDeduct[f, fn: FuelStep, c: ChildAgent, budget: Int] {
  c not in f.activeChildren
  f.childConsumed[c] = 0
  budget > 0
  budget <= f.parentRem
  fn.rootInitFuel = f.rootInitFuel
  fn.parentRem = f.parentRem // BUG: failed to reserve/deduct budget at spawn!
  fn.parentConsumed = f.parentConsumed
  fn.activeChildren = f.activeChildren + c
  fn.childRem = f.childRem ++ (c -> budget)
  fn.childConsumed = f.childConsumed
}

assert Mutant_CheckFuelWithoutSpawnDeduct {
  (FuelInit[FS/first] and all f: (FuelStep - FS/last) |
    (ValidFuelStep[f, f.next] or (some c: ChildAgent, b: Int | BrokenSpawnNoDeduct[f, f.next, c, b])))
  => (all f: FuelStep |
        plus[(sum c: f.activeChildren | f.childRem[c]), f.parentRem] <= f.rootInitFuel)
}
check Mutant_CheckFuelWithoutSpawnDeduct for 3 but 4 FuelStep, 1 DagStep, 2 ChildAgent, 4 Int expect 1

assert Mutant_UpperBoundPollTimestampHijack {
  all sc: ConsentScenario |
    (sc.hasShown = 1 and sc.hasGave = 1
     and sc.tGave >= 1 and sc.deltaDisp = 1 and sc.deltaSettle = 1
     and sc.tGlass = plus[sc.tGave, sc.deltaDisp]
     and sc.tPhys >= 0
     and sc.tLastEmpty >= sc.tPhys // BUG: upper-bound post-wakeup poll timestamp!
     and OwnerAcceptsAnswer[sc])
    => (sc.tPhys > sc.tGlass)
}
check Mutant_UpperBoundPollTimestampHijack for 3 but 1 ConsentScenario, 1 DagStep, 1 FuelStep, 4 Int expect 1
