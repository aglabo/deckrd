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
      _fixture_metrics '{"task_id":"N-012-06","functions":[{"file":"a.sh","name":"f","status":"measured"},{"file":"b.sh","name":"g","status":"deleted"}]}'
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
End
