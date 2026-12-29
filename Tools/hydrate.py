#!/usr/bin/env python3
"""Pre-edit task context hydration: assemble one bounded research packet in one call.

    python Tools/hydrate.py --feature "options window"
    python Tools/hydrate.py Core/Card.gd get_effective_value
    python Tools/hydrate.py --changed
    python Tools/hydrate.py --feature "card hand" --json

Why this exists: Stripe's Minions harness deterministically hydrates task context before the first
edit, and HumanLayer's Research->Plan->Implement flow shows that compact pre-edit research prevents
wasted exploration turns and downstream slop. This joins multiple targets with matching
`.agents/feature-map.md` rows, triggered `.cline/rules/*.md` rules, relevant ADRs and affected
`GDTest/` suites in one bounded packet.

Exit codes: 0 packet printed, 1 nothing matched any target, 2 invalid arguments or git error.
"""

from __future__ import annotations

import argparse
import contextlib
import fnmatch
import importlib.util
import io
import json
import pathlib
import re
import sys
from types import ModuleType

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
FEATURE_MAP = pathlib.Path(".agents") / "feature-map.md"
RULES_DIR = pathlib.Path(".cline") / "rules"
BACKTICK_PATH = re.compile(r"`([^`\s]+?\.[A-Za-z0-9]+)`")
FRONTMATTER_PATH = re.compile(r'^\s*-\s*["\']?([^"\']+)["\']?\s*$')

ADR_HINTS: tuple[tuple[str, str], ...] = (
    ("Core/", ".agents/adr/0001-pure-core-logic.md"),
    ("Core/Save/", ".agents/adr/0009-run-save-is-a-value-snapshot.md"),
    ("Data/json/", ".agents/adr/0002-json-is-the-source-of-truth.md"),
    ("Core/Localization/", ".agents/adr/0003-runtime-po-loading.md"),
    ("Scenes/", ".agents/adr/0004-real-input-ui-verification.md"),
    ("Shaders/", ".agents/adr/0004-real-input-ui-verification.md"),
    ("Managers/EventBus.gd", ".agents/adr/0005-event-bus-decoupling.md"),
    ("Server/supabase/", ".agents/adr/0006-no-partitioning-of-the-telemetry-tables.md"),
    ("Server/gateway/", ".agents/adr/0010-telemetry-rate-limit-layering.md"),
    ("Server/supabase/functions/", ".agents/adr/0010-telemetry-rate-limit-layering.md"),
)

# ADRs that no path prefix can own - they govern the session workflow rather than a directory - are
# declared here instead of silently missing from every packet. `hydrate_test.py` fails when a new
# `.agents/adr/*.md` appears in neither table, so a merged branch cannot add an ADR nothing hydrates.
ADR_UNHINTED: dict[str, str] = {
    ".agents/adr/0007-session-state-is-a-tool-not-a-hook.md":
        "governs how session state is recorded (.clinerules gates), not a code path",
    ".agents/adr/0008-no-gdscript-autoformatter.md":
        "governs which formatter runs over Tools/ and .gd, so it owns no path a task edits",
}



