# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

When releasing, update this file, `VERSION` in `tmproot`, `man/tmproot.1`, and
`debian/changelog` (upstream version `X.Y.Z`, Debian version `X.Y.Z-1`) together (see CONTRIBUTING.md).

## [Unreleased]

## [0.1.2] - 2026-12-18

### Fixed
- The docs claimed "the host is never modified". That is not true for the
  host's `/dev` and for `--bind` paths, which are shared with the host. README,
  man page, `debian/control` and the script header now say so.
- A run killed with `SIGKILL` left its work directory in `/run` behind forever.
  The directory is now locked while the run lives, and `tmproot clean` removes
  it afterwards (and skips it while the sandbox is still running).
- `--persist` on a path that cannot be created now fails with a clear message.

### Changed
- `debian/control` depends on `mount` (not an Essential package on every
  distribution). `util-linux` and `coreutils` are Essential and must not be
  listed: `lintian` reports that as an error.
- CI also builds, lints and installs the package on Debian 13 (trixie) and
  Debian testing.

### Added
- Tests: a host listener that `--no-net` must not reach, `--no-journal`
  against the real journal socket, two runs of one session, `rm` of a running
  session, `clean` after a killed run, `--persist` on an invalid path, running
  without sudo/doas, and sessions surviving a remove/purge/reinstall cycle.

## [0.1.1] - 2026-12-18

### Added
- Bash completion (`completions/tmproot`): options, subcommands, session names,
  and commands after `--`; installed by `make install` and the `.deb`.
- README section comparing tmproot with `unshare`, `systemd-nspawn`/containers
  and filesystem snapshots.
- Smoke tests for `--user`, `--persist`, `--no-journal`, `info`, `clean`, the
  stale / release-changed / host-updated notices, and completion.

### Fixed
- `--size 0` (and `0G`, ...) was accepted, which makes tmpfs unlimited, and a
  percentage above 100% was accepted too; either could exhaust the host's RAM.
  Both are now rejected.
- CI: run `lintian` with `--profile debian`, so the `unstable` distribution
  in `debian/changelog` is no longer rejected on Ubuntu runners.
- `TMPROOT_HOME` must now be an absolute path (and not `/`), since it is
  forwarded through `sudo`/`doas` and used for deletions.
- `info` no longer prints a bare `-` or breaks on unusual file names when the
  filesystem has no creation time.
- `tests/pkg-lifecycle.sh`: removed a `grep -q` / `pipefail` race (SC2337).

### Changed
- The `.deb` now installs `CHANGELOG.md` as the upstream changelog.
- Dependabot keeps the GitHub Actions versions up to date.

## [0.1.0] - 2026-12-18

First tagged release.

### Added
- Throw-away overlay-root sandbox in RAM (`--size`) or on disk (`--disk`).
- Named, resumable sessions (`-S`), `--save-as`, `--persist`.
- `list`, `info`, `rm` and `clean` subcommands; startup notices for stale or
  out-of-sync sessions and leftover layers.
- `--bind`, `--no-net`, `--no-journal`, `--hostname`, `--user`, `--quiet`,
  `--version`.
- Man page, Makefile (`install`, `uninstall`, `deb`, `dist`), Debian packaging,
  smoke tests and CI.

### Fixed
- Options were not forwarded into the sandbox process, so `-- command`,
  `--bind`, `--no-net`, `--hostname` and RAM `--save-as` were lost or errored.
- `--size` and `--bind` are validated before anything is mounted; relative bind
  paths now work.
