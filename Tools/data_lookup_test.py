#!/usr/bin/env python3
"""Regression suite for Tools/data_lookup.py - the just-in-time read of `Data/json/`.

    python Tools/data_lookup_test.py

Why this exists: the point of this tool is that a caller does not read the data file, so a wrong
answer is never caught by the file being open beside it. Two directions are pinned here: a narrow
question must return the matching entry and nothing else, and a question that cannot be answered
must say why rather than return an empty line a caller could read as "no such data". The cap is
pinned too, because a truncated entry that does not say it was truncated is a wrong answer that
looks complete.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("data_lookup.py")
WORK = Path(tempfile.mkdtemp(prefix="data-lookup-test-"))

spec = importlib.util.spec_from_file_location("data_lookup", MODULE)
data_lookup = importlib.util.module_from_spec(spec)
spec.loader.exec_module(data_lookup)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def repo(name: str, files: dict[str, str]) -> Path:
    """A scratch repository with the given files, built fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def run_cli(root: Path, *arguments: str) -> tuple[int, str]:
    """main() as the tool is actually called, with stdout captured."""
    buffer = io.StringIO()
    with contextlib.redirect_stdout(buffer):
        code = data_lookup.main([*arguments, "--root", str(root)])
    return code, buffer.getvalue()


SKILLS = """{
\t"striker_1": {"display_name": "Skill 1", "base_categories": ["damage"], "cost": 1.0,
\t  "is_enemy": false, "effects": [{"action": "deal_damage"}, {"action": "apply_status"}]},
\t"healer_1": {"display_name": "Skill 4", "base_categories": ["heal"], "cost": 2,
\t  "is_enemy": false, "effects": [{"action": "heal"}, {"action": "apply_status"}]},
\t"buff_1": {"display_name": "Skill 7", "base_categories": ["buff"], "cost": 1,
\t  "is_enemy": true, "effects": [{"action": "draw"}]}
}
"""

root = repo("data", {"Data/json/skills.json": SKILLS, "Data/json/config.json": '{"turns": 3}\n'})

# ------------------------------------------------------------------- the narrow answers
code, printed = run_cli(root, "skills.json")
check("a listing names every id with a recognisable shape",
      code == 0 and "3 entry(ies) in skills.json" in printed and "striker_1" in printed
      and "display_name=Skill 1" in printed, printed)

code, printed = run_cli(root, "skills.json", "healer_1")
check("one entry answers with that entry and no other id",
      code == 0 and '"display_name": "Skill 4"' in printed and "striker_1" not in printed, printed)

code, printed = run_cli(root, "skills.json", "--where", "effects.action=apply_status")
check("a dotted --where reaches inside a list of effects",
      code == 0 and "striker_1" in printed and "healer_1" in printed and "buff_1" not in printed,
      printed)

code, printed = run_cli(root, "skills.json", "--where", "effects")
check("a --where without a value is refused with the shape it needs",
      code == 1 and "field=value" in printed, printed)

# JSON writes `1` and `1.0` as different bytes and a boolean as `false`, but a caller asks about the
# value, not the spelling: a `--where` that only matched the exact text would answer "no entry" over
# an entry that is the answer.
code, printed = run_cli(root, "skills.json", "--where", "cost=1")
check("a --where matches a whole number against the float that encodes the same value",
      code == 0 and "striker_1" in printed and "buff_1" in printed and "healer_1" not in printed,
      printed)

code, printed = run_cli(root, "skills.json", "--where", "is_enemy=false")
check("a --where reaches a JSON boolean with the lowercase spelling a caller types",
      code == 0 and "striker_1" in printed and "buff_1" not in printed, printed)

code, printed = run_cli(root, "skills.json", "buff_1", "--where", "effects.action=draw")
check("an entry id and a --where together are refused instead of one silently winning",
      code == 1 and "not both" in printed and '"display_name"' not in printed, printed)

code, printed = run_cli(root, "--files")
check("--files counts the entries in each data file",
      code == 0 and "skills.json  (3 entry(ies))" in printed
      and "config.json  (1 entry(ies))" in printed, printed)

# ------------------------------------------------------------------- the truncation note
big = repo("big", {
    "Data/json/skills.json": '{"huge": {"description": "' + "x" * (data_lookup.MAX_CHARS + 500) + '"}}\n',
})
code, printed = run_cli(big, "skills.json", "huge")
check("an entry longer than the budget is cut, not returned whole",
      code == 0 and len(printed) < data_lookup.MAX_CHARS + 400, str(len(printed)))
check("...and the cut says it was cut, so it cannot read as the whole entry",
      "truncated at" in printed and "Data/json/skills.json" in printed, printed[-200:])

# A file that does not parse is a refusal with the reason, because an empty listing over a broken
# file would read as a file with no entries.
broken = repo("broken", {"Data/json/skills.json": "{ not json\n"})
code, printed = run_cli(broken, "skills.json")
check("unparseable data is a refusal naming the file",
      code == 1 and "cannot be read" in printed, printed)

code, printed = run_cli(repo("nodata", {"README.md": "# seed\n"}), "--files")
check("a tree with no Data/json says so instead of printing nothing",
      code == 1 and "no Data/json/" in printed, printed)

# --------------------------------------------------------------- the honest refusals
code, printed = run_cli(root, "skills.json", "no_such_skill")
check("an unknown id is a refusal that names the ids that exist",
      code == 1 and "no entry `no_such_skill`" in printed and "striker_1" in printed, printed)

code, printed = run_cli(root, "skills.json", "--where", "effects.action=teleport")
check("a --where nothing matches is a refusal, not an empty green answer",
      code == 1 and "no entry in skills.json has effects.action = teleport" in printed, printed)

code, printed = run_cli(root, "missing.json")
check("an unknown data file names the files that exist",
      code == 1 and "one of: config.json, skills.json" in printed, printed)

code, printed = run_cli(root, "../README.md")
check("a path that climbs out of Data/json is refused before it is opened",
      code == 1 and "is not a data file name" in printed, printed)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