def load_tool(name: str) -> ModuleType:
    """Import a sibling tool module by file path so rules stay single-sourced."""
    spec = importlib.util.spec_from_file_location(f"tools_{name}", TOOLS_DIR / f"{name}.py")
    if spec is None or spec.loader is None:
        raise ImportError(f"cannot load {TOOLS_DIR / (name + '.py')}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _expand_script_tokens(root: pathlib.Path, cell: str) -> list[str]:
    """Expand backticked `.gd` paths in a feature-map cell, including globs like `*TabView.gd`."""
    expanded: list[str] = []
    for match in BACKTICK_PATH.finditer(cell):
        token = match.group(1)
        if not token.endswith(".gd"):
            continue
        if "*" in token:
            for candidate in sorted(root.glob(token)):
                if candidate.is_file():
                    rel = candidate.relative_to(root).as_posix()
                    if rel not in expanded:
                        expanded.append(rel)
        elif token not in expanded:
            expanded.append(token)
    return expanded


def parse_feature_map(root: pathlib.Path) -> list[dict[str, object]]:
    """Parse markdown table rows under `.agents/feature-map.md`."""
    path = root / FEATURE_MAP
    if not path.is_file():
        return []
    rows: list[dict[str, object]] = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        stripped = line.strip()
        if not stripped.startswith("|") or stripped.startswith("| ---"):
            continue
        cells = [cell.strip() for cell in stripped.strip("|").split("|")]
        if len(cells) < 5 or cells[0].lower().startswith("area "):
            continue
        scripts = _expand_script_tokens(root, cells[3])
        rows.append(
            {
                "area": cells[0],
                "player_does": cells[1],
                "targets": cells[2],
                "owning_scripts_raw": cells[3],
                "scripts": scripts,
                "proof": cells[4],
            }
        )
    return rows


def match_features(root: pathlib.Path, query: str) -> list[dict[str, object]]:
    """Rows whose area, actions, scripts or targets contain every whitespace token in `query`."""
    tokens = [tok.lower() for tok in query.split() if tok.strip()]
    if not tokens:
        return []
    matched: list[dict[str, object]] = []
    for row in parse_feature_map(root):
        haystack = " ".join(
            str(row[k]) for k in ("area", "player_does", "targets", "owning_scripts_raw", "proof")
        ).lower()
        if all(tok in haystack for tok in tokens):
            matched.append(row)
    return matched


def parse_rule_globs(rule_path: pathlib.Path) -> list[str]:
    """Extract `paths:` glob entries from YAML frontmatter of a `.cline/rules/*.md` file."""
    lines = rule_path.read_text(encoding="utf-8", errors="replace").splitlines()
    if not lines or lines[0].strip() != "---":
        return []
    globs: list[str] = []
    in_paths = False
    for line in lines[1:]:
        if line.strip() == "---":
            break
        if line.strip().startswith("paths:"):
            in_paths = True
            continue
        if in_paths:
            match = FRONTMATTER_PATH.match(line)
            if match:
                globs.append(match.group(1).strip())
            elif line.strip() and not line.startswith((" ", "\t")):
                in_paths = False
    return globs


def glob_matches(repo_path: str, pattern: str) -> bool:
    """Match a repo-relative POSIX path against a `paths:` glob (including `dir/**`)."""
    cleaned = repo_path.replace("\\", "/")
    pat = pattern.replace("\\", "/")
    if pat.endswith("/**"):
        prefix = pat[:-3].rstrip("/") + "/"
        return cleaned.startswith(prefix)
    return fnmatch.fnmatch(cleaned, pat)


def matching_rules(root: pathlib.Path, paths: list[str]) -> list[str]:
    """Triggered `.cline/rules/*.md` files for the resolved path set."""
    rules_dir = root / RULES_DIR
    if not rules_dir.is_dir() or not paths:
        return []
    triggered: list[str] = []
    for rule in sorted(rules_dir.glob("*.md")):
        globs = parse_rule_globs(rule)
        if any(glob_matches(p, g) for p in paths for g in globs):
            triggered.append(rule.relative_to(root).as_posix())
    return triggered


def matching_adrs(root: pathlib.Path, paths: list[str]) -> list[str]:
    """Existing `.agents/adr/*.md` pointers whose governed prefix overlaps `paths`."""
    adrs: list[str] = []
    for prefix, adr in ADR_HINTS:
        if any(p.startswith(prefix) or p == prefix for p in paths):
            if (root / adr).is_file() and adr not in adrs:
                adrs.append(adr)
    return adrs


def hydrate(
    root: pathlib.Path,
    targets: list[str],
    feature: str = "",
    changed: bool = False,
    limit: int = 8,
) -> dict[str, object]:
    """Assemble the bounded research packet across features, paths, symbols, rules and tests."""
    context_pack = load_tool("context_pack")
    affected = load_tool("affected_tests")

    feature_rows = match_features(root, feature) if feature else []
    raw_targets: list[str] = list(targets)
    for row in feature_rows:
        for script in row["scripts"]:
            if isinstance(script, str) and script not in raw_targets:
                raw_targets.append(script)

    if changed:
        diff_paths = affected.changed_paths(root, staged=False)
        if diff_paths is None:
            raise ValueError("git could not list the working tree")
        for path in diff_paths:
            if path not in raw_targets:
                raw_targets.append(path)

    packs: list[dict[str, object]] = []
    unresolved: list[str] = []
    resolved_paths: list[str] = []

    for item in raw_targets:
        cleaned = item.strip()
        if not cleaned:
            continue
        path = context_pack.resolve_path(root, cleaned)
        pack: dict[str, object] = {}
        if path:
            if path not in resolved_paths:
                resolved_paths.append(path)
            if path.endswith(".gd"):
                # `context_pack.pack_path` calls `affected_tests.resolve` per file, which logs to
                # stderr on unscoped runtime scripts; silence that duplicate noise here because
                # `hydrate` resolves the union once below.
                with contextlib.redirect_stderr(io.StringIO()):
                    pack = context_pack.pack_path(root, path, limit)
            else:
                pack = {"query": path, "path": path, "kind": "file"}
        elif context_pack.IDENTIFIER.match(cleaned):
            with contextlib.redirect_stderr(io.StringIO()):
                pack = context_pack.pack_symbol(root, cleaned, limit)
            if pack and str(pack.get("path", "")) not in resolved_paths:
                resolved_paths.append(str(pack["path"]))
        if pack:
            packs.append(pack)
        else:
            unresolved.append(cleaned)

    suites_all = affected.load_suites(root)
    if resolved_paths:
        wanted, run_all = affected.resolve(root, resolved_paths, suites_all)
        suites: list[str] | str = "ALL" if run_all else sorted(wanted)
    else:
        suites = []

    rules = matching_rules(root, resolved_paths)
    adrs = matching_adrs(root, resolved_paths)
    ui_touched = any(p.startswith(("Scenes/", "Shaders/")) for p in resolved_paths)

    recommended = "pwsh -File Tools/devloop.ps1 -Edit"
    if ui_touched:
        recommended += "  (UI/shader touched -> also owes gate 13 playtest_runner)"

    return {
        "features": feature_rows,
        "packs": packs,
        "unresolved": unresolved,
        "paths": resolved_paths,
        "rules": rules,
        "adrs": adrs,
        "suites": suites,
        "recommended": recommended,
        "limit": limit,
    }


def render(packet: dict[str, object]) -> list[str]: # noqa: C901 - legacy: complexity 23, do not grow
    """Render the hydrated packet as one bounded, human- and agent-scannable screen."""
    limit = int(packet.get("limit", 8))
    lines: list[str] = ["=== Hydrated Task Context ==="]

    features = packet.get("features")
    if isinstance(features, list) and features:
        lines.append("")
        lines.append("Feature map:")
        for row in features:
            if not isinstance(row, dict):
                continue
            lines.append(f"  - {row['area']}: {row['player_does']}")
            lines.append(f"    targets: {row['targets']}")
            lines.append(f"    proof:   {row['proof']}")

    packs = packet.get("packs")
    if isinstance(packs, list) and packs:
        lines.append("")
        lines.append(f"Targets ({len(packs)}):")
        for pack in packs:
            if not isinstance(pack, dict):
                continue
            if "callers" in pack:
                callers = pack.get("callers") if isinstance(pack.get("callers"), list) else []
                lines.append(
                    f"  - {pack['query']} ({pack['kind']}) {pack['path']}:{pack['range']} "
                    f"[{len(callers)} caller(s)]"
                )
                if pack.get("doc"):
                    lines.append(f"    doc: {pack['doc']}")
                for caller in callers[:limit]:
                    lines.append(f"      {caller}")
                if len(callers) > limit:
                    lines.append(f"      ... +{len(callers) - limit} more caller(s)")
            elif "api" in pack:
                used_by = pack.get("used_by") if isinstance(pack.get("used_by"), list) else []
                api = pack.get("api") if isinstance(pack.get("api"), list) else []
                lines.append(
                    f"  - {pack['path']} ({pack.get('shape') or 'script'}) "
                    f"used_by={len(used_by)}, api={len(api)}"
                )
                if pack.get("summary"):
                    lines.append(f"    summary: {pack['summary']}")
                if pack.get("page"):
                    lines.append(f"    map:     {pack['page']}")
                for member in api[:limit]:
                    if isinstance(member, dict):
                        lines.append(f"      L{member['range']} {member['name']}")
                if len(api) > limit:
                    lines.append(f"      ... +{len(api) - limit} more member(s)")
            else:
                lines.append(f"  - {pack.get('path')} (non-script artifact)")

    rules = packet.get("rules")
    adrs = packet.get("adrs")
    if (isinstance(rules, list) and rules) or (isinstance(adrs, list) and adrs):
        lines.append("")
        lines.append("Guardrails & ADRs:")
        if isinstance(rules, list) and rules:
            lines.append("  rules: " + ", ".join(str(r) for r in rules))
        if isinstance(adrs, list) and adrs:
            lines.append("  adrs:  " + ", ".join(str(a) for a in adrs))

    suites = packet.get("suites")
    lines.append("")
    if suites == "ALL":
        lines.append("Affected suites: ALL (shared data, autoload or unscoped runtime code)")
    elif isinstance(suites, list) and suites:
        shown = ", ".join(str(s) for s in suites[:limit])
        rest = f" (+{len(suites) - limit} more)" if len(suites) > limit else ""
        lines.append(f"Affected suites ({len(suites)}): {shown}{rest}")
    else:
        lines.append("Affected suites: none (non-Godot target)")

    unresolved = packet.get("unresolved")
    if isinstance(unresolved, list) and unresolved:
        lines.append("Unresolved: " + ", ".join(str(u) for u in unresolved))

    lines.append(f"Inner loop: {packet['recommended']}")
    return lines


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Assemble a bounded pre-edit research packet from features, paths, symbols or diff.",
    )
    parser.add_argument("targets", nargs="*", help="Symbols (`get_effective_value`) or paths (`Core/Card.gd`).")
    parser.add_argument("--feature", default="", help="Keyword query against `.agents/feature-map.md`.")
    parser.add_argument("--changed", action="store_true", help="Include paths changed in git working tree.")
    parser.add_argument("--root", default="", help="repository root (default: parent of Tools/)")
    parser.add_argument("--limit", type=int, default=8, help="cap per-target callers/members (default 8)")
    parser.add_argument("--json", action="store_true", help="emit JSON instead of text")
    args = parser.parse_args(argv)

    if not args.targets and not args.feature and not args.changed:
        print("hydrate.py: provide at least one target, --feature <query>, or --changed.", file=sys.stderr)
        return 2

    root = pathlib.Path(args.root).resolve() if args.root else TOOLS_DIR.parent
    try:
        packet = hydrate(
            root,
            targets=list(args.targets),
            feature=args.feature,
            changed=args.changed,
            limit=max(args.limit, 1),
        )
    except ValueError as problem:
        print(f"hydrate.py: {problem}.", file=sys.stderr)
        return 2

    has_hits = bool(packet["features"] or packet["packs"])
    if not has_hits:
        print("hydrate.py: no feature, script or symbol matched the request.", file=sys.stderr)
        return 1

    if args.json:
        print(json.dumps(packet, indent=2, ensure_ascii=False))
        return 0

    for line in render(packet):
        print(line)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
