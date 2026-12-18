# tmproot

[![ci](https://github.com/shahverd/tmproot/actions/workflows/ci.yml/badge.svg)](https://github.com/shahverd/tmproot/actions/workflows/ci.yml)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Throw-away overlay-root sandbox for Linux. Start a shell whose root is an
overlay on top of your real root; whatever you install or break inside the
root filesystem is gone when you exit. Changes to the root filesystem never
reach the host. Two things are shared with it on purpose: the host's `/dev`
and any path you bring in with `--bind`; writes there are real.

    ./tmproot

Typical uses: trying out a package or installer, testing a destructive script,
reproducing a bug on a clean-ish system, keeping a long-lived "dev box" per
project.

## Requirements

- Linux with overlayfs and mount/PID/UTS/IPC namespaces
- root (the script re-runs itself via `sudo` or `doas` when needed)
- `bash`, and util-linux (`unshare`, `mount`, `findmnt`, `flock`) plus `chroot`
- The root filesystem must not itself be an overlay. The layer directory can't
  live on overlay, vfat, exfat or ntfs.

## How it differs from other tools

- **`unshare` / `chroot` alone** give you namespaces or a changed root, but
  nothing records or discards changes: you still edit the real filesystem.
- **`systemd-nspawn`, Docker, Podman** run a separate OS tree or image, which
  you have to prepare first (debootstrap, a base image, ...). tmproot instead
  reuses the system you are already running as a read-only base, so there is
  nothing to build or pull, and what you try is what your machine really has.
- **Snapshots (LVM, Btrfs, ZFS)** need a specific storage setup and root-level
  rollback. tmproot works on any filesystem that can be an overlay lower layer.

The trade-off is isolation: tmproot is a convenience sandbox, not a security
boundary (see below).

## Install

**Debian / Ubuntu (.deb):** download the latest `tmproot_*_all.deb` from the
[Releases page](https://github.com/shahverd/tmproot/releases) and run

    sudo apt install ./tmproot_*_all.deb

**From source (any distro):**

    git clone https://github.com/shahverd/tmproot && cd tmproot
    sudo make install            # to /usr/local; PREFIX=/usr to change
    sudo make uninstall          # to remove again

`make install` also installs the man page and a bash completion file.
Or just run `./tmproot` straight from the checkout; nothing needs installing.
Build your own package with `make deb` (needs `debhelper`).

## Quick start

    ./tmproot                         # throw-away shell, changes live in RAM (2G cap)
    ./tmproot --disk                  # throw-away shell on disk: no size cap, big installs
    ./tmproot -- apt install -y foo   # run one command instead of a shell
    ./tmproot -S nodejs-test          # named session: created on first use, resumed later
    ./tmproot --disk --save-as demo   # throw-away run, but keep the result as session "demo"
    ./tmproot -b ~/src:/src:ro -- make test   # bind a host path (read-only) into the sandbox

Run `tmproot --help` (or `man tmproot` once installed) for every option.
`--size` must be above zero and a percentage (of total RAM) at most 100%, so a
RAM layer can never be configured to be unlimited.

## Sessions

Named sessions keep their changes on disk under `/var/lib/tmproot/sessions`
(override with `TMPROOT_HOME`).

    ./tmproot list                # name, size, last use, status
    ./tmproot info nodejs-test    # details about one session
    ./tmproot rm nodejs-test      # delete (refuses if the session is running)
    ./tmproot clean               # remove temp layers and work dirs left by killed runs

Sessions warn at startup when they are stale, when the host's packages changed
since they were created (they may be out of sync), or when the host OS release
changed (likely broken).

## Configuration

| Variable | Default | Meaning |
|---|---|---|
| `TMPROOT_HOME` | `/var/lib/tmproot` | Base directory for sessions and disk layers |
| `TMPROOT_STALE_DAYS` | `30` | Warn about sessions unused this long |
| `TMPROOT_WARN_GB` | `10` | Warn when all sessions together exceed this |
| `TMPROOT_MIN_FREE_GB` | `5` | Warn when `--disk` has less free space than this |

## Things to know

- **Other mounted filesystems are not visible.** Only the root filesystem is
  the lower layer. If `/home`, `/boot`, `/var` etc. are separate mounts on your
  machine they appear empty inside; use `--bind` to bring in what you need.
- `--bind` accepts relative paths (`-b ./src:/src`); they are resolved on the
  host before anything is mounted, and a missing source fails immediately.
- Don't run your package manager on the host while a sandbox is open: the
  overlay sees the host's files change underneath it.
- **Shared with the host, so not isolated:** `/dev` (devices) and every
  `--bind` path (read-write unless you add `:ro`). Anything a program writes
  there, or to a device, affects the real machine.
- `--no-net` gives the sandbox only a loopback interface.
- The host journal socket is shared so logging works; use `--no-journal` to hide it.
- A plain `./tmproot` run prints a one-line tip pointing at `--help`
  (silence all banners with `-q`).
- Works on NixOS too (the shell is looked up inside the sandbox root).

## Security note

This is a convenience sandbox, not a security boundary. The sandbox runs as
root with the host's devices (`/dev`) available, so don't use it to contain
untrusted code.

## Development

    make lint      # shellcheck + man page check
    make test      # sudo tests/smoke.sh; needs root + overlayfs
    make deb       # build ../tmproot_<version>_all.deb

CI runs lint, tests and a `.deb` build on every push. See
[CONTRIBUTING.md](CONTRIBUTING.md) for the release process (tag `vX.Y.Z` and
the release workflow publishes the `.deb`). Vulnerabilities: see
[SECURITY.md](SECURITY.md). Changes: [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE)
