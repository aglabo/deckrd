#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/status.unit.spec.sh
# @(#) : ShellSpec tests for status.sh
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090
# cspell:words xreq

# ============================================================================
# Test base
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# ============================================================================
# Code under test
# ============================================================================

SCRIPT="${DECKRD_SCRIPTS_DIR}/status.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _UNSET - _apply_docs_override marker meaning "unset DECKRD_DOCS"; a unique value that cannot collide with a real path
_UNSET='<unset>'

# _ACTIVE_MODULE - value written to active in session.json; appears at the end of Module Path
_ACTIVE_MODULE='my-ns/my-mod'

# _SENTINEL_DOCS - sentinel put in DECKRD_DOCS; used to confirm the override slot takes top priority
#
# DECKRD_DOCS_DIR (temporary directory) and must be a non-existent path.
# The target is the priority of the displayed string, not path existence.
_SENTINEL_DOCS='/deckrd-sentinel/status-docs-override'

# Functions

# _write_valid_session - write a session.json with an active module to the temporary directory
#
# Neither prog nor lang is written.
#
# @return 0 always
_write_valid_session() {
  _write_session_with_config '' ''
}

# _write_session_with_config - write a session.json with prog / lang to the temporary directory
#
# An empty argument means the key is not written (missing key).
#
# @arg $1 string  value of prog; omit the key if empty
# @arg $2 string  value of lang; omit the key if empty
# @return 0 always
_write_session_with_config() {
  local config=''
  [[ -n "$1" ]] && config+="  \"prog\": \"$1\","$'\n'
  [[ -n "$2" ]] && config+="  \"lang\": \"$2\","$'\n'

  mkdir -p "$DECKRD_LOCAL"
  cat >"${DECKRD_LOCAL}/session.json" <<JSON
{
  "active": "${_ACTIVE_MODULE}",
${config}  "modules": {
    "${_ACTIVE_MODULE}": {
      "current_step": "req",
      "completed": ["module", "req"]
    }
  },
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2026-06-01T00:00:00Z"
}
JSON
}

# _write_changed_session - write a session.json that holds every value, after applying a jq filter to it
#
# @arg $1 string jq filter applied to the full session
# @return 0 always
_write_changed_session() {
  local base='{"active":"my-ns/my-mod","prog":"shell","lang":"ja","ai_model":"sonnet","modules":{"my-ns/my-mod":{"current_step":"req","completed":["module","req"]}},"created_at":"2025-01-01T00:00:00Z","updated_at":"2026-06-01T00:00:00Z"}'
  write_session_fixture "$(jq -c "$1" <<<"$base")"
}

# _write_completed_session - write a session.json whose active module has the given completed value
#
# The current step is req.
#
# @arg $1 string JSON text of completed
# @return 0 always
_write_completed_session() {
  write_session_fixture "{\"active\":\"${_ACTIVE_MODULE}\",\"modules\":{\"${_ACTIVE_MODULE}\":{\"current_step\":\"req\",\"completed\":$1}}}"
}

# _write_no_active_session - write a session.json without an active module to the temporary directory
#
# @return 0 always
_write_no_active_session() {
  mkdir -p "$DECKRD_LOCAL"
  cat >"${DECKRD_LOCAL}/session.json" <<'JSON'
{
  "current_step": "module",
  "completed": ["module"],
  "documents": {},
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2025-01-01T00:00:00Z"
}
JSON
}

# _run_status_with_relative_root - run status.sh with a relative PROJECT_ROOT in a sandbox project
#
# The project is ${DECKRD_TMPDIR}/proj. The directory variables set by the sandbox and the
# spec's bootstrap are removed so that every path is derived from PROJECT_ROOT.
#
# @arg $1 string current directory, relative to DECKRD_TMPDIR
# @arg $2 string PROJECT_ROOT given to status.sh
# @return exit status of status.sh
# @stdout stdout of status.sh
_run_status_with_relative_root() {
  DECKRD_LOCAL="${DECKRD_TMPDIR}/proj/.local/deckrd" _write_valid_session
  (cd "${DECKRD_TMPDIR}/$1" &&
    env -u DECKRD_DOCS_DIR -u DECKRD_LOCAL_DATA -u DECKRD_LOCAL_TEMP -u SESSION_FILE \
      PROJECT_ROOT="$2" bash "$SCRIPT")
}

