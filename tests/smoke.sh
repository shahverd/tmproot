#!/usr/bin/env bash
# shellcheck disable=SC2015  # "cond && ok || nok": ok() cannot fail
# Smoke tests for tmproot. Needs root (or sudo) and overlayfs; skips otherwise.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
T="${TMPROOT_BIN:-$PWD/tmproot}"   # TMPROOT_BIN: test an installed copy
export TMPROOT_HOME; TMPROOT_HOME="$(mktemp -d)"
trap 'rm -rf "$TMPROOT_HOME" "${SRC:-}"' EXIT
pass=0; fail=0
ok()   { pass=$((pass + 1)); echo "ok   - $1"; }
nok()  { fail=$((fail + 1)); echo "FAIL - $1"; }
check() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else nok "$name"; fi; }

check "--help works unprivileged"       "$T" --help
check "rejects unknown option"          bash -c "! '$T' --bogus"
check "rejects bad --size"              bash -c "! '$T' -s lots -- true"
check "rejects missing bind source"     bash -c "! '$T' -b /no/such/path -- true"

if [[ "$EUID" -ne 0 ]] && ! sudo -n true 2>/dev/null; then
    echo "skip - sandbox tests need root"; echo "$pass passed, $fail failed"; exit "$((fail > 0))"
fi
if ! "$T" -q -- true 2>/dev/null; then
    echo "skip - sandbox tests need overlayfs + namespaces"; echo "$pass passed, $fail failed"; exit "$((fail > 0))"
fi

out="$("$T" -q -- echo hi 2>&1)"
[[ "$out" == hi ]] && ok "runs a command (args reach the sandbox)" || nok "runs a command: got '$out'"

"$T" -q -- sh -c 'echo x > /tmproot-test-file'
[[ ! -e /tmproot-test-file ]] && ok "throw-away changes do not touch the host" || { nok "host was modified"; rm -f /tmproot-test-file; }

"$T" -q -S t1 -- sh -c 'echo kept > /tmproot-kept'
out="$("$T" -q -S t1 -- cat /tmproot-kept 2>&1)"
[[ "$out" == kept ]] && ok "named session persists and resumes" || nok "session resume: got '$out'"

"$T" -q --save-as t2 -- sh -c 'echo saved > /tmproot-saved'
out="$("$T" -q -S t2 -- cat /tmproot-saved 2>&1)"
[[ "$out" == saved ]] && ok "--save-as (RAM) keeps the result" || nok "--save-as RAM: got '$out'"

"$T" -q --disk --save-as t3 -- sh -c 'echo saved > /tmproot-saved'
out="$("$T" -q -S t3 -- cat /tmproot-saved 2>&1)"
[[ "$out" == saved ]] && ok "--save-as (disk) keeps the result" || nok "--save-as disk: got '$out'"

SRC="$(mktemp -d)"; echo bound > "$SRC/f"
out="$(cd "$SRC" && "$T" -q -b ./:/mnt/b:ro -- cat /mnt/b/f 2>&1)"
[[ "$out" == bound ]] && ok "relative --bind resolves" || nok "relative bind: got '$out'"
check "read-only bind is read-only" bash -c "! '$T' -q -b '$SRC:/mnt/b:ro' -- sh -c 'echo x > /mnt/b/new'"

out="$("$T" -q -H boxy -- hostname 2>&1)"
[[ "$out" == boxy ]] && ok "--hostname applies" || nok "hostname: got '$out'"

out="$("$T" -q -n -- sh -c 'ls /sys/class/net | tr "\n" " "' 2>&1)"
[[ "$out" == "lo " ]] && ok "--no-net leaves only loopback" || nok "no-net: got '$out'"

# --- error paths -----------------------------------------------------------
check "info on a missing session fails"   bash -c "! '$T' info no-such-session"
check "rm on a missing session fails"     bash -c "! '$T' rm no-such-session"
check "rejects an invalid session name"   bash -c "! '$T' -q -S '../escape' -- true"
check "--save-as refuses an existing name" bash -c "! '$T' -q --save-as t1 -- true"
check "--session and --persist conflict"  bash -c "! '$T' -q -S a -p /tmp/x -- true"

listing="$("$T" list)"
[[ "$listing" == *$'\nt1 '* ]] && ok "list shows sessions" || nok "list"
"$T" rm t1 t2 t3 >/dev/null && [[ -z "$(ls "$TMPROOT_HOME/sessions")" ]] && ok "rm deletes sessions" || nok "rm"

# --- cleanup: nothing may stay mounted or on disk after the runs ------------
"$T" -q --disk -- true
[[ -z "$(ls -A "$TMPROOT_HOME/tmp" 2>/dev/null)" ]] && ok "--disk layer is removed after a run" || nok "leftover disk layer"
! grep -q "$TMPROOT_HOME" /proc/mounts && ok "no mounts left behind" || nok "leftover mounts"

echo "$pass passed, $fail failed"
exit "$((fail > 0))"
