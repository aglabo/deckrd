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
# @stdout The judgment JSON: task_id, functions and summary.
#   verdicts.cc of a measured function with a numeric cc follows the CC table:
#   cc <= 10 PASS, cc > 15 CRITICAL, WARN between (fractions follow the same rule).
#   verdicts.cc of a measured function with cc "N/A" is "UNMEASURED" (never treated as 0).
#   A measured function whose cc is neither a number greater than 0 nor "N/A" (including a missing cc) is an error (exit 2). verdicts.cc is null only for a deleted function.
#   verdicts.crap of a measured function with a numeric crap follows the CRAP table:
#   crap <= 15 PASS, crap > 30 CRITICAL, WARN between (fractions follow the same rule), and verdicts.crap_basis is "crap".
#   verdicts.crap of a measured function with a numeric cc and crap "N/A" (coverage not measured) follows the CC-only fallback table:
#   cc <= 5 PASS, cc > 10 CRITICAL, WARN between (fractions follow the same rule), and verdicts.crap_basis is "cc-fallback".
#   verdicts.crap and verdicts.crap_basis are null for a deleted function and for a measured function with neither a numeric crap nor the fallback case (cc and crap both "N/A" excepted, below).
#   A measured function with cc "N/A" and crap "N/A" has verdicts.crap "UNMEASURED", no verdicts.crap_basis key, and verdict "UNMEASURED".
#   verdict is otherwise still null, and the summary counts are 0 (deleted excepted)
# @stderr "judge-metrics: ..." when the input cannot be read, is not valid JSON, has no functions array, a function is not an object with status measured or deleted, or a measured function has a cc that is not a number greater than 0 or "N/A"
# @exitcode 0 A judgment was printed, whatever the verdicts are
# @exitcode 2 The input file cannot be read, the input is not valid JSON, functions is not an array, a function entry has no valid status, or a measured function has an invalid or missing cc (nothing on stdout)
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
  if ! jq -e '.functions | all(.[]; .status != "measured" or .cc == "N/A" or ((.cc | type) == "number" and .cc > 0))' >/dev/null 2>&1 <<<"$input"; then
    printf 'judge-metrics: cc must be a number greater than 0 or "N/A" for a measured function\n' >&2
    return 2
  fi

  jq 'def crap_table: if . > 30 then "CRITICAL" elif . > 15 then "WARN" else "PASS" end;
  def cc_fallback_table: if . > 10 then "CRITICAL" elif . > 5 then "WARN" else "PASS" end;
  def both_unmeasured: .status == "measured" and .cc == "N/A" and .crap == "N/A";
  {
    task_id,
    functions: [.functions[] | both_unmeasured as $unmeasured | {
      file,
      name,
      status,
      verdicts: ({
        cc: (if .status == "measured" and .cc == "N/A" then "UNMEASURED"
        elif .status == "measured" and (.cc | type) == "number" then
          (if .cc > 15 then "CRITICAL" elif .cc > 10 then "WARN" else "PASS" end)
        else null end),
        crap: (if $unmeasured then "UNMEASURED"
        elif .status == "measured" and (.crap | type) == "number" then
          (.crap | crap_table)
        elif .status == "measured" and .crap == "N/A" and (.cc | type) == "number" then
          (.cc | cc_fallback_table)
        else null end),
        crap_basis: (if .status == "measured" and (.crap | type) == "number" then "crap"
        elif .status == "measured" and .crap == "N/A" and (.cc | type) == "number" then "cc-fallback"
        else null end)
      } | if $unmeasured then del(.crap_basis) else . end),
      verdict: (if $unmeasured then "UNMEASURED" else null end)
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
