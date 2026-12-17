#!/usr/bin/env bash
# src: runners/exec/__tests__/unit/shellspec-exec.unit.spec.sh
# @(#) : BDD unit tests for shellspec-exec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellspec-exec.unit.spec.sh - BDD spec for shellspec-exec.sh

Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

SCRIPT="${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

# --- internal helpers -------------------------------------------------------

# Constants

# Total number of spec files in the fixture built by setup_temp_specs()
# (unit 6 / integration 1 / system 1 / functional 1)
_FIXTURE_SPEC_COUNT=9

# Functions

#
# @description Install, next to the stub from setup_shellspec_stub(), a ShellSpec stub
#              that reports the integration mode it inherited instead of its argv.
#              Used to prove the flag actually crosses into the ShellSpec process:
#              a mode set inside a subshell never gets that far.
#              Must run after setup_shellspec_stub(); removed with _STUB_DIR by
#              teardown_shellspec_stub() (spec_helper.sh)
# @sideeffect Sets _MODE_STUB
#
_setup_mode_stub() {
  _MODE_STUB="${_STUB_DIR}/shellspec-mode-stub"
  # SC2016: the single quotes are intentional. This line only writes the stub body,
  # so SKIP_INTEGRATION_TESTS must be expanded when the stub runs.
  # With double quotes, the value at write time (unset) would be baked in,
  # and all 3 examples using this stub would see SKIP_INTEGRATION_TESTS=unset
  # shellcheck disable=SC2016
  write_bash_stub "$_MODE_STUB" 'printf "SKIP_INTEGRATION_TESTS=%s" "${SKIP_INTEGRATION_TESTS:-unset}"'
}

#
# @description Build a private tree holding both a real spec root (pkg/__tests__/unit)
#              and a decoy directory whose name merely ends in __tests__. The shared
#              fixture cannot be used here: it is read-only for every example in the run
# @sideeffect Sets _DECOY_ROOT and repoints SPEC_SEARCH_ROOT at it (saving _ORIG_ROOT)
#
_setup_decoy_tree() {
  make_temp_dir _DECOY_ROOT || return 1
  mkdir -p "${_DECOY_ROOT}/not__tests__/unit" "${_DECOY_ROOT}/pkg/__tests__/unit"
  touch "${_DECOY_ROOT}/not__tests__/unit/decoy.spec.sh" "${_DECOY_ROOT}/pkg/__tests__/unit/real.spec.sh"
  _ORIG_ROOT="${SPEC_SEARCH_ROOT:-}"
  # shellcheck disable=SC2034
  SPEC_SEARCH_ROOT="$_DECOY_ROOT"
}

#
# @description Remove the tree built by _setup_decoy_tree() and restore SPEC_SEARCH_ROOT
# @sideeffect removes variable _DECOY_ROOT
#
_teardown_decoy_tree() {
  # shellcheck disable=SC2034
  SPEC_SEARCH_ROOT="${_ORIG_ROOT:-}"
  remove_temp_dir _DECOY_ROOT
}

#
# @description Build a private tree whose spec files all sit three levels deep, both
#              inside node_modules (direct and nested) and outside it, including a
#              directory whose name merely contains node_modules
# @sideeffect Sets _NM_ROOT and repoints SPEC_SEARCH_ROOT at it (saving _ORIG_ROOT)
#
_setup_node_modules_tree() {
  make_temp_dir _NM_ROOT || return 1
  local path
  for path in \
    node_modules/dep/a.unit.spec.sh \
    pkg/node_modules/b.unit.spec.sh \
    pkg/tests/c.unit.spec.sh \
    my_node_modules/dep/d.unit.spec.sh; do
    mkdir -p "${_NM_ROOT}/${path%/*}"
    touch "${_NM_ROOT}/${path}"
  done
  _ORIG_ROOT="${SPEC_SEARCH_ROOT:-}"
  # shellcheck disable=SC2034
  SPEC_SEARCH_ROOT="$_NM_ROOT"
}

#
# @description Remove the tree built by _setup_node_modules_tree() and restore SPEC_SEARCH_ROOT
# @sideeffect removes variable _NM_ROOT
#
_teardown_node_modules_tree() {
  # shellcheck disable=SC2034
  SPEC_SEARCH_ROOT="${_ORIG_ROOT:-}"
  remove_temp_dir _NM_ROOT
}

_SHX_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

