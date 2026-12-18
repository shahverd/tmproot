#!/usr/bin/env bash
# Install / remove / purge test for the .deb. Run as root on a disposable
# machine (CI, container or VM):  tests/pkg-lifecycle.sh ../tmproot_*_all.deb
set -euo pipefail
deb="${1:?usage: $0 PACKAGE.deb}"
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "ok   - $1"; }
nok() { fail=$((fail + 1)); echo "FAIL - $1"; }

apt-get install -y -q "$deb" >/dev/null
tmproot --version >/dev/null && ok "installed package runs (--version)" || nok "--version"
tmproot --help >/dev/null && ok "--help works" || nok "--help"
# dpkg -L lists the package's files even where the image excludes man pages
pkg_files="$(dpkg -L tmproot)"
grep -qx /usr/share/man/man1/tmproot.1.gz <<<"$pkg_files" && ok "man page shipped" || nok "man page missing"
grep -qx /usr/share/bash-completion/completions/tmproot <<<"$pkg_files" && ok "bash completion shipped" || nok "bash completion missing"
grep -qx /usr/share/doc/tmproot/changelog.gz <<<"$pkg_files" && ok "upstream changelog shipped" || nok "upstream changelog missing"

mapfile -t files < <(while read -r f; do [[ -f "$f" ]] && echo "$f"; done <<<"$pkg_files")
[[ ${#files[@]} -ge 3 ]] && ok "package owns ${#files[@]} files" || nok "unexpectedly few files"

# A user's sessions must survive removal and purge.
mkdir -p /var/lib/tmproot/sessions/keep-me/upper
echo precious > /var/lib/tmproot/sessions/keep-me/upper/data

apt-get remove -y -q tmproot >/dev/null
left=0; for f in "${files[@]}"; do [[ -e "$f" ]] && { echo "left behind: $f"; left=1; }; done
[[ $left -eq 0 ]] && ok "remove leaves no package files" || nok "files left after remove"
[[ "$(cat /var/lib/tmproot/sessions/keep-me/upper/data)" == precious ]] \
    && ok "sessions survive remove" || nok "sessions were deleted by remove"

apt-get install -y -q "$deb" >/dev/null
apt-get purge -y -q tmproot >/dev/null
left=0; for f in "${files[@]}"; do [[ -e "$f" ]] && { echo "left behind: $f"; left=1; }; done
[[ $left -eq 0 ]] && ok "purge leaves no package files" || nok "files left after purge"
[[ -e /var/lib/tmproot/sessions/keep-me/upper/data ]] \
    && ok "sessions survive purge" || nok "sessions were deleted by purge"

# Installing again after a purge must find the old sessions intact.
apt-get install -y -q "$deb" >/dev/null
[[ "$(cat /var/lib/tmproot/sessions/keep-me/upper/data)" == precious ]] \
    && ok "sessions are intact after reinstall" || nok "sessions lost on reinstall"
apt-get purge -y -q tmproot >/dev/null

rm -rf /var/lib/tmproot
echo "$pass passed, $fail failed"
exit "$((fail > 0))"
