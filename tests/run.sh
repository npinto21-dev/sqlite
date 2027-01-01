#!/bin/sh
ROOT=$(cd "$(dirname "$0")/.." && pwd); P21C=${P21C:-p21c}
W=$(mktemp -d "${TMPDIR:-/tmp}/p21sqlite.XXXXXX"); trap 'rm -rf "$W"' EXIT
touch "$W/p21.mod" && ln -s "$ROOT" "$W/sqlite" && cp "$ROOT"/tests/*_test.p21 "$W/" && cd "$W" || exit 1
fail=0
check() {
    "$P21C" build "$1_test.p21" -o "$1" || exit 1
    rm -f busy.db
    "$P21C" run "$1_test.p21" >vm.out 2>&1
    rm -f busy.db
    "./$1" >native.out 2>&1
    for m in vm native; do
        if cmp -s $m.out "$ROOT/tests/$2"; then echo "ok   $1 [$m]"
        else echo "FAIL $1 [$m]"; diff "$ROOT/tests/$2" $m.out; fail=1; fi
    done
}
# A panic leaves memory behind, so only this program runs without the leak check.
check panic panic_expected.txt
P21_DEBUG_MEM=1; export P21_DEBUG_MEM
check sqlite expected.txt
exit $fail