# The one spec path a stubbed listing offers
_SHX_SPEC='./a/__tests__/unit/x.spec.sh'

# Post-source snippet: resolve the `system` type against an empty listing
_SHX_RESOLVE_SYSTEM='get_spec_files() { :; }; resolve_spec_files system'

# @description Start a subshell's environment clean, then apply the Case's own
#   Both mode variables are unset first: under `test:sh integration` the parent exports
#   SKIP_INTEGRATION_TESTS=0 into this spec, which would hide the default.
# @arg $1 string Shell snippet with the Case's environment (default: nothing)
_shx_clean_env() {
  unset INTEGRATION_TEST SKIP_INTEGRATION_TESTS
  eval "${1:-:}"
}

# @description Run resolve_spec_files (loaded by Include) in a subshell with get_spec_files redefined
# @arg $1 string Body of the get_spec_files stub
# @arg $@ Arguments of resolve_spec_files
# @stdout status=<N> files=<comma-joined RESOLVED_SPEC_FILES> unknown=<UNKNOWN_SPEC_ARG>
_shx_resolve() {
  local __body="$1"
  shift
  (
    eval "get_spec_files() { ${__body}; }"
    local status=0
    resolve_spec_files "$@" || status=$?
    local IFS=,
    printf 'status=%s files=%s unknown=%s\n' "$status" "${RESOLVED_SPEC_FILES[*]-}" "$UNKNOWN_SPEC_ARG"
  )
}

# @description Run main in a subshell against an empty search root, with nothing real launched
#   A stub rg leads PATH, and SHELLSPEC points at a stub that only leaves a marker file
#   and records the SKIP_INTEGRATION_TESTS it received, so the suite that is running this
#   spec is never started again.
# @arg $1 string Body of the stub rg script
# @arg $@ Arguments of main
# @stdout shellspec_ran=<yes|no> after main returns or exits
# @exitcode Exit status of main
_shx_main() {
  _rgs_write_stub "$1" || return 1
  shift
  printf '#!/usr/bin/env bash\n: > "%s/shellspec.ran"\nprintf "%%s\\n" "${SKIP_INTEGRATION_TESTS-unset}" > "%s/shellspec.skip"\n' "$_RGS_TMP" "$_RGS_TMP" > "${_RGS_TMP}/shellspec"
  local __status=0
  (
    _shx_clean_env "${_SHX_ENV:-}"
    export PATH="${_RGS_TMP}/bin:${PATH}" SHELLSPEC="${_RGS_TMP}/shellspec" SPEC_SEARCH_ROOT="${_SHX_ROOT:-${_RGS_TMP}/root}"
    # A fresh bash: the script has readonly constants and reads its environment on load
    # shellcheck disable=SC2016 # expanded by the child bash
    bash -c '. "$1"; shift; main "$@"' _ "$_SHX_SCRIPT" "$@"
  ) || __status=$?
  [[ -e "${_RGS_TMP}/shellspec.ran" ]] && echo 'shellspec_ran=yes' || echo 'shellspec_ran=no'
  return "$__status"
}

# @description Run _shx_main with SPEC_SEARCH_ROOT pointing at a directory that does not exist
#   The stub rg only matters if the root check is skipped: it would exit 1 (no match) and mask the bug.
# @arg $@ Arguments of main
_shx_main_bad_root() {
  _SHX_ROOT="${_RGS_TMP}/no-such-root" _shx_main 'exit 1' "$@"
}

# @description Run _shx_main with one spec on offer and report the mode the ShellSpec stub received
# @arg $1 string Shell snippet run before sourcing (the Case's own environment)
# @arg $@ Arguments of main
# @stdout shellspec_ran=<yes|no> then shellspec_skip=<value the stub saw>
_shx_main_skip() {
  local __env="$1"
  shift
  _SHX_ENV="$__env" _shx_main "echo ${_SHX_SPEC}" "$@" || return $?
  printf 'shellspec_skip=%s\n' "$(< "${_RGS_TMP}/shellspec.skip")"
}

# @description Print SKIP_INTEGRATION_TESTS as the script leaves it, in a subshell
# @arg $1 string Shell snippet run before sourcing (the Case's own environment)
# @arg $2 string Shell snippet run after sourcing (default: nothing)
# @stdout skip=<value>
_shx_mode() {
  local __env="$1" __post="${2:-:}"
  (
    _shx_clean_env "$__env"
    # A fresh bash: the mode is decided while the script loads
    # shellcheck disable=SC2016 # expanded by the child bash
    bash -c '. "$1"; eval "$2"; printf "skip=%s\n" "$SKIP_INTEGRATION_TESTS"' _ "$_SHX_SCRIPT" "$__post"
  )
}

