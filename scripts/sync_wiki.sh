#!/bin/sh
# Deterministic synchronization from docs/model/ -> writfold-dev/haft.wiki.git.
# Rewrites every repository-relative link (../, ../../) into canonical GitHub main URLs,
# maps intra-model links to GitHub Wiki page slugs, removes any staging prose, and fails
# non-zero if a single relative '../' or './' link remains anywhere in the rendered wiki.
#
# Usage:
#   sh scripts/sync_wiki.sh [WIKI_DIR]           # render into WIKI_DIR (default: scratch clone)
#   sh scripts/sync_wiki.sh --check [WIKI_DIR]   # render and verify zero broken links without pushing
set -eu

CHECK_ONLY=0
if [ "${1:-}" = "--check" ]; then
    CHECK_ONLY=1
    shift
fi

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WIKI_DIR="${1:-}"

CLEANUP_TMP=0
if [ -z "$WIKI_DIR" ]; then
    WIKI_DIR=$(mktemp -d)
    CLEANUP_TMP=1
    if [ "$CHECK_ONLY" -eq 0 ]; then
        git clone https://github.com/writfold-dev/haft.wiki.git "$WIKI_DIR"
    fi
fi

python3 - "$ROOT_DIR" "$WIKI_DIR" <<'PY'
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
wiki = Path(sys.argv[2])
wiki.mkdir(parents=True, exist_ok=True)

BLOB = "https://github.com/writfold-dev/haft/blob/main"
TREE = "https://github.com/writfold-dev/haft/tree/main"

PAGE_MAP = {
    "README.md": "Home.md",
    "_Sidebar.md": "_Sidebar.md",
    "the-model.md": "The-Model.md",
    "verification-boundaries.md": "Verification-Boundaries.md",
    "completeness-basis.md": "Completeness-Basis.md",
    "visual-laws.md": "Visual-Laws.md",
    "architecture.md": "Architecture.md",
}

SLUG_MAP = {
    "README.md": "Home",
    "the-model.md": "The-Model",
    "verification-boundaries.md": "Verification-Boundaries",
    "completeness-basis.md": "Completeness-Basis",
    "visual-laws.md": "Visual-Laws",
    "architecture.md": "Architecture",
}


def resolve_repo_url(rel_target: str) -> str:
    anchor = ""
    if "#" in rel_target:
        rel_target, frag = rel_target.split("#", 1)
        anchor = "#" + frag
    norm = (root / "docs/model" / rel_target).resolve()
    repo_rel = norm.relative_to(root).as_posix()
    if norm.is_dir():
        return f"{TREE}/{repo_rel}{anchor}"
    if repo_rel.endswith("/README.md"):
        # Link directly to the blob so anchors and file views always resolve
        return f"{BLOB}/{repo_rel}{anchor}"
    return f"{BLOB}/{repo_rel}{anchor}"


LINK_RE = re.compile(r"\]\(([^)]+)\)")


def rewrite_links(md_text: str, is_home: bool) -> str:
    if is_home:
        md_text = md_text.replace(
            "This directory holds the self-contained living mathematical model for **`haft`**, synchronized deterministically to the [GitHub Wiki](https://github.com/writfold-dev/haft/wiki) via [`scripts/sync_wiki.sh`](../../scripts/sync_wiki.sh):",
            "Welcome to the **Haft 1.0 Living Mathematical Model** wiki, synchronized deterministically from [`docs/model/`](https://github.com/writfold-dev/haft/tree/main/docs/model):",
        )

    def repl(match: re.Match[str]) -> str:
        target = match.group(1).strip()
        if target.startswith(("http://", "https://", "mailto:", "#")):
            return match.group(0)
        base = target.split("#", 1)[0]
        frag = ("#" + target.split("#", 1)[1]) if "#" in target else ""
        if base in SLUG_MAP:
            return f"]({SLUG_MAP[base]}{frag})"
        if target.startswith(("../", "./")):
            return f"]({resolve_repo_url(target)})"
        return match.group(0)

    out = LINK_RE.sub(repl, md_text)
    # Convert GitHub alert tag > **[!IMPORTANT] Title** to standard GitHub Wiki alert/blockquote
    out = out.replace("> **[!IMPORTANT] ", "> **")
    return out


for src_name, dst_name in PAGE_MAP.items():
    src_path = root / "docs/model" / src_name
    rendered = rewrite_links(src_path.read_text(encoding="utf-8"), is_home=(src_name == "README.md"))
    (wiki / dst_name).write_text(rendered, encoding="utf-8")

# Hard verification: zero relative ../ or ./ links anywhere in rendered Wiki pages!
bad: list[str] = []
for md_file in sorted(wiki.glob("*.md")):
    for lineno, line in enumerate(md_file.read_text(encoding="utf-8").splitlines(), 1):
        if re.search(r"\]\(\.\.?/", line):
            bad.append(f"{md_file.name}:{lineno}: {line}")
        if "staged 1-to-1" in line or "once `https://github.com" in line:
            bad.append(f"{md_file.name}:{lineno}: leftover staging wording: {line}")

if bad:
    for item in bad:
        print(f"WIKI_LINK_ERROR: {item}", file=sys.stderr)
    sys.exit(1)

print(f"WIKI_SYNC_OK: rendered {len(PAGE_MAP)} pages into {wiki} with 0 relative links")
PY

if [ "$CLEANUP_TMP" -eq 1 ] && [ "$CHECK_ONLY" -eq 1 ]; then
    rm -rf "$WIKI_DIR"
fi
