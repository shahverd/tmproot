# tmproot

Throw-away overlay-root sandbox for Linux. Start a shell whose root is an
overlay on top of your real root; whatever you install or break inside is gone
when you exit. Your host is never modified.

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

## Quick start

    ./tmproot                         # throw-away shell, changes live in RAM (2G cap)
    ./tmproot --disk                  # throw-away shell on disk: no size cap, big installs
    ./tmproot -- apt install -y foo   # run one command instead of a shell
    ./tmproot -S nodejs-test          # named session: created on first use, resumed later
    ./tmproot --disk --save-as demo   # throw-away run, but keep the result as session "demo"
    ./tmproot -b ~/src:/src:ro -- make test   # bind a host path (read-only) into the sandbox

Run `./tmproot --help` for every option. To install system-wide, copy the
script somewhere on your `PATH`, e.g. `sudo install -m 755 tmproot /usr/local/bin/`.

## Sessions

Named sessions keep their changes on disk under `/var/lib/tmproot/sessions`
(override with `TMPROOT_HOME`).

    ./tmproot list                # name, size, last use, status
    ./tmproot info nodejs-test    # details about one session
    ./tmproot rm nodejs-test      # delete (refuses if the session is running)
    ./tmproot clean               # remove temp layers left by crashed --disk runs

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

    shellcheck -x -S warning tmproot tests/smoke.sh
    sudo tests/smoke.sh        # needs root + overlayfs; skips itself otherwise

CI runs both on every push.
