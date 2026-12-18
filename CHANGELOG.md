# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

When releasing, update this file, `VERSION` in `tmproot`, `man/tmproot.1`, and
`debian/changelog` (upstream version `X.Y.Z`, Debian version `X.Y.Z-1`) together (see CONTRIBUTING.md).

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