Describe 'T-EXE-ITT: is_test_type()'
  Describe 'When: Normal cases'
    It '[Normal] T-EXE-ITT-01: returns success for all'
      When call is_test_type 'all'
      The status should be success
    End

    It '[Normal] T-EXE-ITT-02: returns success for unit'
      When call is_test_type 'unit'
      The status should be success
    End

    It '[Normal] T-EXE-ITT-03: returns success for functional'
      When call is_test_type 'functional'
      The status should be success
    End

    It '[Normal] T-EXE-ITT-04: returns success for integration'
      When call is_test_type 'integration'
      The status should be success
    End

    It '[Normal] T-EXE-ITT-05: returns success for system'
      When call is_test_type 'system'
      The status should be success
    End

    It '[Normal] T-EXE-ITT-06: returns success for e2e'
      When call is_test_type 'e2e'
      The status should be success
    End
  End

  Describe 'When: Error cases'
    It '[Error] T-EXE-ITT-07: returns failure for spec'
      When call is_test_type 'spec'
      The status should be failure
    End

    It '[Error] T-EXE-ITT-08: returns failure for unknowntype'
      When call is_test_type 'unknowntype'
      The status should be failure
    End
  End

  Describe 'When: Edge cases'
    It '[Edge] T-EXE-ITT-09: returns failure for empty string'
      When call is_test_type ''
      The status should be failure
    End

    It '[Edge] T-EXE-ITT-10: returns failure for uppercase ALL'
      When call is_test_type 'ALL'
      The status should be failure
    End
  End
End

Describe 'T-EXE-ISF: is_spec_file()'
  Describe 'When: Normal cases'
    It '[Normal] T-EXE-ISF-01: returns success for foo.spec.sh'
      When call is_spec_file 'foo.spec.sh'
      The status should be success
    End

    It '[Normal] T-EXE-ISF-02: returns success for path/to/bar.spec.sh'
      When call is_spec_file 'path/to/bar.spec.sh'
      The status should be success
    End
  End

  Describe 'When: Error cases'
    It '[Error] T-EXE-ISF-03: returns failure for foo.sh'
      When call is_spec_file 'foo.sh'
      The status should be failure
    End

    It '[Error] T-EXE-ISF-04: returns failure for unit'
      When call is_spec_file 'unit'
      The status should be failure
    End
  End

  Describe 'When: Edge cases'
    It '[Edge] T-EXE-ISF-05: returns failure for spec.sh (no .spec. pattern)'
      When call is_spec_file 'spec.sh'
      The status should be failure
    End

    It '[Edge] T-EXE-ISF-06: returns failure for empty string'
      When call is_spec_file ''
      The status should be failure
    End
  End
End

Describe 'get_spec_files()'
  Describe 'T-EXE-GSF: test type expansion'
    Describe 'When: Normal cases'
      Before 'setup_temp_specs'
      After 'teardown_temp_specs'

      It '[Normal] T-EXE-GSF-01: returns spec files under __tests__/ for all'
        When call get_spec_files 'all'
        The output should include '.spec.sh'
        The status should be success
      End

      It '[Normal] T-EXE-GSF-02: returns only unit spec files for unit'
        When call get_spec_files 'unit'
        The output should include '__tests__/unit'
        The status should be success
      End

      It '[Normal] T-EXE-GSF-03: does not include integration files for unit'
        When call get_spec_files 'unit'
        The output should not include '__tests__/integration'
      End

      It '[Normal] T-EXE-GSF-04: filters by glob pattern init* for unit'
        When call get_spec_files 'unit' 'init*'
        The output should include 'init'
        The status should be success
      End

      It '[Normal] T-EXE-GSF-05: filters by exact name kv-store for unit'
        When call get_spec_files 'unit' 'kv-store'
        The output should include 'kv-store'
        The status should be success
      End

      It '[Normal] T-EXE-GSF-06: output paths do not contain backslashes'
        When call get_spec_files 'all'
        # shellcheck disable=SC1003
        The output should not include '\'
      End

      # Verify that a type name resolves to `__tests__/<type>/`
      It '[Normal] T-EXE-GSF-07: returns the functional spec for functional'
        When call get_spec_files 'functional'
        The output should include '__tests__/functional'
        The status should be success
      End

      It '[Normal] T-EXE-GSF-08: collects unit specs from nested __tests__ roots'
        When call get_spec_files 'unit'
        The output should include 'subcommands/__tests__/unit'
        The status should be success
      End

      It '[Normal] T-EXE-GSF-09: returns every fixture spec for all'
        When call get_spec_files 'all'
        The lines of output should equal "$_FIXTURE_SPEC_COUNT"
        The status should be success
      End
    End

    # Path component anchoring. The shared fixture is read-only,
    # so build the decoy directories in a dedicated tree
    Describe 'When: Edge cases'
      Before '_setup_decoy_tree'
      After '_teardown_decoy_tree'

      It '[Edge] T-EXE-GSF-10: collects the real __tests__ root for all'
        When call get_spec_files 'all'
        The output should include 'pkg/__tests__/unit/real.spec.sh'
        The status should be success
      End

      # A directory that merely ends with `__tests__` is not a test root
      It '[Edge] T-EXE-GSF-11: skips a directory that merely ends in __tests__'
        When call get_spec_files 'all'
        The output should not include 'decoy.spec.sh'
      End
    End
  End
