# tmproot

Throw-away overlay-root sandbox for Linux. Start a shell whose root is an
overlay on top of your real root; whatever you install or break inside is gone
when you exit.

    ./tmproot

## Sessions

    ./tmproot -S nodejs-test    # create, or resume later

Named sessions keep their changes on disk under `/var/lib/tmproot/sessions`.

## Managing sessions

    ./tmproot list
    ./tmproot info nodejs-test
    ./tmproot rm nodejs-test

Use `--disk` for big installs (no RAM cap) and `--save-as NAME` to keep the
result of a throw-away run.
