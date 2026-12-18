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
check "rejects --size 0 (tmpfs: no limit)" bash -c "! '$T' -s 0 -- true"
check "rejects --size 0G"               bash -c "! '$T' -s 0G -- true"
check "rejects --size above 100%"       bash -c "! '$T' -s 150% -- true"
check "rejects missing bind source"     bash -c "! '$T' -b /no/such/path -- true"

complete_with() {   # complete_with WORD... : print completions for the last word
    bash -c 'source "$1"; shift; COMP_WORDS=(tmproot "$@"); COMP_CWORD=$#; _tmproot; echo "${COMPREPLY[*]}"' _ \
        "$PWD/completions/tmproot" "$@"
}
[[ "$(complete_with --di)" == "--disk" ]] && ok "completion: options" || nok "completion: options"
[[ "$(complete_with cl)" == "clean" ]] && ok "completion: subcommands" || nok "completion: subcommands"
[[ "$(complete_with -- ech)" == *echo* ]] && ok "completion: command after --" || nok "completion: command after --"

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

check "accepts --size 512M and 100%" bash -c "'$T' -q -s 512M -- true && '$T' -q -s 100% -- true"

check "--user rejects an unknown user"  bash -c "! '$T' -q -u no-such-user-xyz -- true"
out="$("$T" -q -u root -- id -u 2>&1)"
[[ "$out" == 0 ]] && ok "--user runs the command as that user" || nok "--user: got '$out'"

P="$TMPROOT_HOME/persist-test"
"$T" -q -p "$P" -- sh -c 'echo p > /tmproot-persist'
out="$("$T" -q -p "$P" -- cat /tmproot-persist 2>&1)"
[[ "$out" == p ]] && ok "--persist keeps changes in a directory" || nok "--persist: got '$out'"

if [[ -d /run/systemd/journal ]]; then
    check "journal socket dir is shared by default" "$T" -q -- test -d /run/systemd/journal
    check "--no-journal hides the journal socket"  "$T" -q --no-journal -- sh -c '! test -e /run/systemd/journal'
fi

# --- info, status notices, completion of session names ---------------------
"$T" -q -S t4 -- true
out="$("$T" info t4 2>&1)"
[[ "$out" == *"Session:   t4"* && "$out" == *"Status:    ok"* ]] && ok "info shows session details" || nok "info: got '$out'"
[[ "$(complete_with info t)" == *t4* ]] && ok "completion: session names" || nok "completion: session names"

touch -d '60 days ago' "$TMPROOT_HOME/sessions/t4/.last_used"
[[ "$("$T" list)" == *stale* ]] && ok "list flags stale sessions" || nok "stale status"
err="$("$T" -S t4 -- true 2>&1 >/dev/null)"
[[ "$err" == *"unused for"* ]] && ok "startup notice for stale sessions" || nok "stale notice: got '$err'"

echo bogus-0 > "$TMPROOT_HOME/sessions/t4/.base_release"
[[ "$("$T" list)" == *release-changed* ]] && ok "list flags a changed OS release" || nok "release-changed status"
if [[ -e /var/lib/dpkg/status ]]; then
    "$T" -q -S t5 -- true
    echo 0 > "$TMPROOT_HOME/sessions/t5/.base_pkgdb"
    [[ "$("$T" info t5)" == *host-updated* ]] && ok "info flags host package changes" || nok "host-updated status"
    "$T" rm t5 >/dev/null
fi
"$T" rm t4 >/dev/null

# --- clean: removes orphaned disk layers, skips ones that are in use --------
mkdir -p "$TMPROOT_HOME/tmp/layer.orphan" "$TMPROOT_HOME/tmp/layer.busy"
err="$("$T" -S t6 -- true 2>&1 >/dev/null)"; "$T" rm t6 >/dev/null
[[ "$err" == *"leftover temporary layer"* ]] && ok "startup notice for leftover layers" || nok "orphan notice: got '$err'"
flock "$TMPROOT_HOME/tmp/layer.busy/.lock" sleep 5 & busy_pid=$!
sleep 0.5
out="$("$T" clean 2>&1)"
kill "$busy_pid" 2>/dev/null; wait "$busy_pid" 2>/dev/null
[[ ! -d "$TMPROOT_HOME/tmp/layer.orphan" ]] && ok "clean removes unused layers" || nok "clean: orphan still there"
[[ -d "$TMPROOT_HOME/tmp/layer.busy" && "$out" == *"In use, skipped"* ]] && ok "clean skips layers in use" || nok "clean: busy layer handling: $out"
rm -rf "$TMPROOT_HOME/tmp/layer.busy" "$P"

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