End

Describe 'T-EXE-PO: _parse_args()'
  Before 'SKIP_INTEGRATION_TESTS=1'

  Describe 'When: Normal cases'
    It '[Normal] T-EXE-PO-01: removes --integration and sets SKIP_INTEGRATION_TESTS=0'
      When call _parse_args 'unit' '--integration'
      The value "${PARSED_ARGS[*]}" should equal 'unit'
      The variable SKIP_INTEGRATION_TESTS should equal '0'
    End

    It '[Normal] T-EXE-PO-02: removes leading --integration flag'
      When call _parse_args '--integration' 'unit'
      The value "${PARSED_ARGS[*]}" should equal 'unit'
    End

    It '[Normal] T-EXE-PO-03: passes --focus through unchanged'
      When call _parse_args 'unit' '--focus'
      The value "${PARSED_ARGS[*]}" should include 'unit'
      The value "${PARSED_ARGS[*]}" should include '--focus'
    End
  End

  Describe 'When: Error cases'
    It '[Error] T-EXE-PO-05: reports --integration=<value> and returns 1'
      When call _parse_args 'unit' '--integration=1'
      The status should equal 1
      The stderr should equal 'Error: --integration does not take a value'
    End
  End

  Describe 'When: Edge cases'
    It '[Edge] T-EXE-PO-04: leaves PARSED_ARGS empty for no arguments'
      When call _parse_args
      The value "${#PARSED_ARGS[@]}" should equal '0'
    End
  End
End

Describe 'T-EXE-ISG: is_spec_glob()'
  Describe 'When: Normal cases'
    It '[Normal] T-EXE-ISG-01: returns success for runners/libs/__tests__/unit/*.spec.sh'
      When call is_spec_glob 'runners/libs/__tests__/unit/*.spec.sh'
      The status should be success
    End
  End

  Describe 'When: Error cases'
    It '[Error] T-EXE-ISG-02: returns failure for init* (no .spec.sh)'
      When call is_spec_glob 'init*'
      The status should be failure
    End

    It '[Error] T-EXE-ISG-03: returns failure for foo.spec.sh (no glob)'
      When call is_spec_glob 'foo.spec.sh'
      The status should be failure
    End
  End
End

Describe 'expand_spec_glob()'
  Before 'setup_temp_specs'
  After 'teardown_temp_specs'

  Describe 'T-EXE-ESG: glob expansion'
    Describe 'When: Normal cases'
      It '[Normal] T-EXE-ESG-01: returns matching spec files for runners/libs/__tests__/unit/*.spec.sh'
        When call expand_spec_glob 'runners/libs/__tests__/unit/*.spec.sh'
        The output should include '.spec.sh'
        The status should be success
      End
    End

    Describe 'When: Error cases'
      # Reporting the unmatched glob is main()'s job, so the expansion itself stays silent
      It '[Error] T-EXE-ESG-02: exits with 0 and prints nothing for non-matching glob'
        When call expand_spec_glob 'runners/libs/__tests__/unit/nonexistent*.spec.sh'
        The output should be blank
        The stderr should be blank
        The status should be success
      End
    End

    # The shared fixture holds no node_modules, so build one in a dedicated tree
    Describe 'When: Edge cases'
      Before '_setup_node_modules_tree'
      After '_teardown_node_modules_tree'

      # Only a path element exactly equal to node_modules is excluded.
      # The order of the matches is not part of the contract, so it is not asserted
      It '[Edge] T-EXE-ESG-03: omits matches under direct and nested node_modules only'
        When call expand_spec_glob '*/*/*.spec.sh'
        The output should include 'my_node_modules/dep/d.unit.spec.sh'
        The output should include 'pkg/tests/c.unit.spec.sh'
        The lines of output should equal 2
        The status should be success
      End
    End
  End
