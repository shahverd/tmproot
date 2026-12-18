# Contributing

Thanks for helping! Bug reports, fixes and docs improvements are all welcome.

## Reporting bugs

Open an issue and include: your distro and kernel (`uname -r`), the exact
command you ran, what you expected and what happened, and the output of
`tmproot --version`. Run without `-q` so notices are visible.

## Development

    make lint                                         # shellcheck + man page check
    sudo tests/smoke.sh                               # needs root + overlayfs

- The script is plain Bash; keep it `shellcheck`-clean at `-S warning`.
- Add a test to `tests/smoke.sh` for behaviour you change.
- Keep `--help`, `man/tmproot.1`, `README.md` and `completions/tmproot` in sync
  with new options.
- Never run the smoke tests against a machine where you can't afford a mistake;
  they mount filesystems.

## Releasing (maintainers)

1. Bump `VERSION` in `tmproot` and the version in `man/tmproot.1`.
2. Add a section to `CHANGELOG.md` and an entry to `debian/changelog`
   (`dch -v X.Y.Z-1`; the upstream part of the version must match `VERSION`,
   and the Debian revision restarts at `-1` for every new upstream version).
3. `make lint && make test && make deb source`, then install the `.deb` in a VM.
4. Tag and push: `git tag vX.Y.Z && git push origin vX.Y.Z`. The release
   workflow builds the `.deb` and attaches it to a GitHub release.

## Pull requests

Keep changes focused, describe the motivation, and note how you tested them.
By contributing you agree your work is released under the MIT license.
