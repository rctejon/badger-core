#!/bin/bash
# Guest: test the hash tree and the tick on whole states. Usage: tools/world-tests.sh [CRATE_DIR]
# badger-ecs's Python model writes 13 streams of random commands, more than a million in all, and the hash after each
# commit. The tree has to give the same. Exit 0 only if every commit agrees and every other test passes.
set -uo pipefail
crate=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 2; rattle=${RATTLE_DIR:-/opt/badger/rattle/rattle}
math=${MATH_DIR:-$crate/../badger-math}; [ -d "$math/src" ] || math=/badger/badger-math
ecs=${ECS_DIR:-$crate/../badger-ecs}; [ -d "$ecs/src" ] || ecs=/badger/badger-ecs
overlay=$(mktemp -d); trap 'rm -rf "$overlay"' EXIT
copy() {  # CRATE_DIR NAME
  mkdir "$overlay/$2" && cp -r "$1"/{BUILD.bazel,src,specs,proofs} "$overlay/$2" && { [ ! -d "$1/lemmas" ] || cp -r "$1/lemmas" "$overlay/$2"; }
}
copy "$math" badger_math && copy "$ecs" badger_ecs && copy "$crate" badger_core || exit 2
mkdir "$overlay/badger_core_world" && cp -r "$crate"/tests/world/{BUILD.bazel,src,proofs} "$overlay/badger_core_world" || exit 2
options=(--package_path="%workspace%:$overlay" --symlink_prefix=/)
cd "$rattle" && bazel build "${options[@]}" --noshow_progress --ui_event_filters=-info //badger_core_world:badger_core_world || exit 1
cp "$(bazel info "${options[@]}" bazel-bin 2>/dev/null)/badger_core_world/badger_core_world" "$overlay/program" || exit 1
python3 -B "$ecs/reference/model.py" write "$overlay/ops" || exit 1
failed=0; streams=0; commits=0
for file in "$overlay"/ops/*.ops; do
  name=$(basename "$file" .ops); wanted=${file%.ops}.txt
  "$overlay/program" model "$file" > "$overlay/got" || { echo "FAIL $name: a commit wasn't done, or a new tree has another hash"; failed=1; }
  if cmp -s "$overlay/got" "$wanted"; then streams=$((streams + 1)); commits=$((commits + $(wc -l < "$wanted")))
  else echo "FAIL $name: the first commit that differs (left ours, right the model's):"; failed=1
    diff --suppress-common-lines -y "$overlay/got" "$wanted" | head -1; fi
done
[ $streams = 13 ] || failed=1
[ $failed = 1 ] || echo "PASS model: $commits commits of $streams streams give the model's hash, with a tree that has seen all before and with a new one"
"$overlay/program" steps || failed=1
"$overlay/program" time || failed=1
exit $failed
