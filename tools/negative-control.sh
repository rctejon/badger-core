#!/bin/bash
# Guest: break the crate in the ways listed in tools/controls/*.py. The checker has to reject each broken copy, and
# with the goals that we expect. Usage: tools/negative-control.sh [CRATE_DIR]
# Exit 0 only if all are rejected, and the crate itself passes.
#
# Each copy gets its own crate name, so one real build proves them all side by side. The unbroken crate is in that
# build too: if it fails, a rejection says nothing.
set -uo pipefail
crate=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 2; rattle=${RATTLE_DIR:-/opt/badger/rattle/rattle}
math=${MATH_DIR:-$crate/../badger-math}; [ -d "$math/src" ] || math=/badger/badger-math
ecs=${ECS_DIR:-$crate/../badger-ecs}; [ -d "$ecs/src" ] || ecs=/badger/badger-ecs
overlay=$(mktemp -d); trap 'rm -rf "$overlay"' EXIT
copy() {  # CRATE_DIR NAME
  mkdir "$overlay/$2" && cp -r "$1"/{BUILD.bazel,src,specs,proofs} "$overlay/$2" && { [ ! -d "$1/lemmas" ] || cp -r "$1/lemmas" "$overlay/$2"; }
}
copy "$math" badger_math && copy "$ecs" badger_ecs || exit 2

cat > "$overlay/controls.py" <<'P'
"""controls.py edit CRATE OVERLAY : writes the broken copies and prints their targets.
controls.py judge CRATE LOG : reads the build's output."""
import ast, re, shutil, sys
from pathlib import Path

def controls(crate):
    """Each file is a list of (what, file, text that is there once, its replacement, function or functions, goals that must stay open)."""
    return [c for path in sorted((crate / "tools/controls").glob("*.py")) for c in ast.literal_eval(path.read_text())]

def edit(crate, overlay):
    for number, control in enumerate([None] + controls(crate)):
        name = f"badger_core_control{number}" if number else "badger_core"
        copy = overlay / name
        copy.mkdir()
        shutil.copy(crate / "BUILD.bazel", copy)
        for folder in ("src", "specs", "proofs", "lemmas"):
            if (crate / folder).is_dir():
                shutil.copytree(crate / folder, copy / folder)
        if number:
            what, file, old, new, _, _ = control
            path = copy / file
            text = path.read_text() if path.exists() else ""
            if text.count(old) != 1:
                sys.exit(f"CONTROL {number} FAIL {what}: {file} has the text to change {text.count(old)} times, not once")
            path.write_text(text.replace(old, new))
            for path in copy.rglob("*"):
                if path.is_file():
                    path.write_text(path.read_text().replace("badger_core", name))
        print(f"//{name}:{name}")

def open_goals(log):
    """For each crate that failed, its open goals as {function: goals}, and any other errors."""
    crates, goals, function = {}, {}, None
    for line in log.splitlines():
        if failed := re.match(r"ERROR: .*?//(badger_core\w*):", line):
            goals, others = crates.setdefault(failed[1], ({}, []))
            function = None
        elif crates and (error := re.match(r"error: (.*)", line)):
            left = re.match(r"`(\S+)` has goals that", error[1])
            function = left[1] if left else None
            if left:
                goals.setdefault(function, set())
            else:
                others.append(error[1])
        elif function and (goal := re.match(r" +goal ([^\s,]+)", line)):
            goals[function].add(goal[1])
    return crates

def judge(crate, log):
    crates, passed, all_controls = open_goals(log), 0, controls(crate)
    for number, (what, _, _, _, function, expected) in enumerate(all_controls, 1):
        goals, others = crates.get(f"badger_core_control{number}", ({}, []))
        # A macro's change breaks each function that it writes, so there may be several, with the same goals.
        functions = function.split()
        if goals == {name: set(expected) for name in functions} and not others:
            passed += 1
            print(f"CONTROL {number} PASS rejected: {what}: open in {' and '.join(functions)}: {', '.join(sorted(expected))}")
        else:
            print(f"CONTROL {number} FAIL {what}: expected only {sorted(expected)} of {function}, got {goals or 'no open goal'} {others}")
    print(f"{passed} of {len(all_controls)} rejected as expected")
    return passed == len(all_controls) > 0

if sys.argv[1] == "edit":
    edit(Path(sys.argv[2]), Path(sys.argv[3]))
else:
    sys.exit(0 if judge(Path(sys.argv[2]), Path(sys.argv[3]).read_text()) else 1)
P
targets=$(python3 -I "$overlay/controls.py" edit "$crate" "$overlay") || { echo "$targets"; exit 2; }

build() { (cd "$rattle" && bazel build --package_path="%workspace%:$overlay" --symlink_prefix=/ --noshow_progress "$@"); }
build --keep_going $targets > "$overlay/log" 2>&1
python3 -I "$overlay/controls.py" judge "$crate" "$overlay/log"; code=$?
# By now this only looks up the unbroken crate's result.
if build //badger_core:badger_core > "$overlay/unbroken" 2>&1; then
  echo "the unbroken crate passes"
else
  echo "FAIL: the unbroken crate doesn't pass either, so the controls show nothing"; code=1
fi
[ $code = 0 ] || grep -E '^(ERROR|error)|^ +(-->|goal) ' "$overlay/log" "$overlay/unbroken" | cut -c1-300 | tail -40
exit $code
