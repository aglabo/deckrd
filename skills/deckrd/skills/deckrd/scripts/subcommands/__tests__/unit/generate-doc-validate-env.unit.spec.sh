#!/usr/bin/env bash
# generate-doc-validate-env.unit.spec.sh - ShellSpec tests for the validate_env guard in generate-doc.sh
#
# Unit test design:
#   - Like the other 4 entry scripts (init / project / status / update), generate-doc.sh must call
#     `validate_env || exit 1` at top level
#     right after loading the libraries.
#     Only module.sh calls it inside main (T-CLI-MOD-15 checks that it does not run on source).
#     Only validate_env exports jqexe, so without it jq_read
#     falls back to the literal jq and every command fails where only jaq exists.
#   - Static checks read the source text. The wiring fails if either the source line or the call line
#     is missing, so the two are checked in separate cases.
#   - An existence check alone would miss the guard moving after the feature libraries.
#     A separate case compares line numbers, mechanically keeping the same "guard first" shape as the 4 entries.
#   - The functional checks run generate-doc.sh in a subprocess without sourcing it.
#     Sourcing would run the top-level validate_env in the spec's own shell,
#     and the stub's return value would end the whole spec.
#   - The subprocess is started with no arguments. It stops at the doc_type check,
#     so the AI CLI (claude) is never started.
#   - All reads and writes are confined to a tmpdir. Without isolation the subprocess
#     resolves SESSION_FILE to the developer's real .local/deckrd/session.json,
#     and the spec becomes flaky depending on that file's state.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# ============================================================================
# Test infrastructure
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP" --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# ============================================================================
# Code under test
# ============================================================================

# generate-doc.sh is not sourced. What is checked is the source text and the behavior
# when it is started as a subprocess (see Unit test design at the top).

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _STUB_MARKER - mark that the validate_env stub was called. A unique value that collides with no implementation message
_STUB_MARKER='STUB-VALIDATE-ENV-CALLED'

# _PROCEEDED_MESSAGE - implementation message marking that execution got past validate_env (to the doc_type check)
_PROCEEDED_MESSAGE='prompt or @keyword is required'

# _GUARD_PATTERN - regex matching the top-level guard line. Shared by the existence check and the order check
_GUARD_PATTERN='^validate_env \|\| exit 1$'

# _FEATURE_LIB_PATTERNS - source lines of the feature libraries that must be loaded after the guard
#
# Only validate_env exports jqexe, so once these libraries
# call jq_read at top level, things break unless the guard comes first.
_FEATURE_LIB_PATTERNS=(
  '^\. .*session\.lib\.sh'
  '^\. .*config\.lib\.sh'
  '^\. .*ai-runner\.lib\.sh'
  '^\. .*doc\.lib\.sh'
)

# _ORDER_OK - output when the order check passes. A unique value distinguishable from failure messages with a reason
_ORDER_OK='guard-before-feature-libs'

# Functions

# _setup_isolated_env - isolate the subprocess read/write targets into a tmpdir
#
# setup_deckrd_tmpdir points DECKRD_LOCAL_DATA / DECKRD_DOCS_DIR at the tmpdir,
# so SESSION_FILE resolves to a missing path inside the tmpdir and config_init quietly returns 0.
# DECKRD_DOCS is pinned too. This keeps the main() fallback from
# falling to git rev-parse --show-toplevel and writing to the real repository's docs/.deckrd.
#
# @return 0 always
_setup_isolated_env() {
  setup_deckrd_tmpdir
  export DECKRD_DOCS="${DECKRD_DOCS_DIR}"
}

# _teardown_isolated_env - clean up the tmpdir and the exported validate_env stub
#
# A leftover stub would be inherited by later subprocesses as a validate_env nobody asked for,
# so always remove it along with the tmpdir. unset -f returns 0 even if undefined.
#
# @return 0 always
_teardown_isolated_env() {
  unset -f validate_env
  unset DECKRD_DOCS
  teardown_deckrd_tmpdir
}

# _source_has_pattern - check whether a regex appears in the generate-doc.sh source
#
# Shares the file read among static checks that only look for existence.
# The path is relative to SUBCOMMANDS_DIR.
#
# @arg $1 string pattern  regex passed to grep -E
# @stdout "found" if present, "absent" otherwise
# @return 0 always
_source_has_pattern() {
  local _pattern="$1"
  if grep -qE "$_pattern" "${SUBCOMMANDS_DIR}/generate-doc.sh"; then
    printf 'found\n'
  else
    printf 'absent\n'
  fi
}

# _first_line_matching - return the first line number in the generate-doc.sh source that matches a regex
#
# The path is relative to SUBCOMMANDS_DIR, as in _source_has_pattern.
#
# @arg $1 string pattern  regex passed to grep -E
# @stdout first matching line number. 0 if none match
# @return 0 always
_first_line_matching() {
  local _pattern="$1" _line
  _line="$(grep -nE "$_pattern" "${SUBCOMMANDS_DIR}/generate-doc.sh" | head -n 1 | cut -d: -f1)"
  printf '%s\n' "${_line:-0}"
}

