#!/bin/sh

for name in ${BANDITSHELL_SHELL_ENV:-}; do
    unset "$name"
done
unset BANDITSHELL_SHELL_ENV
exec "$@"
