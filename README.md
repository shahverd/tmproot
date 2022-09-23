# tmproot

Throw-away overlay-root sandbox for Linux. Start a shell whose root is an
overlay on top of your real root; whatever you install or break inside is gone
when you exit.

    ./tmproot

## Sessions

    ./tmproot -S nodejs-test    # create, or resume later

Named sessions keep their changes on disk under `/var/lib/tmproot/sessions`.
