#!/bin/bash
# Guest: build the test program against the crate, and run it. Usage: tools/known-tests.sh [CRATE_DIR]
# Both the Rattle code and the Python reference have to give the frozen vectors. Exit 0 only if every check passes.
set -uo pipefail
crate=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 2; rattle=${RATTLE_DIR:-/opt/badger/rattle/rattle}
math=${MATH_DIR:-$crate/../badger-math}; [ -d "$math/src" ] || math=/badger/badger-math
ecs=${ECS_DIR:-$crate/../badger-ecs}; [ -d "$ecs/src" ] || ecs=/badger/badger-ecs
overlay=$(mktemp -d); trap 'rm -rf "$overlay"' EXIT
copy() {  # CRATE_DIR NAME
  mkdir "$overlay/$2" && cp -r "$1"/{BUILD.bazel,src,specs,proofs} "$overlay/$2" && { [ ! -d "$1/lemmas" ] || cp -r "$1/lemmas" "$overlay/$2"; }
}
copy "$math" badger_math && copy "$ecs" badger_ecs && copy "$crate" badger_core || exit 2
mkdir "$overlay/badger_core_known" && cp -r "$crate"/tests/known/{BUILD.bazel,src,proofs} "$overlay/badger_core_known" || exit 2
options=(--package_path="%workspace%:$overlay" --symlink_prefix=/)
cd "$rattle" && bazel build "${options[@]}" --noshow_progress --ui_event_filters=-info //badger_core_known:badger_core_known || exit 1
program=$(bazel info "${options[@]}" bazel-bin 2>/dev/null)/badger_core_known/badger_core_known
frozen=$crate/tests/known/vectors.txt; failed=0
same() {  # NAME, with the vectors on standard input
  if diff "$frozen" - > "$overlay/diff" && [ -s "$frozen" ]; then echo "PASS $1: $(wc -l < "$frozen") frozen vectors"
  else echo "FAIL $1:"; cat "$overlay/diff"; failed=1; fi
}
"$program" vectors | same "Rattle"
python3 -I "$crate/reference/hash.py" | same "Python reference"
"$program" quality || failed=1
"$program" time || failed=1
exit $failed