# _utils_before_guard - report whether utils.lib.sh (which defines validate_env) is sourced before the guard
#
# @stdout "found" if the source line exists and comes before the guard, otherwise "absent"
# @return 0 always
_utils_before_guard() {
  local _utils_line _guard_line
  _utils_line="$(_first_line_matching '^\. .*utils\.lib\.sh')"
  _guard_line="$(_first_line_matching "$_GUARD_PATTERN")"
  if [[ $_utils_line != 0 && $_guard_line != 0 ]] && ((_utils_line < _guard_line)); then
    printf 'found\n'
  else
    printf 'absent\n'
  fi
}

# _guard_order_report - report in one line whether the validate_env guard comes before the 4 feature libraries
#
# _first_line_matching returns 0 for absent. 0 means "absent", not "earliest line",
# so confirm each pattern matched at least once before comparing line numbers.
# Otherwise a change that deletes the source line or the guard line would pass as "order OK".
#
# @stdout $_ORDER_OK if the order is right, otherwise one line with the reason
# @return 0 always
_guard_order_report() {
  local _guard_line
  _guard_line="$(_first_line_matching "$_GUARD_PATTERN")"
  if [[ "$_guard_line" == '0' ]]; then
    printf 'absent: %s\n' "$_GUARD_PATTERN"
    return 0
  fi

  local _pattern _lib_line
  for _pattern in "${_FEATURE_LIB_PATTERNS[@]}"; do
    _lib_line="$(_first_line_matching "$_pattern")"
    if [[ "$_lib_line" == '0' ]]; then
      printf 'absent: %s\n' "$_pattern"
      return 0
    fi
    if ((_guard_line > _lib_line)); then
      printf 'guard at line %s is after %s at line %s\n' "$_guard_line" "$_pattern" "$_lib_line"
      return 0
    fi
  done

  printf '%s\n' "$_ORDER_OK"
}

# _run_generate_doc_with_stubbed_validate_env - run generate-doc.sh with validate_env replaced
#
# utils.lib.sh (validate_env) has a guard that does not overwrite validate_env if already defined,
# so the exported stub takes priority over the implementation. generate-doc.sh is started with no arguments
# and stopped at the doc_type check so that the AI CLI is not started.
# stdin comes from /dev/null so it cannot hang even if a future order reaches `cat`.
#
# @arg $1 int rc  exit status the stub returns (0 = validation success, 1 = validation failure)
# @stdout stdout of generate-doc.sh (usage etc.)
# @stderr stub marker and stderr of generate-doc.sh
# @return exit status of generate-doc.sh
_run_generate_doc_with_stubbed_validate_env() {
  local _rc="$1"
  # Embed rc and the marker in the stub body. export -f passes only the function's definition text to the child,
  # so a form that references the caller's local variables would not deliver the values
  eval "validate_env() { printf '%s\\n' '${_STUB_MARKER}' >&2; return ${_rc}; }"
  export -f validate_env
  bash "${SUBCOMMANDS_DIR}/generate-doc.sh" </dev/null
}

# ============================================================================
# Tests
# ============================================================================

# Wiring of the validate_env call in generate-doc.sh.
# The guard is in the same position and shape as the other 4 entries,
# and a validate_env failure must not proceed to later processing.
Describe "T-SUB-VE: validate_env call wiring in generate-doc.sh"

  Before "_setup_isolated_env"
  After "_teardown_isolated_env"

  Describe "Given: the source text of the fixed generate-doc.sh"
    # Check that the wiring exists statically and is ordered like the 4 entries
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-VE-01: sources utils.lib.sh (validate_env) before the guard"
        When call _utils_before_guard
        The output should equal "found"
        The stderr should be blank
      End

      It "Then: [Normal] T-SUB-VE-02: has validate_env || exit 1 at top level"
        When call _source_has_pattern "$_GUARD_PATTERN"
        The output should equal "found"
        The stderr should be blank
      End

      It "Then: [Normal] T-SUB-VE-05: the guard comes before the sources of the 4 feature libraries (session, config, ai-runner, doc)"
        When call _guard_order_report
        The output should equal "$_ORDER_OK"
        The stderr should be blank
      End

      It "Then: [Normal] T-SUB-VE-06: sources utils.lib.sh explicitly"
        When call _source_has_pattern '^\. .*utils\.lib\.sh'
        The output should equal "found"
        The stderr should be blank
      End
    End
  End

  Describe "Given: a subprocess run of generate-doc.sh with validate_env replaced by a stub"
    # Check that the wiring takes effect at run time
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-VE-03: stub returns 0 -> it is called and execution proceeds"
        When run _run_generate_doc_with_stubbed_validate_env 0
        The status should equal 1
        The stderr should include "$_STUB_MARKER"
        The stderr should include "$_PROCEEDED_MESSAGE"
        The output should include 'Usage: generate-doc.sh'
      End
    End

    Describe "When: error case"
      It "Then: [Error] T-SUB-VE-04: stub returns 1 -> exits non-zero and does not proceed"
        When run _run_generate_doc_with_stubbed_validate_env 1
        The status should not equal 0
        The stderr should include "$_STUB_MARKER"
        The stderr should not include "$_PROCEEDED_MESSAGE"
        The output should be blank
      End
    End
  End
End