End

Describe 'T-EXE-RSF: resolve_spec_files()'
  Before 'unset INTEGRATION_TEST'
  Before 'SKIP_INTEGRATION_TESTS=1'
  Before 'setup_temp_specs'
  After 'teardown_temp_specs'

  Describe 'When: Normal cases'
    It '[Normal] T-EXE-RSF-01: returns spec file unchanged for foo.spec.sh'
      When call resolve_spec_files 'foo.spec.sh'
      The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh'
      The status should be success
    End

    # A glob also ends in .spec.sh, so it must not be taken for a literal spec file
    It '[Normal] T-EXE-RSF-02: expands glob pattern runners/libs/__tests__/unit/*.spec.sh'
      When call resolve_spec_files 'runners/libs/__tests__/unit/*.spec.sh'
      The value "${RESOLVED_SPEC_FILES[*]}" should equal 'runners/libs/__tests__/unit/get-filelist.unit.spec.sh'
      The status should be success
    End

    It '[Normal] T-EXE-RSF-03: keeps every spec file when several are given'
      When call resolve_spec_files 'foo.spec.sh' 'bar.spec.sh'
      The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh bar.spec.sh'
      The status should be success
    End

    It '[Normal] T-EXE-RSF-04: mixes spec files and globs in argument order'
      When call resolve_spec_files 'foo.spec.sh' 'runners/libs/__tests__/unit/*.spec.sh'
      The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh runners/libs/__tests__/unit/get-filelist.unit.spec.sh'
      The status should be success
    End

    # _resolve_spec_paths only appends, so resolve_spec_files must clear a previous result first
    It '[Normal] T-EXE-RSF-05: drops a previous result'
      RESOLVED_SPEC_FILES=('stale.spec.sh')
      When call resolve_spec_files 'foo.spec.sh'
      The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh'
      The status should be success
    End

    It '[Normal] T-EXE-RSF-06: expands unit to unit spec files'
      When call resolve_spec_files 'unit'
      The value "${RESOLVED_SPEC_FILES[*]}" should include '__tests__/unit'
      The status should be success
    End

    It '[Normal] T-EXE-RSF-07: sets SKIP_INTEGRATION_TESTS=0 for system'
      When call resolve_spec_files 'system'
      The variable SKIP_INTEGRATION_TESTS should equal '0'
      The value "${RESOLVED_SPEC_FILES[*]}" should include '__tests__/system'
      The status should be success
    End

    # Verify that a type name resolves to `__tests__/<type>/`
    It '[Normal] T-EXE-RSF-08: expands functional to the functional spec'
      When call resolve_spec_files 'functional'
      The value "${RESOLVED_SPEC_FILES[*]}" should include '__tests__/functional'
      The status should be success
    End

    # T-EXE-RSF-06 checks the resolved result; this one checks stderr.
    # Guards against a regression where an unresolved type emits a "No spec files found" warning
    It '[Normal] T-EXE-RSF-09: leaves stderr silent when unit specs are found'
      When call resolve_spec_files 'unit'
      The value "${#RESOLVED_SPEC_FILES[@]}" should not equal '0'
      The stderr should be blank
    End
  End

  # Failures are reported through the exit code and globals only; main() writes the messages
  Describe 'When: Error cases'
    It '[Error] T-EXE-RSF-10: returns 2 and records an unknown test type without writing to stderr'
      When call resolve_spec_files 'unknowntype'
      The variable UNKNOWN_SPEC_ARG should equal 'unknowntype'
      The value "${#RESOLVED_SPEC_FILES[@]}" should equal '0'
      The stderr should be blank
      The status should equal 2
    End

    It '[Error] T-EXE-RSF-11: returns 1 for missing arguments without writing to stderr'
      When call resolve_spec_files
      The value "${#RESOLVED_SPEC_FILES[@]}" should equal '0'
      The stderr should be blank
      The status should equal 1
    End

    It '[Error] T-EXE-RSF-12: rejects a non-spec argument that follows a spec file'
      When call resolve_spec_files 'foo.spec.sh' 'unit'
      The variable UNKNOWN_SPEC_ARG should equal 'unit'
      The value "${#RESOLVED_SPEC_FILES[@]}" should equal '0'
      The stderr should be blank
      The status should equal 2
    End

    # The fixture has no e2e directory (intentionally omitted by runners/libs/__tests__/spec_helper.sh)
    It '[Error] T-EXE-RSF-13: succeeds silently with an empty result when no spec matches the type'
      When call resolve_spec_files 'e2e'
      The value "${#RESOLVED_SPEC_FILES[@]}" should equal '0'
      The stderr should be blank
      The status should be success
    End

    It '[Error] T-EXE-RSF-14: records a glob that matches nothing and keeps the other targets'
      When call resolve_spec_files 'foo.spec.sh' 'runners/libs/__tests__/unit/nonexistent*.spec.sh'
      The value "${RESOLVED_SPEC_FILES[*]}" should equal 'foo.spec.sh'
      The value "${UNMATCHED_SPEC_GLOBS[*]}" should equal 'runners/libs/__tests__/unit/nonexistent*.spec.sh'
      The stderr should be blank
      The status should be success
    End
  End

  # Error state from a previous call must not leak into the next one
  Describe 'When: Edge cases'
    It '[Edge] T-EXE-RSF-15: clears UNKNOWN_SPEC_ARG and UNMATCHED_SPEC_GLOBS from a previous call'
      UNKNOWN_SPEC_ARG='stale'
      UNMATCHED_SPEC_GLOBS=('stale*.spec.sh')
      When call resolve_spec_files 'foo.spec.sh'
      The variable UNKNOWN_SPEC_ARG should equal ''
      The value "${#UNMATCHED_SPEC_GLOBS[@]}" should equal '0'
      The status should be success
    End
  End

  # Status of the listing behind a test type, with get_spec_files stubbed
  Describe 'Fixture: stubbed listing'
    Describe "Given: a test type argument"
      Describe "When: get_spec_files prints one spec and succeeds"
        Describe "Then: [T-02-01-01] - the spec is resolved with status 0"
          It "[Normal] T-EXE-RSF-16: status 0, the spec is in RESOLVED_SPEC_FILES"
            When call _shx_resolve "echo ${_SHX_SPEC}" unit
            The output should eq "status=0 files=${_SHX_SPEC} unknown="
          End
        End
      End

      Describe "When: get_spec_files fails"
        Describe "Then: [T-02-02-01] - resolve_spec_files returns 3 with nothing resolved"
          It "[Error] T-EXE-RSF-17: status 3, RESOLVED_SPEC_FILES and UNKNOWN_SPEC_ARG empty"
            When call _shx_resolve 'return 2' unit
            The output should eq "status=3 files= unknown="
          End
        End
      End
    End
  End
