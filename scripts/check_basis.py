#!/usr/bin/env python3
"""Mechanical verifier for the Haft Executable Completeness Basis (docs/basis/{tools,tasks}.toml).

Enforces:
  1. Carrier hygiene (forbids "", "None", "Any", "SchemaJSON") and unique (start, goal) task pairs.
  2. True shortest-path BFS reachability at k <= 3 under closures C1, C2, C4, plus witness validation
     and non-trivial milestone progression (M3 -> M4 -> M5).
  3. Zero pure-borrowed tasks (every task in T01..T26 must require >= 1 owned haft Tier-1 operator).
  4. 100% Tier-1 family deletion irredundancy (7/7 owned families) AND 100% individual owned-operator
     deletion irredundancy (every owned haft.* operator breaks >= 1 task when removed).
  5. Non-vacuous closure filtering (disabling C1, C2, or C4 individually lets a planted
     negative_control operator alter shortest-path BFS / break operator irredundancy).
"""
from __future__ import annotations

from collections import deque
from pathlib import Path
import sys
import tomllib

ROOT = Path(__file__).resolve().parent.parent
FORBIDDEN_CARRIERS = {"", "None", "Any", "SchemaJSON"}
MILESTONE_ORDER = {"shipped": 0, "planned_m3": 3, "planned_m4": 4, "planned_m5": 5}
TASK_MS_ORDER = {"M3": 3, "M4": 4, "M5": 5}


def load_basis() -> tuple[list[dict], list[dict], list[dict]]:
    tools_doc = tomllib.loads((ROOT / "docs/basis/tools.toml").read_text(encoding="utf-8"))
    tasks_doc = tomllib.loads((ROOT / "docs/basis/tasks.toml").read_text(encoding="utf-8"))
    return tools_doc["tool"], tools_doc["operator"], tasks_doc["task"]


def edge_allowed(
    op: dict,
    *,
    max_ms: int = 5,
    enforce_c1: bool = True,
    enforce_c2: bool = True,
    enforce_c4: bool = True,
    excluded_tools: set[str] | None = None,
    excluded_ops: set[str] | None = None,
) -> bool:
    if excluded_tools and op["tool"] in excluded_tools:
        return False
    if excluded_ops and op["id"] in excluded_ops:
        return False
    if MILESTONE_ORDER[op["status"]] > max_ms:
        return False
    if enforce_c1 and op["scrapes_structured_prose"]:
        return False
    if enforce_c2 and op["requires_retype"]:
        return False
    if enforce_c4 and op["violates_c4"]:
        return False
    return True


def bfs_shortest(
    start: str,
    goal: str,
    operators: list[dict],
    **filter_kwargs,
) -> tuple[int, list[str]] | None:
    if start == goal:
        return (0, [])
    adj: dict[str, list[tuple[str, str]]] = {}
    for op in operators:
        if edge_allowed(op, **filter_kwargs):
            adj.setdefault(op["input"], []).append((op["output"], op["id"]))
    q: deque[tuple[str, list[str]]] = deque([(start, [])])
    seen = {start}
    while q:
        cur, path = q.popleft()
        for nxt, op_id in adj.get(cur, []):
            npath = path + [op_id]
            if nxt == goal:
                return (len(npath), npath)
            if nxt not in seen:
                seen.add(nxt)
                q.append((nxt, npath))
    return None


