#!/bin/sh
# Everything that must pass before a commit.
set -eu
cd "$(dirname "$0")"
. tools/env.sh
blood check
blood lint
blood test "$@"
