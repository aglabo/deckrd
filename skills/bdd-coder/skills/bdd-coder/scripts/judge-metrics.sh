#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/judge-metrics.sh
# @(#) : metrics judge
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

set -euo pipefail

#
# @description Print the judgment JSON for a metrics JSON file or stdin
# @arg $1 string The path of the metrics JSON file (optional: stdin when omitted)
# @stdout The judgment JSON: task_id, functions and summary
# @stderr "judge-metrics: ..." when the input cannot be read, is not valid JSON, has no functions array, or a function is not an object with status measured or deleted
# @exitcode 0 A judgment was printed, whatever the verdicts are
# @exitcode 2 The input file cannot be read, the input is not valid JSON, functions is not an array, or a function entry has no valid status (nothing on stdout)
#
judge_metrics() {
  local input
  # cat reads stdin when no file argument is given
  if ! input="$(cat -- "$@" 2>/dev/null)"; then
    printf 'judge-metrics: cannot read input: %s\n' "${1:-stdin}" >&2
    return 2
  fi
  if ! jq -e . >/dev/null 2>&1 <<<"$input"; then
    printf 'judge-metrics: invalid JSON input\n' >&2
    return 2
  fi
  if ! jq -e 'type == "object" and (.functions | type == "array")' >/dev/null 2>&1 <<<"$input"; then
    printf 'judge-metrics: functions must be an array\n' >&2
    return 2
  fi
  if ! jq -e '.functions | all(.[]; type == "object" and (.status == "measured" or .status == "deleted"))' >/dev/null 2>&1 <<<"$input"; then
    printf 'judge-metrics: each function must have status measured or deleted\n' >&2
    return 2
  fi

  jq '{
    task_id,
    functions: [.functions[] | {
      file,
      name,
      status,
      verdicts: {cc: null, crap: null, crap_basis: null},
      verdict: null
    }],
    summary: {
      pass: 0,
      warn: 0,
      critical: 0,
      unmeasured: 0,
      deleted: ([.functions[] | select(.status == "deleted")] | length)
    }
  }' <<<"$input"
}

if [[ ${BASH_SOURCE[0]} == "${0}" ]]; then
  judge_metrics "$@"
fi
