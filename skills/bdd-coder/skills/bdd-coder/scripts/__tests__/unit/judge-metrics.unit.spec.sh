#!/usr/bin/env bash
# skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/judge-metrics.unit.spec.sh
# @(#) : BDD unit tests for judge-metrics.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016,SC2329

# --- Target ---

# The script under test, run as a subprocess
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/judge-metrics.sh"

# --- Internal helpers ---

# Creates an empty fixture directory. Sets _D to its absolute path
_setup_fixture() {
  _D="$(mktemp -d)"
}

# Removes the fixture directory
_teardown_fixture() {
  rm -rf "$_D"
}

# Writes the metrics JSON to the fixture file _D/metrics.json
# $1: the JSON text
_fixture_metrics() {
  printf '%s\n' "$1" >"${_D}/metrics.json"
}

# Prints the metrics JSON held in _STDIN_JSON (the stdin source of a Data directive)
_stdin_metrics() {
  printf '%s\n' "$_STDIN_JSON"
}

# Succeeds when the JSON on stdin (the subject of a satisfy call) satisfies a jq expression
# $1: the jq expression
_json_ok() {
  jq -e "$1" >/dev/null
}

# --- Tests ---

# judge-metrics.sh reads a metrics JSON file and prints the judgment JSON
Describe 'T-MTR-JDG: judge-metrics.sh'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Context 'When: 正常系'
    It '[Normal] T-MTR-JDG-01: measured function in a file -> prints the judgment JSON shape'
      _fixture_metrics '{"task_id":"T-01-02-01","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should be success
      The output should satisfy _json_ok '.task_id == "T-01-02-01"'
      The output should satisfy _json_ok '(.functions[0] | keys) == ["file","name","status","verdict","verdicts"]'
      The output should satisfy _json_ok '(.functions[0].verdicts | keys) == ["cc","crap","crap_basis"]'
      The output should satisfy _json_ok '(.summary | keys) == ["critical","deleted","pass","unmeasured","warn"]'
    End

    It '[Normal] T-MTR-JDG-02: function with cc 20 -> exits 0 and prints the judgment JSON'
      _fixture_metrics '{"task_id":"T-01-02-01","functions":[{"file":"scripts/a.sh","name":"big","status":"measured","cc":20,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].name == "big"'
    End
  End

  Context 'When: エッジケース'
    It '[Edge] T-MTR-JDG-03: deleted function with no scores -> keeps the entry and counts it as deleted'
      _fixture_metrics '{"task_id":"T-01-02-01","functions":[{"file":"scripts/old.sh","name":"-","status":"deleted"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '(.functions | length) == 1'
      The output should satisfy _json_ok '.functions[0].file == "scripts/old.sh" and .functions[0].status == "deleted"'
      The output should satisfy _json_ok '.summary.deleted == 1'
    End
  End

  # With no file argument, the metrics JSON is read from stdin
  Context 'When: stdin input'
    It '[Normal] T-MTR-JDG-04: measured function on stdin -> prints the same judgment JSON as a file'
      _STDIN_JSON='{"task_id":"T-01-02-01","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":"N/A"}]}'
      _fixture_metrics "$_STDIN_JSON"
      Data _stdin_metrics
      When run command bash "$_SCRIPT"
      The status should equal 0
      The output should equal "$(bash "$_SCRIPT" "${_D}/metrics.json")"
    End

    It '[Normal] T-MTR-JDG-05: function with cc 20 on stdin -> exits 0 and prints the judgment JSON'
      _STDIN_JSON='{"task_id":"T-01-02-01","functions":[{"file":"scripts/a.sh","name":"big","status":"measured","cc":20,"coverage":"N/A","crap":"N/A"}]}'
      Data _stdin_metrics
      When run command bash "$_SCRIPT"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].name == "big"'
    End
  End
  Context 'When: stdin input (エッジケース)'
    It '[Edge] T-MTR-JDG-06: deleted function with no scores on stdin -> keeps the entry and counts it as deleted'
      _STDIN_JSON='{"task_id":"T-01-02-01","functions":[{"file":"scripts/old.sh","name":"-","status":"deleted"}]}'
      Data _stdin_metrics
      When run command bash "$_SCRIPT"
      The status should equal 0
      The output should satisfy _json_ok '(.functions | length) == 1'
      The output should satisfy _json_ok '.functions[0].file == "scripts/old.sh" and .functions[0].status == "deleted"'
      The output should satisfy _json_ok '.summary.deleted == 1'
    End
  End

  # A file path argument that does not exist is an error
  Context 'When: file argument does not exist'
    It '[Error] T-MTR-JDG-07: nonexistent path -> exits 2, names the path on stderr, prints nothing on stdout'
      When run command bash "$_SCRIPT" "${_D}/missing.json"
      The status should equal 2
      The error should include "${_D}/missing.json"
      The output should equal ""
    End
  End

  # Input that is not valid JSON is an error owned by the script (own message prefix, exit 2)
  Context 'When: input is not valid JSON'
    It '[Error] T-MTR-JDG-08: invalid JSON in a file -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics 'not json {'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-09: invalid JSON on stdin -> exits 2, prints the script error on stderr, nothing on stdout'
      _STDIN_JSON='not json {'
      Data _stdin_metrics
      When run command bash "$_SCRIPT"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End
  End

  # A functions value that is not an array is an error owned by the script (own message prefix, exit 2)
  Context 'When: functions is not an array'
    It '[Error] T-MTR-JDG-10: functions is an object -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-012-05","functions":{}}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-11: functions is a string -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-012-05","functions":"abc"}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-12: functions is absent -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-012-05"}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End
  End

  # A function whose status is not measured or deleted is an error owned by the script
  Context 'When: a function has an invalid status'
    It '[Error] T-MTR-JDG-13: status is an unknown string -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-012-06","functions":[{"file":"a.sh","name":"f","status":"unreadable"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-14: status is absent -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-012-06","functions":[{"file":"a.sh","name":"f"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-15: a function entry is not an object -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-012-06","functions":[1]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End
  End

  # A mix of measured and deleted entries is valid
  Context 'When: functions mix measured and deleted'
    It '[Normal] T-MTR-JDG-16: measured and deleted entries -> exits 0, prints the judgment JSON, nothing on stderr'
      _fixture_metrics '{"task_id":"N-012-06","functions":[{"file":"a.sh","name":"f","status":"measured","cc":4},{"file":"b.sh","name":"g","status":"deleted"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The error should equal ""
      The output should satisfy _json_ok '(.functions | length) == 2 and .summary.deleted == 1'
    End
  End

  # An empty functions array is valid and gives an empty judgment
  Context 'When: functions is an empty array'
    It '[Edge] T-MTR-JDG-17: functions [] -> exits 0, prints functions [] and an all-zero summary, nothing on stderr'
      _fixture_metrics '{"task_id":"N-012-07","functions":[]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The error should equal ""
      The output should satisfy _json_ok '.functions == []'
      The output should satisfy _json_ok '.summary == {"pass":0,"warn":0,"critical":0,"unmeasured":0,"deleted":0}'
    End
  End

  # task_id handling: a missing task_id is output as null (not an error), a present one passes through unchanged
  Context 'When: task_id is absent or present'
    It '[Normal] T-MTR-JDG-18: no task_id key -> exits 0, prints task_id null and keeps the function, nothing on stderr'
      _fixture_metrics '{"functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The error should equal ""
      The output should satisfy _json_ok 'has("task_id") and .task_id == null'
      The output should satisfy _json_ok '.functions[0].name == "parse_args"'
    End

    It '[Normal] T-MTR-JDG-19: task_id string present -> exits 0, prints the same task_id unchanged, nothing on stderr'
      _fixture_metrics '{"task_id":"N-012-08","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The error should equal ""
      The output should satisfy _json_ok '.task_id == "N-012-08"'
      The output should satisfy _json_ok '.functions[0].name == "parse_args"'
    End
  End

  # verdicts.cc follows the CC table for a measured function with a numeric cc
  Context 'When: measured function with numeric cc'
    It '[Normal] T-MTR-JDG-20: cc 5 (PASS class) -> verdicts.cc is "PASS"'
      _fixture_metrics '{"task_id":"N-013-01","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":5,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "PASS"'
    End

    It '[Normal] T-MTR-JDG-21: cc 12 (WARN class) -> verdicts.cc is "WARN"'
      _fixture_metrics '{"task_id":"N-013-01","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":12,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "WARN"'
    End

    It '[Normal] T-MTR-JDG-22: cc 20 (CRITICAL class) -> verdicts.cc is "CRITICAL"'
      _fixture_metrics '{"task_id":"N-013-01","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":20,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "CRITICAL"'
    End

    It '[Edge] T-MTR-JDG-23: cc 10 (upper limit of PASS) -> verdicts.cc is "PASS"'
      _fixture_metrics '{"task_id":"N-013-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":10,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "PASS"'
    End

    It '[Edge] T-MTR-JDG-24: cc 11 (lower limit of WARN) -> verdicts.cc is "WARN"'
      _fixture_metrics '{"task_id":"N-013-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":11,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "WARN"'
    End

    It '[Edge] T-MTR-JDG-25: cc 15 (upper limit of WARN) -> verdicts.cc is "WARN"'
      _fixture_metrics '{"task_id":"N-013-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":15,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "WARN"'
    End

    It '[Edge] T-MTR-JDG-26: cc 16 (lower limit of CRITICAL) -> verdicts.cc is "CRITICAL"'
      _fixture_metrics '{"task_id":"N-013-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":16,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "CRITICAL"'
    End

    It '[Edge] T-MTR-JDG-27: cc 10.5 (above 10, not above 15) -> verdicts.cc is "WARN"'
      _fixture_metrics '{"task_id":"N-013-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":10.5,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "WARN"'
    End

    It '[Edge] T-MTR-JDG-28: cc 15.01 (just above 15) -> verdicts.cc is "CRITICAL"'
      _fixture_metrics '{"task_id":"N-013-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":15.01,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "CRITICAL"'
    End

    It '[Edge] T-MTR-JDG-29: cc 15.5 (above 15) -> verdicts.cc is "CRITICAL"'
      _fixture_metrics '{"task_id":"N-013-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":15.5,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "CRITICAL"'
    End
  End

  # verdicts.cc of a measured function whose cc is the string "N/A" is UNMEASURED (never 0)
  Context 'When: measured function with cc "N/A"'
    It '[Normal] T-MTR-JDG-30: measured function with cc "N/A" -> verdicts.cc is "UNMEASURED"'
      _fixture_metrics '{"task_id":"N-013-03","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":"N/A","coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.cc == "UNMEASURED"'
    End
  End

  # A measured function must have cc a number greater than 0 or "N/A": anything else is an error owned by the script
  Context 'When: a measured function has an invalid cc'
    It '[Error] T-MTR-JDG-31: cc -1 -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-013-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":-1,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-32: cc "abc" -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-013-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":"abc","coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-33: cc "n/a" (lowercase) -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-013-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":"n/a","coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-34: cc field missing -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-013-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End

    It '[Edge] T-MTR-JDG-35: cc 0 (boundary of <= 0) -> exits 2, prints the script error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"N-013-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":0,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should start with "judge-metrics: "
      The output should equal ""
    End
  End

  # verdicts.crap of a measured function with a numeric crap follows the CRAP table; crap_basis is "crap"
  Context 'When: measured function with a numeric crap'
    It '[Normal] T-MTR-JDG-36: crap 10 (PASS class) -> verdicts.crap is "PASS" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-01","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":10}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "PASS" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Normal] T-MTR-JDG-37: crap 20 (WARN class) -> verdicts.crap is "WARN" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-01","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":20}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "WARN" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Normal] T-MTR-JDG-38: crap 40 (CRITICAL class) -> verdicts.crap is "CRITICAL" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-01","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":40}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "CRITICAL" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Edge] T-MTR-JDG-39: crap 15 (upper limit of PASS) -> verdicts.crap is "PASS" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":15}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "PASS" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Edge] T-MTR-JDG-40: crap 16 (lower limit of WARN) -> verdicts.crap is "WARN" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":16}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "WARN" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Edge] T-MTR-JDG-41: crap 30 (upper limit of WARN) -> verdicts.crap is "WARN" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":30}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "WARN" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Edge] T-MTR-JDG-42: crap 31 (lower limit of CRITICAL) -> verdicts.crap is "CRITICAL" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":31}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "CRITICAL" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Edge] T-MTR-JDG-43: crap 15.5 (above 15) -> verdicts.crap is "WARN" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":15.5}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "WARN" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Edge] T-MTR-JDG-44: crap 30.01 (above 30) -> verdicts.crap is "CRITICAL" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":30.01}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "CRITICAL" and .functions[0].verdicts.crap_basis == "crap"'
    End

    It '[Edge] T-MTR-JDG-45: crap 30.5 (above 30) -> verdicts.crap is "CRITICAL" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":4,"coverage":"N/A","crap":30.5}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "CRITICAL" and .functions[0].verdicts.crap_basis == "crap"'
    End
  End

  # a deleted function keeps verdicts.crap and verdicts.crap_basis null even when it carries a numeric crap
  Context 'When: deleted function with a numeric crap'
    It '[Edge] T-MTR-JDG-46: deleted with crap 40 -> verdicts.crap and verdicts.crap_basis are null'
      _fixture_metrics '{"task_id":"N-014-02","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"deleted","cc":4,"coverage":"N/A","crap":40}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == null and .functions[0].verdicts.crap_basis == null'
    End
  End

  # a deleted function keeps verdicts.crap and verdicts.crap_basis null even when it carries a numeric cc and crap "N/A" (the fallback is for measured functions only)
  Context 'When: deleted function with a numeric cc and crap "N/A"'
    It '[Edge] T-MTR-JDG-58: deleted with cc 14, crap "N/A" -> verdicts.crap and verdicts.crap_basis are null (no fallback)'
      _fixture_metrics '{"task_id":"N-014-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"deleted","cc":14,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == null and .functions[0].verdicts.crap_basis == null'
    End
  End

  # a measured function with a numeric cc and crap "N/A" is judged by the CC-only fallback table (cc <= 5 PASS, cc > 10 CRITICAL, WARN between)
  Context 'When: measured function with a numeric cc and crap "N/A"'
    It '[Normal] T-MTR-JDG-47: cc 3, crap "N/A" -> verdicts.crap is "PASS" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-03","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":3,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts == {"cc":"PASS","crap":"PASS","crap_basis":"cc-fallback"}'
    End

    It '[Normal] T-MTR-JDG-48: cc 8, crap "N/A" -> verdicts.crap is "WARN" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-03","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":8,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts == {"cc":"PASS","crap":"WARN","crap_basis":"cc-fallback"}'
    End

    It '[Normal] T-MTR-JDG-49: cc 14, crap "N/A" -> verdicts.crap is "CRITICAL" by cc-fallback while verdicts.cc is "WARN"'
      _fixture_metrics '{"task_id":"N-014-03","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":14,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts == {"cc":"WARN","crap":"CRITICAL","crap_basis":"cc-fallback"}'
    End

    It '[Edge] T-MTR-JDG-51: cc 5 (upper limit of PASS), crap "N/A" -> verdicts.crap is "PASS" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":5,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "PASS" and .functions[0].verdicts.crap_basis == "cc-fallback"'
    End

    It '[Edge] T-MTR-JDG-52: cc 6 (5+1), crap "N/A" -> verdicts.crap is "WARN" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":6,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "WARN" and .functions[0].verdicts.crap_basis == "cc-fallback"'
    End

    It '[Edge] T-MTR-JDG-53: cc 10 (upper limit of WARN), crap "N/A" -> verdicts.crap is "WARN" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":10,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "WARN" and .functions[0].verdicts.crap_basis == "cc-fallback"'
    End

    It '[Edge] T-MTR-JDG-54: cc 11 (10+1), crap "N/A" -> verdicts.crap is "CRITICAL" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":11,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "CRITICAL" and .functions[0].verdicts.crap_basis == "cc-fallback"'
    End

    It '[Edge] T-MTR-JDG-55: cc 5.5 (above 5), crap "N/A" -> verdicts.crap is "WARN" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":5.5,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "WARN" and .functions[0].verdicts.crap_basis == "cc-fallback"'
    End

    It '[Edge] T-MTR-JDG-56: cc 10.01 (just above 10), crap "N/A" -> verdicts.crap is "CRITICAL" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":10.01,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "CRITICAL" and .functions[0].verdicts.crap_basis == "cc-fallback"'
    End

    It '[Edge] T-MTR-JDG-57: cc 10.5 (above 10), crap "N/A" -> verdicts.crap is "CRITICAL" and crap_basis is "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-04","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":10.5,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts.crap == "CRITICAL" and .functions[0].verdicts.crap_basis == "cc-fallback"'
    End
  End

  # a numeric crap keeps the CRAP table even when cc is high: the fallback is not used
  Context 'When: measured function with a numeric cc and a numeric crap'
    It '[Normal] T-MTR-JDG-50: cc 14, crap 10 -> verdicts.crap is "PASS" and crap_basis is "crap" (no fallback)'
      _fixture_metrics '{"task_id":"N-014-03","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":14,"coverage":"N/A","crap":10}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts == {"cc":"WARN","crap":"PASS","crap_basis":"crap"}'
    End
  End

  # a measured function with cc "N/A" and crap "N/A" is UNMEASURED in every verdict and has no crap_basis key (N/A is never treated as 0)
  Context 'When: measured function with cc "N/A" and crap "N/A"'
    It '[Normal] T-MTR-JDG-59: cc "N/A", crap "N/A" -> verdicts.cc, verdicts.crap and verdict are "UNMEASURED" and verdicts has no crap_basis key'
      _fixture_metrics '{"task_id":"N-014-05","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":"N/A","coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts == {"cc":"UNMEASURED","crap":"UNMEASURED"} and .functions[0].verdict == "UNMEASURED"'
    End
  End

  # only cc "N/A" with a numeric crap keeps the CRAP table and crap_basis "crap" (the UNMEASURED crap needs both N/A)
  Context 'When: measured function with cc "N/A" and a numeric crap'
    It '[Edge] T-MTR-JDG-60: cc "N/A", crap 10 -> verdicts.cc is "UNMEASURED", verdicts.crap is "PASS" and crap_basis is "crap"'
      _fixture_metrics '{"task_id":"N-014-05","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":"N/A","coverage":"N/A","crap":10}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts == {"cc":"UNMEASURED","crap":"PASS","crap_basis":"crap"}'
    End
  End

  # only crap "N/A" with a numeric cc keeps the CC-only fallback and crap_basis "cc-fallback" (the key is removed only for both N/A)
  Context 'When: measured function with cc 8 and crap "N/A" keeps crap_basis'
    It '[Edge] T-MTR-JDG-61: cc 8, crap "N/A" -> verdicts.crap is "WARN" and has the crap_basis key "cc-fallback"'
      _fixture_metrics '{"task_id":"N-014-05","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"measured","cc":8,"coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts | has("crap_basis") and .crap == "WARN" and .crap_basis == "cc-fallback"'
    End
  End

  # a deleted function keeps all verdicts and verdict null even when cc and crap are both "N/A" (UNMEASURED is for measured functions only)
  Context 'When: deleted function with cc "N/A" and crap "N/A"'
    It '[Edge] T-MTR-JDG-62: deleted with cc "N/A", crap "N/A" -> verdicts.cc, verdicts.crap, verdicts.crap_basis and verdict are null'
      _fixture_metrics '{"task_id":"N-014-05","functions":[{"file":"scripts/a.sh","name":"parse_args","status":"deleted","cc":"N/A","coverage":"N/A","crap":"N/A"}]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.functions[0].verdicts == {"cc":null,"crap":null,"crap_basis":null} and .functions[0].verdict == null'
    End
  End

  # input holding more than one JSON document is an error owned by the script (only one document is allowed)
  Context 'When: the input holds more than one JSON document'
    It '[Normal] T-MTR-JDG-63: two documents -> exits 2, prints the single-document error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"T-01-02-01","functions":[]}
{"task_id":"T-01-02-02","functions":[]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should equal "judge-metrics: input must be a single JSON document"
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-64: two documents, first invalid and last valid -> exits 2, prints the single-document error on stderr, nothing on stdout'
      _fixture_metrics '{"functions":5}
{"functions":[]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should equal "judge-metrics: input must be a single JSON document"
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-65: two documents, first valid and last invalid -> exits 2, prints the single-document error on stderr, nothing on stdout'
      _fixture_metrics '{"functions":[]}
{"functions":5}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should equal "judge-metrics: input must be a single JSON document"
      The output should equal ""
    End

    It '[Edge] T-MTR-JDG-66: three documents -> exits 2, prints the single-document error on stderr, nothing on stdout'
      _fixture_metrics '{"task_id":"T-01-02-01","functions":[]}
{"task_id":"T-01-02-02","functions":[]}
{"task_id":"T-01-02-03","functions":[]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should equal "judge-metrics: input must be a single JSON document"
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-67: two documents on stdin -> exits 2, prints the single-document error on stderr, nothing on stdout'
      _STDIN_JSON='{"task_id":"T-01-02-01","functions":[]}
{"task_id":"T-01-02-02","functions":[]}'
      Data _stdin_metrics
      When run command bash "$_SCRIPT"
      The status should equal 2
      The error should equal "judge-metrics: input must be a single JSON document"
      The output should equal ""
    End
  End

  # a single document is accepted whatever whitespace surrounds it or spreads it over lines (documents are counted, not lines)
  Context 'When: the input is a single JSON document with surrounding whitespace'
    It '[Edge] T-MTR-JDG-68: compact document padded with blank lines and spaces -> exits 0, prints the judgment JSON, nothing on stderr'
      _fixture_metrics '


  {"task_id":"T-01-02-01","functions":[{"file":"a.sh","name":"f","status":"measured","cc":4,"coverage":"N/A","crap":"N/A"}]}


'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.task_id == "T-01-02-01"'
      The output should satisfy _json_ok '(.functions | length) == 1'
      The error should equal ""
    End

    It '[Normal] T-MTR-JDG-69: pretty-printed document spread over indented lines -> exits 0, prints the judgment JSON, nothing on stderr'
      _fixture_metrics '{
  "task_id": "T-01-02-01",
  "functions": [
    {
      "file": "a.sh",
      "name": "f",
      "status": "measured",
      "cc": 4,
      "coverage": "N/A",
      "crap": "N/A"
    }
  ]
}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 0
      The output should satisfy _json_ok '.task_id == "T-01-02-01"'
      The output should satisfy _json_ok '(.functions | length) == 1'
      The error should equal ""
    End
  End

  # the first rows of the validation table: no document, then several documents; a parse error falls back to the first message
  Context 'When: the input is empty or malformed, or several documents are also malformed'
    It '[Edge] T-MTR-JDG-70: empty file -> exits 2, prints the invalid JSON input error on stderr, nothing on stdout'
      # a truly empty (0-byte) file: _fixture_metrics '' would write one newline
      : >"${_D}/metrics.json"
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should equal "judge-metrics: invalid JSON input"
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-71: two documents that are also the wrong shape -> exits 2, prints the single-document error on stderr, nothing on stdout'
      _fixture_metrics '{"functions":5} {"functions":{}}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should equal "judge-metrics: input must be a single JSON document"
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-72: valid document followed by garbage -> exits 2, prints the invalid JSON input error on stderr, nothing on stdout'
      _fixture_metrics '{"functions":[]} not json'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should equal "judge-metrics: invalid JSON input"
      The output should equal ""
    End

    It '[Error] T-MTR-JDG-73: garbage followed by a valid document -> exits 2, prints the invalid JSON input error on stderr, nothing on stdout'
      _fixture_metrics 'not json {"functions":[]}'
      When run command bash "$_SCRIPT" "${_D}/metrics.json"
      The status should equal 2
      The error should equal "judge-metrics: invalid JSON input"
      The output should equal ""
    End
  End
End
