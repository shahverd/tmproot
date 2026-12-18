# Security policy

tmproot runs as root and mounts filesystems, so security reports matter.

## Scope

tmproot is a convenience sandbox, **not a security boundary**: the sandbox runs
as root and has the host's `/dev`. Escaping the sandbox with root inside it is
not a vulnerability. Examples that *are* in scope: privilege escalation by an
unprivileged user through the script, unsafe handling of paths or environment
variables, session data readable by other users, or the script deleting data it
should not.

## Reporting

Please report privately through GitHub's
["Report a vulnerability"](https://github.com/shahverd/tmproot/security/advisories/new)
button on the Security tab, rather than a public issue. You can expect an
initial reply within a week.

## Supported versions

Only the latest release receives fixes.