End

Describe 'T-EXE-MRS: main()'
  Before 'unset INTEGRATION_TEST'
  Before 'SKIP_INTEGRATION_TESTS=1'
  Before 'setup_temp_specs'
  Before 'setup_shellspec_stub'
  Before '_setup_mode_stub'
  After 'teardown_shellspec_stub'
  After 'teardown_temp_specs'

  Describe 'When: Normal cases'
    It '[Normal] T-EXE-MRS-01: forwards an option placed after the spec file to ShellSpec'
      When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" 'foo.spec.sh' '--repair'
      The output should equal '[foo.spec.sh][--repair]'
      The status should be success
    End

    It '[Normal] T-EXE-MRS-02: keeps the value of a value-taking option out of the targets'
      When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" 'foo.spec.sh' '--format' 'documentation'
      The output should equal '[foo.spec.sh][--format][documentation]'
      The status should be success
    End

    It '[Normal] T-EXE-MRS-03: consumes --integration itself and forwards the remaining options'
      When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" 'foo.spec.sh' '--integration' '--repair'
      The output should equal '[foo.spec.sh][--repair]'
      The status should be success
    End

    # If main() sets SKIP_INTEGRATION_TESTS inside a subshell, ShellSpec receives
    # the default of 1 and integration tests are silently skipped.
    # Unit tests of _parse_args() / resolve_spec_files() do not take this path,
    # so verify here the value the ShellSpec process actually received
    It '[Normal] T-EXE-MRS-04: hands SKIP_INTEGRATION_TESTS=0 to ShellSpec for --integration'
      When run env SHELLSPEC="$_MODE_STUB" bash "$SCRIPT" 'foo.spec.sh' '--integration'
      The output should equal 'SKIP_INTEGRATION_TESTS=0'
      The status should be success
    End

    It '[Normal] T-EXE-MRS-05: hands SKIP_INTEGRATION_TESTS=0 to ShellSpec for the system type'
      When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_MODE_STUB" bash "$SCRIPT" 'system'
      The output should equal 'SKIP_INTEGRATION_TESTS=0'
      The status should be success
    End
  End

  Describe 'When: Error cases'
    # ShellSpec strips trailing newlines from captured stderr, so a stray blank
    # line is invisible to 'The lines of stderr'. Count the lines in-pipeline and
    # propagate the script exit code via PIPESTATUS.
    It '[Error] T-EXE-MRS-06: writes exactly one stderr line for an unknown argument'
      When run bash -c "bash \"$SCRIPT\" unknowntype 2>&1 1>/dev/null | grep -c ^; exit \${PIPESTATUS[0]}"
      The output should equal '1'
      The status should equal 1
    End

    It '[Error] T-EXE-MRS-07: reports the unknown argument on stderr'
      When run bash "$SCRIPT" unknowntype
      The stderr should include "Unknown argument 'unknowntype'"
      The output should be blank
      The status should equal 1
    End

    # resolve_spec_files() stays silent, so the warning must come from main()
    It '[Error] T-EXE-MRS-13: warns about a glob that matches nothing and exits 0 without running ShellSpec'
      When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" 'nonexistent/*.spec.sh'
      The stderr should equal "Warning: No spec files found matching glob 'nonexistent/*.spec.sh'"
      The output should be blank
      The status should be success
    End

    # The fixture has no e2e directory (intentionally omitted by runners/libs/__tests__/spec_helper.sh)
    It '[Error] T-EXE-MRS-14: warns about a test type with no spec and exits 0 without running ShellSpec'
      When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" 'e2e'
      The stderr should equal "Warning: No spec files found for test type 'e2e'"
      The output should be blank
      The status should be success
    End

    It '[Error] T-EXE-MRS-15: warns about an unmatched glob and still runs the other spec files'
      When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" 'foo.spec.sh' 'nonexistent/*.spec.sh'
      The stderr should equal "Warning: No spec files found matching glob 'nonexistent/*.spec.sh'"
      The output should equal '[foo.spec.sh]'
      The status should be success
    End
  End

  Describe 'When: Edge cases'
    It '[Edge] T-EXE-MRS-08: launches ShellSpec with the target alone when no option is given'
      When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" 'foo.spec.sh'
      The output should equal '[foo.spec.sh]'
      The status should be success
    End

    It '[Edge] T-EXE-MRS-09: launches ShellSpec with every spec file given'
      When run env SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" 'foo.spec.sh' 'bar.spec.sh'
      The output should equal '[foo.spec.sh][bar.spec.sh]'
      The status should be success
    End

    It '[Edge] T-EXE-MRS-10: keeps SKIP_INTEGRATION_TESTS=1 for a plain unit run'
      When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_MODE_STUB" bash "$SCRIPT" 'unit'
      The output should equal 'SKIP_INTEGRATION_TESTS=1'
      The status should be success
    End

    # `pnpm run test:sh` calls this runner without arguments. Without a default type,
    # the standard test command would always fail
    It '[Edge] T-EXE-MRS-11: falls back to the all suite when no argument is given'
      When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT"
      The output should include '__tests__/unit/'
      The output should include '__tests__/system/'
      The status should be success
    End

    It '[Edge] T-EXE-MRS-12: falls back to the all suite when only options are given'
      When run env SPEC_SEARCH_ROOT="$TEMP_DIR" SHELLSPEC="$_SHELLSPEC_STUB" bash "$SCRIPT" '--repair'
      The output should include '__tests__/unit/'
      The output should include '[--repair]'
      The status should be success
    End
  End

  # main() against a stub rg and a stub ShellSpec, for listing failures
  Describe 'Fixture: stub rg'
    BeforeEach '_rgs_setup'
    AfterEach '_rgs_teardown'

    Describe "Given: a test type argument"
      Describe "When: main runs with rg exiting 2"
        Describe "Then: [T-02-02-02] - main exits non-zero and does not run ShellSpec"
          It "[Error] T-EXE-MRS-16: non-zero status, listing error on stderr, no warning, ShellSpec not run"
            When call _shx_main 'exit 2' unit
            The status should be failure
            The output should eq "shellspec_ran=no"
            The error should include "Error:"
            The error should include "spec file listing failed"
            The error should not include "No spec files found"
            The error should not include "Unknown argument"
          End
        End
      End

      Describe "When: main runs with rg exiting 1 (no spec file)"
        Describe "Then: [T-02-03-01] - main warns and exits 0 without running ShellSpec"
          It "[Edge] T-EXE-MRS-17: exit 0, No spec files warning on stderr, ShellSpec not run"
            When call _shx_main 'exit 1' unit
            The status should be success
            The output should eq "shellspec_ran=no"
            The error should eq "Warning: No spec files found for test type 'unit'"
          End
        End
      End

      Describe "When: main runs with a nonexistent SPEC_SEARCH_ROOT"
        Describe "Then: [T-02-02-03] - main exits non-zero and does not run ShellSpec"
          It "[Error] T-EXE-MRS-18: non-zero status, Error: naming the root, ShellSpec not run"
            When call _shx_main_bad_root unit
            The status should be failure
            The output should eq "shellspec_ran=no"
            The error should include "Error:"
            The error should include "no-such-root"
            The error should not include "No spec files found"
          End
        End
      End
    End
  End