# _expect_module_path - build the "Module Path:" line that status.sh prints
#
# Built from the display spec (base directory + active module), not by copying the implementation.
#
# @arg $1 string  base directory of Module Path
# @stdout expected "Module Path:" line
_expect_module_path() {
  echo "Module Path:   ${1}/${_ACTIVE_MODULE}"
}

# _apply_docs_override - set DECKRD_DOCS to the precondition of the case
#
# Some cases check that "unset" and "empty" are the same input for init_vars,
# so both can be selected by argument. DECKRD_DOCS_DIR is pointed at
# a temporary directory by setup_deckrd_tmpdir, so it is left alone here.
#
# @arg $1 string  value for DECKRD_DOCS; unset if $_UNSET
# @return 0 always
_apply_docs_override() {
  if [[ "$1" == "$_UNSET" ]]; then
    unset DECKRD_DOCS
  else
    export DECKRD_DOCS="$1"
  fi
}

# _restore_docs_override - restore DECKRD_DOCS touched by the case
#
# Nothing in the repository sets DECKRD_DOCS, so unset is the original state.
#
# @return 0 always
_restore_docs_override() {
  unset DECKRD_DOCS
}

# _spy_jq_read - wrap jq_read of the included status.sh so that its arguments are recorded
#
# jq still runs. The record is a file because jq_read is also called in subshells.
#
# @set _JQ_ARGS path of the record file, one argument per line
# @return 0 always
_spy_jq_read() {
  _JQ_ARGS="${DECKRD_TMPDIR}/deckrd-jq-args"
  : >"$_JQ_ARGS"
  eval "_orig_$(declare -f jq_read)"
  jq_read() {
    printf '%s\n' "$@" >>"$_JQ_ARGS"
    _orig_jq_read "$@"
  }
}

# _local_state - print the file list of DECKRD_LOCAL and the text of session.json
#
# @return 0 always
# @stdout state snapshot, comparable before and after a run
_local_state() {
  find "$DECKRD_LOCAL" | sort
  cat "${DECKRD_LOCAL}/session.json" 2>/dev/null || true
}

# _run_status_keeping_local - run status.sh and fail with 99 when it changed DECKRD_LOCAL
#
# stdout and stderr of status.sh pass through.
#
# @arg $@ string arguments for status.sh
# @return exit status of status.sh, or 99 when the DECKRD_LOCAL snapshot differs after the run
_run_status_keeping_local() {
  local before rc=0
  before="$(_local_state)"
  bash "$SCRIPT" "$@" || rc=$?
  [[ $before == "$(_local_state)" ]] || return 99
  return "$rc"
}
# ============================================================================
# Tests
# ============================================================================

