#!/bin/bash
# Privilege wrapper for secret.run: runs "$@" under sudo using the askpass
# helper (password arrives via VPN_SUDO_PASS env, never on a command line).
# No secrets live in this file.
set -uo pipefail
export SUDO_ASKPASS=/tmp/opencode/askpass.sh
export SUDO_ASKPASS_PROMPT="[sudo] password: "
exec sudo -A "$@"