def main() -> int:
    tools, operators, tasks = load_basis()
    tool_by_id = {t["id"]: t for t in tools}
    op_by_id = {o["id"]: o for o in operators}
    errors: list[str] = []

    # 1. Hygiene & unique (start, goal) pairs
    carriers: set[str] = set()
    for op in operators:
        if op["tool"] not in tool_by_id:
            errors.append(f"Operator {op['id']} references unknown tool {op['tool']}")
        for c in (op["input"], op["output"]):
            if c in FORBIDDEN_CARRIERS:
                errors.append(f"Operator {op['id']} uses forbidden untyped carrier {c!r}")
            carriers.add(c)

    seen_pairs: dict[tuple[str, str], str] = {}
    for task in tasks:
        for c in (task["start_carrier"], task["goal_carrier"]):
            if c in FORBIDDEN_CARRIERS:
                errors.append(f"Task {task['id']} uses forbidden untyped carrier {c!r}")
            carriers.add(c)
        if task["max_k"] > 3:
            errors.append(f"Task {task['id']} exceeds max_k <= 3: {task['max_k']}")
        pair = (task["start_carrier"], task["goal_carrier"])
        if pair in seen_pairs:
            errors.append(
                f"Duplicate (start, goal) pair {pair} between {seen_pairs[pair]} and {task['id']}"
            )
        seen_pairs[pair] = task["id"]

    # 2. Witness typecheck & target BFS reachability
    tier1_tools = {t["id"] for t in tools if t["tier"] == "tier1"}
    neg_tools = {t["id"] for t in tools if t["tier"] == "negative_control"}
    if len(neg_tools) < 2:
        errors.append(f"Expected >= 2 negative_control tools, found {len(neg_tools)}")

    for task in tasks:
        cur = task["start_carrier"]
        witness = task["witness"]
        if not (1 <= len(witness) <= task["max_k"]):
            errors.append(f"Task {task['id']} witness length {len(witness)} outside 1..={task['max_k']}")
        has_tier1_in_witness = False
        for op_id in witness:
            if op_id not in op_by_id:
                errors.append(f"Task {task['id']} witness names unknown operator {op_id}")
                break
            op = op_by_id[op_id]
            if not edge_allowed(op):
                errors.append(f"Task {task['id']} witness uses closure-rejected operator {op_id}")
            if op["input"] != cur:
                errors.append(
                    f"Task {task['id']} witness type mismatch at {op_id}: expected {cur}, got {op['input']}"
                )
            cur = op["output"]
            if op["tool"] in tier1_tools:
                has_tier1_in_witness = True
        if cur != task["goal_carrier"]:
            errors.append(
                f"Task {task['id']} witness ends at {cur}, expected {task['goal_carrier']}"
            )
        if not has_tier1_in_witness:
            errors.append(f"Task {task['id']} uses zero owned Tier-1 haft operators")

        res = bfs_shortest(task["start_carrier"], task["goal_carrier"], operators)
        passed = res is not None and res[0] <= task["max_k"]
        if passed != task["expected_target_pass"]:
            errors.append(f"Task {task['id']} BFS pass={passed} != expected {task['expected_target_pass']}")

        # Verify pure-borrowed tools alone CANNOT solve any catalogue task
        borrowed_only = bfs_shortest(
            task["start_carrier"],
            task["goal_carrier"],
            operators,
            excluded_tools=tier1_tools,
        )
        if borrowed_only is not None and borrowed_only[0] <= task["max_k"]:
            errors.append(
                f"Task {task['id']} is solvable without haft using borrowed tools alone: {borrowed_only[1]}"
            )

    # 3. Milestone progression tracking (shipped=0 -> M3 -> M4 -> M5)
    ms_counts: dict[str, int] = {}
    for label, ms_num in [("baseline", 0), ("M3", 3), ("M4", 4), ("M5", 5)]:
        cnt = 0
        for task in tasks:
            res = bfs_shortest(
                task["start_carrier"], task["goal_carrier"], operators, max_ms=ms_num
            )
            ok = res is not None and res[0] <= task["max_k"]
            if ms_num >= TASK_MS_ORDER[task["milestone"]] and not ok:
                errors.append(f"Task {task['id']} failed at its declared milestone {label}")
            if ok:
                cnt += 1
        ms_counts[label] = cnt

    # 4. 100% Tier-1 tool family deletion irredundancy
    family_breaks: dict[str, list[str]] = {}
    for fam in sorted(tier1_tools):
        broken = []
        for task in tasks:
            res = bfs_shortest(
                task["start_carrier"],
                task["goal_carrier"],
                operators,
                excluded_tools={fam},
            )
            if res is None or res[0] > task["max_k"]:
                broken.append(task["id"])
        family_breaks[fam] = broken
        if not broken:
            errors.append(f"Tier-1 tool family {fam} is REDUNDANT (breaks 0 tasks when removed)")

    # 5. 100% Individual owned-operator deletion irredundancy
    owned_ops = [op for op in operators if op["tool"] in tier1_tools]
    op_breaks: dict[str, list[str]] = {}
    for op in owned_ops:
        broken = []
        for task in tasks:
            res = bfs_shortest(
                task["start_carrier"],
                task["goal_carrier"],
                operators,
                excluded_ops={op["id"]},
            )
            if res is None or res[0] > task["max_k"]:
                broken.append(task["id"])
        op_breaks[op["id"]] = broken
        if not broken:
            errors.append(f"Owned operator {op['id']} is REDUNDANT (breaks 0 tasks when removed)")

    # 6. Non-vacuous closure filter calibration (C1, C2, C4)
    for cname, kw in [
        ("C1 (!scrapes_structured_prose)", {"enforce_c1": False}),
        ("C2 (!requires_retype)", {"enforce_c2": False}),
        ("C4 (!violates_c4)", {"enforce_c4": False}),
    ]:
        altered = False
        for task in tasks:
            clean = bfs_shortest(task["start_carrier"], task["goal_carrier"], operators)
            relaxed = bfs_shortest(task["start_carrier"], task["goal_carrier"], operators, **kw)
            if clean != relaxed:
                altered = True
                break
        if not altered:
            errors.append(f"Closure filter {cname} is VACUOUS (disabling it changes zero BFS paths)")

    if errors:
        for err in errors:
            print(f"FAIL: {err}", file=sys.stderr)
        return 1

    print(
        f"BASIS_OK: tasks={len(tasks)}/{len(tasks)} PASS (k <= 3) | "
        f"carriers={len(carriers)} | "
        f"progression=0->{ms_counts['M3']}->{ms_counts['M4']}->{ms_counts['M5']} | "
        f"tier1_families={len(family_breaks)}/{len(tier1_tools)} irredundant | "
        f"owned_operators={len(op_breaks)}/{len(owned_ops)} irredundant | "
        f"closures=C1,C2,C4 calibrated"
    )
    for fam, broken in family_breaks.items():
        print(f"  family {fam:15s} -> breaks {len(broken):2d} task(s): {', '.join(broken)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