End

#
# Test mode decided from INTEGRATION_TEST and SKIP_INTEGRATION_TESTS.
# --integration alone is covered by T-EXE-PO-01, the system type alone by T-EXE-RSF-07.
#
Describe 'T-EXE-TM: test mode variables'
  BeforeEach '_rgs_setup'
  AfterEach '_rgs_teardown'

  Describe "Given: the test mode variables"
    Describe "When: nothing is set"
      Describe "Then: [T-01-01-01] - SKIP_INTEGRATION_TESTS stays at the default 1"
        It "[Normal] T-EXE-TM-01: skip=1"
          When call _shx_mode ':'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and main runs a spec"
      Describe "Then: [T-01-01-02] - ShellSpec is started with SKIP_INTEGRATION_TESTS=0"
        It "[Normal] T-EXE-TM-02: the stub ShellSpec sees skip=0"
          When call _shx_main_skip 'export INTEGRATION_TEST=1' unit
          The output should eq "shellspec_ran=yes
shellspec_skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=0"
      Describe "Then: [T-01-01-03] - SKIP_INTEGRATION_TESTS stays at 1"
        It "[Normal] T-EXE-TM-03: skip=1"
          When call _shx_mode 'export INTEGRATION_TEST=0'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=yes"
      Describe "Then: [T-01-02-01] - SKIP_INTEGRATION_TESTS stays at 1"
        It "[Edge] T-EXE-TM-04: skip=1"
          When call _shx_mode 'export INTEGRATION_TEST=yes'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and --integration is parsed"
      Describe "Then: [T-01-03-03] - SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-EXE-TM-05: skip=0"
          When call _shx_mode 'export INTEGRATION_TEST=1' '_parse_args --integration'
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and the system test type is resolved"
      Describe "Then: [T-01-03-04] - SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-EXE-TM-06: skip=0"
          When call _shx_mode 'export INTEGRATION_TEST=1' "$_SHX_RESOLVE_SYSTEM"
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: SKIP_INTEGRATION_TESTS=0 is exported"
      Describe "Then: [T-01-03-05] - the exported 0 is kept"
        It "[Normal] T-EXE-TM-07: skip=0"
          When call _shx_mode 'export SKIP_INTEGRATION_TESTS=0'
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 meets an exported SKIP_INTEGRATION_TESTS=1"
      Describe "Then: [T-01-04-01] - INTEGRATION_TEST=1 wins and SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-EXE-TM-08: skip=0"
          When call _shx_mode 'export INTEGRATION_TEST=1 SKIP_INTEGRATION_TESTS=1'
          The output should eq "skip=0"
        End
      End
    End
  End
End
