#!/usr/bin/env bash
# Deterministic gate for agent tool calls.
#
# Wired up by .github/hooks/copilot-hooks.json as a preToolUse hook. It runs
# before an agent executes a bash command. Exit 2 denies the call, and the JSON
# on stdout carries the reason back to the agent so it can fix the cause.
#
# Stdout is parsed as the hook's decision, so everything meant for a person goes
# to stderr.
#
# It deliberately runs the SAME checks as .githooks/pre-commit rather than a
# parallel set. Two copies of a rule drift; one copy does not.

set -uo pipefail

deny() {
  printf '{"permissionDecision":"deny","permissionDecisionReason":"%s"}\n' "$1"
  exit 2
}

# The layering rule. Cheap, and the one agents break most often.
if grep -rn "package:flutter/" lib/domain/ >&2 2>/dev/null; then
  deny "lib/domain must stay pure Dart. Remove the package:flutter import before running another command."
fi

# Credentials, whether staged or merely written to disk.
if git status --porcelain 2>/dev/null | grep -qE 'google-services\.json|GoogleService-Info\.plist|\.keystore$|\.jks$|\.p12$'; then
  deny "A credential or platform config file is in the working tree. These belong in repository secrets, not in git history."
fi

# Everything the git hook checks, so an agent cannot route around it.
if [ -x .githooks/pre-commit ]; then
  .githooks/pre-commit >&2 || deny ".githooks/pre-commit failed. Run it to see the finding, then fix it."
fi

exit 0