Describe "T-CLI-ST: status.sh"
  Describe "Given: session.json does not exist"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Error] T-CLI-ST-01: Should: exit with status 1 and output 'No session file' message"
        When run bash "$SCRIPT"
        The status should equal 1
        The stderr should include "No session file"
        The output should not include "Error:"
      End
    End
  End

  Describe "Given: session.json exists without active module"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_no_active_session"

    Describe "When: run status"
      It "[Error] T-CLI-ST-02: Should: exit with status 1 and output 'No active module' message"
        When run bash "$SCRIPT"
        The status should equal 1
        The stderr should include "No active module"
        The output should not include "Error:"
      End
    End
  End

  Describe "Given: session.json with active module"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Describe "When: run status"
      It "[Normal] T-CLI-ST-03: Should: exit with status 0, output 'DECKRD Status' header, and display active module name"
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "DECKRD Status"
        The output should include "my-ns/my-mod"
      End

      It "[Normal] T-CLI-ST-20: Should: show the completed steps and the current step of a registered module"
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "Current Step:  req"
        The output should include "Completed:     module, req"
        The output should include "  [✓] module"
        The output should include "  [✓] req"
        The output should include "  [ ] spec"
      End

      It "[Normal] T-CLI-ST-24: Should: print the report with no stderr when no arguments are given"
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "DECKRD Status"
        The output should include "${_ACTIVE_MODULE}"
      End

      It "[Edge] T-CLI-ST-27-01: Should: accept a bare -- and print the report"
        When run bash "$SCRIPT" --
        The status should equal 0
        The stderr should equal ""
        The output should include "DECKRD Status"
      End

      It "[Normal] T-CLI-ST-28: Should: ignore --help and print the report"
        When run bash "$SCRIPT" --help
        The status should equal 0
        The stderr should equal ""
        The output should include "DECKRD Status"
      End
    End
  End

  # Column 1 is the test number, column 2 the arguments (split on spaces), column 3 the stderr message.
  Describe "Given: session.json with active module and unsupported arguments"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Parameters
      '01' '--bogus' 'Error: Unknown option: --bogus'
      '02' '-x' 'Error: Unknown option: -x'
      '03' '--bogus --help' 'Error: Unknown option: --bogus'
    End

    Describe "When: run status"
      It "[Error] T-CLI-ST-25-${1}: Should: exit 1 with '$3' on stderr and print no report for '$2'"
        When run bash "$SCRIPT" $2
        The status should equal 1
        The stderr should include "$3"
        The output should be blank
      End
    End
  End

  Describe "Given: session.json with active module and a positional argument"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Describe "When: run status"
      It "[Error] T-CLI-ST-26: Should: exit 1 with 'Error: Unexpected argument: my-ns/my-mod' on stderr and print no report"
        When run bash "$SCRIPT" my-ns/my-mod
        The status should equal 1
        The stderr should include "Error: Unexpected argument: my-ns/my-mod"
        The output should be blank
      End

      It "[Edge] T-CLI-ST-27-02: Should: exit 1 with 'Error: Unexpected argument: foo' on stderr and print no report after --"
        When run bash "$SCRIPT" -- foo
        The status should equal 1
        The stderr should include "Error: Unexpected argument: foo"
        The output should be blank
      End

      It "[Edge] T-CLI-ST-27-03: Should: exit 1 with 'Error: Unexpected argument:' on stderr and print no report for an empty argument"
        When run bash "$SCRIPT" ""
        The status should equal 1
        The stderr should include "Error: Unexpected argument:"
        The output should be blank
      End
    End
  End
  Describe "Given: session.json with active module and an unknown option"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Describe "When: run status"
      It "[Error] T-CLI-ST-29-01: Should: reject the option and leave session.json and DECKRD_LOCAL unchanged"
        When call _run_status_keeping_local --bogus
        The status should equal 1
        The stderr should include "Error: Unknown option: --bogus"
        The output should be blank
      End
    End
  End

  Describe "Given: session.json does not exist and an unknown option is given"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Error] T-CLI-ST-29-02: Should: report the unknown option, not the missing session, and create nothing"
        When call _run_status_keeping_local --bogus
        The status should equal 1
        The stderr should include "Error: Unknown option: --bogus"
        The stderr should not include "No session file"
        The output should be blank
      End
    End
  End

  Describe "Given: validate_env fails"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    mock_validate_env_failure() {
      # shellcheck disable=SC2329
      validate_env() { echo "Error: jq or jaq is required but not installed." >&2; return 1; }
      export -f validate_env
    }
    unmock_validate_env_failure() {
      unset -f validate_env
    }
    Before "mock_validate_env_failure"
    After "unmock_validate_env_failure"

    Describe "When: run status"
      It "[Error] T-CLI-ST-04: Should: exit with status 1, output the library message to stderr, and keep stdout blank"
        When run bash "$SCRIPT"
        The status should equal 1
        The stderr should include "jq or jaq is required"
        The output should be blank
      End
    End
  End

  Describe "Given: DECKRD_DOCS is unset and DECKRD_DOCS_DIR points to a temporary directory"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Before "_apply_docs_override '$_UNSET'"
    After "_restore_docs_override"

    Describe "When: run status"
      It "[Normal] T-CLI-ST-05: Should: exit with status 0 and display Module Path under DECKRD_DOCS_DIR"
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "$(_expect_module_path "$DECKRD_DOCS_DIR")"
      End
    End
  End

  Describe "Given: DECKRD_DOCS is overridden with the sentinel value"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Before "_apply_docs_override '$_SENTINEL_DOCS'"
    After "_restore_docs_override"

    Describe "When: run status"
      It "[Normal] T-CLI-ST-06: Should: exit with status 0 and display Module Path under the DECKRD_DOCS override"
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "$(_expect_module_path "$_SENTINEL_DOCS")"
      End
    End
  End

  Describe "Given: DECKRD_DOCS is empty and DECKRD_DOCS_DIR points to a temporary directory"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Before "_apply_docs_override ''"
    After "_restore_docs_override"

    Describe "When: run status"
      It "[Edge] T-CLI-ST-07: Should: treat the empty string as unset and display Module Path under DECKRD_DOCS_DIR"
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "$(_expect_module_path "$DECKRD_DOCS_DIR")"
      End
    End
  End

  Describe "Given: DECKRD_DOCS is a relative path"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Describe "When: run status"
      It "[Edge] T-CLI-ST-11: Should: display Module Path anchored at PROJECT_ROOT"
        When run env PROJECT_ROOT=/deckrd-sentinel/root DECKRD_DOCS=rel/docs bash "$SCRIPT"
        The status should equal 0
        The output should include "$(_expect_module_path /deckrd-sentinel/root/rel/docs)"
      End
    End
  End

  Describe "Given: PROJECT_ROOT is a relative path"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Normal] T-CLI-ST-13: Should: PROJECT_ROOT=proj from the parent directory -> Module Path is under proj/docs/.deckrd once"
        When call _run_status_with_relative_root . proj
        The status should equal 0
        The output should include "$(_expect_module_path "${DECKRD_TMPDIR}/proj/docs/.deckrd")"
      End

      It "[Edge] T-CLI-ST-14: Should: PROJECT_ROOT=. -> Module Path is the absolute project docs directory"
        When call _run_status_with_relative_root proj .
        The status should equal 0
        The output should include "$(_expect_module_path "${DECKRD_TMPDIR}/proj/docs/.deckrd")"
      End
    End
  End

  Describe "Given: session.json has prog and lang"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_session_with_config deckrd ja"

    Describe "When: run status"
      It "[Normal] T-CLI-ST-08: Should: exit with status 0 and display Program from session.json on the line before Language"
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "  Program:     deckrd"$'\n'"  Language:    ja"
      End
    End
  End

  Describe "Given: session.json has lang but no prog"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_session_with_config '' ja"

    Describe "When: run status"
      It "[Error] T-CLI-ST-09: Should: exit with status 0 and display 'unknown' as Program when prog is missing"
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "  Program:     unknown"
      End
    End
  End

  Describe "Given: session.json has prog but no lang"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_session_with_config deckrd ''"

    Describe "When: run status"
      It "[Edge] T-CLI-ST-10: Should: keep Language as the document language ('system') even when prog is set"
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "  Language:    system"
        The output should not include "  Language:    deckrd"
      End
    End
  End

  Describe "Given: session.json whose active module is an empty string"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Edge] T-CLI-ST-15: Should: exit with status 1 and report that no module is active"
        printf '%s' '{"active":"","modules":{}}' >"${DECKRD_LOCAL}/session.json"
        When run bash "$SCRIPT"
        The status should equal 1
        The stderr should include "No active module"
      End
    End
  End

  # Column 1 is the test number, column 2 the category, column 3 what the session lacks, column 4 the session.json,
  # column 5 the current step shown, column 6 the line the progress list must contain.
  # Missing module data is shown as nothing completed; it never stops the report
  Describe "Given: session.json without progress data for the active module"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Parameters
      '01' 'Error' 'the active module is missing from modules' '{"active":"my-ns/my-mod","modules":{}}' '' '  [ ] req'
      '02' 'Error' 'there is no modules key' '{"active":"my-ns/my-mod"}' '' '  [ ] req'
      '03' 'Edge' 'the module entry has no completed list' '{"active":"my-ns/my-mod","modules":{"my-ns/my-mod":{"current_step":"req"}}}' 'req' '  [•] req'
      '04' 'Edge' 'the completed list is empty' '{"active":"my-ns/my-mod","modules":{"my-ns/my-mod":{"current_step":"req","completed":[]}}}' 'req' '  [•] req'
    End

    Describe "When: run status"
      It "[$2] T-CLI-ST-19-${1}: Should: exit 0 with no jq error and report nothing completed when $3"
        printf '%s' "$4" >"${DECKRD_LOCAL}/session.json"
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "Active Module: ${_ACTIVE_MODULE}"
        The output should include "Current Step:  $5"
        The output should include "Completed:     none"
        The output should include "$6"
        The output should not include "[✓]"
      End
    End
  End
  Describe "Given: session.json that is not valid JSON"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Error] T-CLI-ST-23: Should: exit non-zero with an error on stderr and print no status report"
        printf '%s' '{"active": "broken' >"${DECKRD_LOCAL}/session.json"
        When run bash "$SCRIPT"
        The status should be failure
        The stderr should not equal ""
        The output should not include "DECKRD Status"
      End
    End
  End

  Describe "Given: workflow progress values at the boundaries"
    Include "$SCRIPT"
    _progress() {
      WORKFLOW_STEPS=(module req spec impl tasks)
      display_progress "$1" "$2"
    }

    Describe "When: run display_progress"
      It "[Edge] T-CLI-ST-16: Should: leave every step unchecked for empty completed and current step"
        When call _progress "" ""
        The output should equal "$(printf '%s\n' 'Workflow Progress:' '  [ ] module' '  [ ] req' '  [ ] spec' '  [ ] impl' '  [ ] tasks')"
      End

      It "[Edge] T-CLI-ST-17: Should: not check a step from a longer or space-suffixed name"
        When call _progress "modules, prerequisite, spec , impl" ""
        The output should equal "$(printf '%s\n' 'Workflow Progress:' '  [ ] module' '  [ ] req' '  [ ] spec' '  [✓] impl' '  [ ] tasks')"
      End

      It "[Normal] T-CLI-ST-18: Should: mark completed steps and the current step"
        When call _progress "module, req" "spec"
        The output should equal "$(printf '%s\n' 'Workflow Progress:' '  [✓] module' '  [✓] req' '  [•] spec' '  [ ] impl' '  [ ] tasks')"
      End
    End
  End

  Describe "Given: DECKRD_DOCS starts with an unexpanded ~"
    Include "$SCRIPT"
    Before "_apply_docs_override '~/notes'"
    After "_restore_docs_override"

    Describe "When: run init_vars"
      It "[Error] T-CLI-ST-12: Should: return 1 with the error on stderr"
        When call init_vars
        The status should equal 1
        The stderr should equal "Error: the docs directory starts with an unexpanded ~: ~/notes"
      End
    End
  End

  Describe "Given: PROJECT_ROOT is empty"
    Include "$SCRIPT"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    _empty_project_root() { PROJECT_ROOT=''; }
    Before "_empty_project_root"

    Describe "When: run init_vars"
      It "[Error] T-CLI-ST-30: Should: return 1 with 'Error: PROJECT_ROOT is required' on stderr"
        When call init_vars
        The status should equal 1
        The stderr should equal "Error: PROJECT_ROOT is required"
      End
    End

    Describe "When: run main"
      # "||" turns errexit off inside main, so only its own check stops it
      _main_or_return() { main || return $?; }

      It "[Error] T-CLI-ST-31: Should: return 1 before check_session, with only the PROJECT_ROOT error"
        When call _main_or_return
        The status should equal 1
        The stderr should equal "Error: PROJECT_ROOT is required"
        The output should be blank
      End
    End
  End

  Describe "Given: session.json with active module and a recorded jq_read"
    Include "$SCRIPT"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"
    Before "_spy_jq_read"

    Describe "When: run main"
      It "[Normal] T-CLI-ST-32: Should: report the session values without passing session.json to jq_read"
        When call main
        The status should equal 0
        The contents of file "$_JQ_ARGS" should not include "${DECKRD_LOCAL}/session.json"
        The output should include "Active Module: ${_ACTIVE_MODULE}"
        The output should include "Current Step:  req"
        The output should include "Completed:     module, req"
      End
    End
  End

  Describe "Given: session.json with every value present"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Normal] T-CLI-ST-33: Should: print the whole report with every value"
        _write_changed_session '.prog = "deckrd" | .modules[.active].current_step = "spec"'
        expected_report() {
          printf '%s\n' 'DECKRD Status' '=============' '' \
            'Active Module: my-ns/my-mod' 'Current Step:  spec' 'Completed:     module, req' '' \
            "$(_expect_module_path "$DECKRD_DOCS_DIR")" '' \
            'Configuration:' '  Program:     deckrd' '  Language:    ja' '  AI Model:    sonnet' '' \
            'Session Info:' '  Created:     2025-01-01T00:00:00Z' '  Updated:     2026-06-01T00:00:00Z' '' \
            'Workflow Progress:' '  [✓] module' '  [✓] req' '  [•] spec' '  [ ] impl' '  [ ] tasks'
        }
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should equal "$(expected_report)"
      End
    End
  End

  Describe "Given: session.json without ai_model and timestamps"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Edge] T-CLI-ST-36: Should: display 'unknown' for AI Model, Created and Updated"
        write_session_fixture '{"active":"my-ns/my-mod","modules":{}}'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "  AI Model:    unknown"
        The output should include "  Created:     unknown"
        The output should include "  Updated:     unknown"
      End
    End
  End

  Describe "Given: a session.json that is only reported on"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Before "_write_valid_session"

    Describe "When: run status"
      It "[Normal] T-CLI-ST-37: Should: leave session.json and DECKRD_LOCAL unchanged"
        When call _run_status_keeping_local
        The status should equal 0
        The output should include "DECKRD Status"
      End
    End
  End

  Describe "Given: session.json that cannot be read as a session"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    # The kv_load reason, then the line of status.sh
    _expect_read_error() {
      printf '%s\n' "$1" "Error: cannot read session: ${DECKRD_LOCAL}/session.json"
    }

    Describe "When: run status"
      It "[Error] T-CLI-ST-40: Should: exit 1 with no report and keep the file for invalid JSON"
        write_session_fixture '{"active": "broken'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "$(_expect_read_error "Error: kv_load: invalid JSON file '${DECKRD_LOCAL}/session.json'")"
        The output should be blank
      End

      It "[Error] T-CLI-ST-41: Should: exit 1 with no report and keep the file for a top-level array"
        write_session_fixture '[]'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "$(_expect_read_error 'Error: _kv_json_to_buff: top-level JSON array is not supported')"
        The output should be blank
      End

      It "[Error] T-CLI-ST-42: Should: exit 1 with no report and keep the file for a null modules"
        write_session_fixture '{"active":"my-ns/my-mod","modules":null}'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "$(_expect_read_error "Error: _kv_json_to_buff: JSON null on the path is not an object")"
        The output should be blank
      End

      It "[Error] T-CLI-ST-43: Should: exit 1 with no report and keep the file for a null active module entry"
        write_session_fixture '{"active":"my-ns/my-mod","modules":{"my-ns/my-mod":null}}'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "$(_expect_read_error "Error: _kv_json_to_buff: JSON null on the path is not an object")"
        The output should be blank
      End

      It "[Error] T-CLI-ST-44: Should: exit 1 with no report and keep the file for an array in prog"
        write_session_fixture '{"active":"my-ns/my-mod","prog":["a"],"modules":{}}'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "$(_expect_read_error "Error: _kv_json_to_buff: array or object value for key 'prog'")"
        The output should be blank
      End

      It "[Error] T-CLI-ST-45: Should: exit 1 with no report and keep the file for an object in current_step"
        write_session_fixture '{"active":"my-ns/my-mod","modules":{"my-ns/my-mod":{"current_step":{}}}}'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "$(_expect_read_error "Error: _kv_json_to_buff: array or object value for key 'current_step'")"
        The output should be blank
      End

      It "[Edge] T-CLI-ST-46: Should: exit 1 with no report and keep the file for a 0-byte session.json"
        : >"${DECKRD_LOCAL}/session.json"
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "$(_expect_read_error "Error: kv_load: no JSON content in file '${DECKRD_LOCAL}/session.json'")"
        The output should be blank
      End

      It "[Error] T-CLI-ST-70: Should: exit 1 with no report and keep the file for a false completed"
        _write_completed_session 'false'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "Error: cannot read session: ${DECKRD_LOCAL}/session.json"
        The output should be blank
      End

      It "[Error] T-CLI-ST-71: Should: exit 1 with no report and keep the file for a non-empty string completed"
        _write_completed_session '"module"'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should equal "Error: cannot read session: ${DECKRD_LOCAL}/session.json"
        The output should be blank
      End
    End
  End

  Describe "Given: a session that stops the report before it is read"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Error] T-CLI-ST-47: Should: report the missing session file and create nothing"
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should include "Error: No session file found."
        The stderr should include "Expected: ${DECKRD_LOCAL}/session.json"
        The stderr should not include "cannot read session"
        The output should be blank
      End

      It "[Error] T-CLI-ST-48: Should: report no active module and keep the file"
        write_session_fixture '{"modules":{}}'
        When call _run_status_keeping_local
        The status should equal 1
        The stderr should include "Error: No active module set in session."
        The stderr should not include "cannot read session"
        The output should be blank
      End
    End
  End

  Describe "Given: a full session.json with one value missing or empty"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Edge] T-CLI-ST-50: Should: display 'unknown' as AI Model when only ai_model is missing"
        _write_changed_session 'del(.ai_model)'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "  AI Model:    unknown"
        The output should include "  Created:     2025-01-01T00:00:00Z"
        The output should include "  Updated:     2026-06-01T00:00:00Z"
      End

      It "[Edge] T-CLI-ST-51: Should: display 'unknown' as Created when only created_at is missing"
        _write_changed_session 'del(.created_at)'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "  Created:     unknown"
        The output should include "  AI Model:    sonnet"
        The output should include "  Updated:     2026-06-01T00:00:00Z"
      End

      It "[Edge] T-CLI-ST-52: Should: display 'unknown' as Updated when only updated_at is missing"
        _write_changed_session 'del(.updated_at)'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "  Updated:     unknown"
        The output should include "  AI Model:    sonnet"
        The output should include "  Created:     2025-01-01T00:00:00Z"
      End

      It "[Edge] T-CLI-ST-55: Should: display 'unknown' as Program when prog is empty"
        _write_changed_session '.prog = ""'
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "  Program:     unknown"
      End

      It "[Edge] T-CLI-ST-56: Should: display 'system' as Language when lang is empty"
        _write_changed_session '.lang = ""'
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "  Language:    system"
      End

      It "[Edge] T-CLI-ST-57: Should: display 'unknown' as AI Model when ai_model is empty"
        _write_changed_session '.ai_model = ""'
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "  AI Model:    unknown"
      End

      It "[Edge] T-CLI-ST-58: Should: display 'unknown' as Created when created_at is empty"
        _write_changed_session '.created_at = ""'
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "  Created:     unknown"
      End

      It "[Edge] T-CLI-ST-59: Should: display 'unknown' as Updated when updated_at is empty"
        _write_changed_session '.updated_at = ""'
        When run bash "$SCRIPT"
        The status should equal 0
        The output should include "  Updated:     unknown"
      End
    End
  End

  Describe "Given: session.json whose module entry is partly filled"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Edge] T-CLI-ST-35: Should: report nothing completed"
        write_session_fixture '{"active":"my-ns/my-mod","modules":{"my-ns/my-mod":{"current_step":"req","completed":null}}}'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "Completed:     none"
        The output should include "  [•] req"
        The output should not include "[✓]"
      End

      It "[Edge] T-CLI-ST-53: Should: display an empty current step when current_step is missing"
        write_session_fixture '{"active":"my-ns/my-mod","modules":{"my-ns/my-mod":{"completed":["module"]}}}'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "Current Step:  "$'\n'"Completed:     module"
      End
    End
  End

  Describe "Given: session.json whose completed value is not a list"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Normal] T-CLI-ST-60: Should: join the values of an object of step names like a list"
        _write_completed_session '{"a":"module","b":"req"}'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "Completed:     module, req"
        The output should include "  [✓] module"
        The output should include "  [✓] req"
        The output should include "  [ ] spec"
      End

      It "[Edge] T-CLI-ST-61: Should: report nothing completed for an empty object"
        _write_completed_session '{}'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "Completed:     none"
        The output should not include "[✓]"
      End

      It "[Edge] T-CLI-ST-62: Should: report nothing completed for the number 0"
        _write_completed_session '0'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include "Completed:     none"
        The output should not include "[✓]"
      End

      It "[Edge] T-CLI-ST-80: Should: report nothing completed for an empty string and keep the file"
        _write_completed_session '""'
        When call _run_status_keeping_local
        The status should equal 0
        The stderr should equal ""
        The output should include "Completed:     none"
        The output should include "  [•] req"
        The output should not include "[✓]"
      End
    End
  End

  Describe "Given: session.json whose active module name has a double quote"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: run status"
      It "[Edge] T-CLI-ST-85: Should: report the entry of an active module whose name has a double quote"
        write_session_fixture '{"active":"a\"b","modules":{"a\"b":{"current_step":"impl","completed":["module","req","spec"]}}}'
        When run bash "$SCRIPT"
        The status should equal 0
        The stderr should equal ""
        The output should include 'Active Module: a"b'$'\n'
        The output should include "Current Step:  impl"
        The output should include "Completed:     module, req, spec"
        The output should include "Module Path:   ${DECKRD_DOCS_DIR}/a\"b"$'\n'
      End
    End
  End

End
