#!/usr/bin/env bash
set -eo pipefail
# Git Bash curl needs path translation for the verifier temporary files.
unset MSYS_NO_PATHCONV
mkdir -p evidence
bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml -v 2>&1 | tee evidence/strict.log