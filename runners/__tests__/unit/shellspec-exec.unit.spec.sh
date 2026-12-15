#!/usr/bin/env bash
# src: runners/__tests__/unit/shellspec-exec.unit.spec.sh
# @(#) : BDD unit tests for runners/exec/shellspec-exec.sh resolve_spec_files() and main()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_SPECFILE%/*}/../rg-stub.helper.sh"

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

# @description Run resolve_spec_files in a subshell with get_spec_files redefined
# @arg $1 string Body of the get_spec_files stub
# @arg $@ Arguments of resolve_spec_files
# @stdout status=<N> files=<comma-joined RESOLVED_SPEC_FILES> unknown=<UNKNOWN_SPEC_ARG>
_shx_resolve() {
  local __body="$1"
  shift
  (
    # shellcheck disable=SC1090
    . "$_SHX_SCRIPT"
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
    # shellcheck disable=SC1090
    . "$_SHX_SCRIPT"
    main "$@"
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
    # shellcheck disable=SC1090
    . "$_SHX_SCRIPT"
    eval "$__post"
    printf 'skip=%s\n' "$SKIP_INTEGRATION_TESTS"
  )
}

Describe "T-RUN-SHX: shellspec-exec.sh resolve_spec_files() / main()"
  BeforeEach '_rgs_setup'
  AfterEach '_rgs_teardown'

  Describe "Given: a test type argument"
    Describe "When: get_spec_files prints one spec and succeeds"
      Describe "Then: [T-02-01-01] - the spec is resolved with status 0"
        It "[Normal] T-RUN-SHX-01: status 0, the spec is in RESOLVED_SPEC_FILES"
          When call _shx_resolve "echo ${_SHX_SPEC}" unit
          The output should eq "status=0 files=${_SHX_SPEC} unknown="
        End
      End
    End

    Describe "When: get_spec_files fails"
      Describe "Then: [T-02-02-01] - resolve_spec_files returns 3 with nothing resolved"
        It "[Error] T-RUN-SHX-02: status 3, RESOLVED_SPEC_FILES and UNKNOWN_SPEC_ARG empty"
          When call _shx_resolve 'return 2' unit
          The output should eq "status=3 files= unknown="
        End
      End
    End

    Describe "When: main runs with rg exiting 2"
      Describe "Then: [T-02-02-02] - main exits non-zero and does not run ShellSpec"
        It "[Error] T-RUN-SHX-03: non-zero status, listing error on stderr, no warning, ShellSpec not run"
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
        It "[Edge] T-RUN-SHX-04: exit 0, No spec files warning on stderr, ShellSpec not run"
          When call _shx_main 'exit 1' unit
          The status should be success
          The output should eq "shellspec_ran=no"
          The error should eq "Warning: No spec files found for test type 'unit'"
        End
      End
    End

    Describe "When: main runs with a nonexistent SPEC_SEARCH_ROOT"
      Describe "Then: [T-02-02-03] - main exits non-zero and does not run ShellSpec"
        It "[Error] T-RUN-SHX-05: non-zero status, Error: naming the root, ShellSpec not run"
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

  Describe "Given: the test mode variables"
    Describe "When: nothing is set"
      Describe "Then: [T-01-01-01] - SKIP_INTEGRATION_TESTS stays at the default 1"
        It "[Normal] T-RUN-SHX-06: skip=1"
          When call _shx_mode ':'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and main runs a spec"
      Describe "Then: [T-01-01-02] - ShellSpec is started with SKIP_INTEGRATION_TESTS=0"
        It "[Normal] T-RUN-SHX-07: the stub ShellSpec sees skip=0"
          When call _shx_main_skip 'export INTEGRATION_TEST=1' unit
          The output should eq "shellspec_ran=yes
shellspec_skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=0"
      Describe "Then: [T-01-01-03] - SKIP_INTEGRATION_TESTS stays at 1"
        It "[Normal] T-RUN-SHX-08: skip=1"
          When call _shx_mode 'export INTEGRATION_TEST=0'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=yes"
      Describe "Then: [T-01-02-01] - SKIP_INTEGRATION_TESTS stays at 1"
        It "[Edge] T-RUN-SHX-09: skip=1"
          When call _shx_mode 'export INTEGRATION_TEST=yes'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: --integration is parsed"
      Describe "Then: [T-01-03-01] - SKIP_INTEGRATION_TESTS becomes 0"
        It "[Normal] T-RUN-SHX-10: skip=0"
          When call _shx_mode ':' '_parse_args --integration'
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: the system test type is resolved"
      Describe "Then: [T-01-03-02] - SKIP_INTEGRATION_TESTS becomes 0"
        It "[Normal] T-RUN-SHX-11: skip=0"
          When call _shx_mode ':' "$_SHX_RESOLVE_SYSTEM"
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and --integration is parsed"
      Describe "Then: [T-01-03-03] - SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-RUN-SHX-12: skip=0"
          When call _shx_mode 'export INTEGRATION_TEST=1' '_parse_args --integration'
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and the system test type is resolved"
      Describe "Then: [T-01-03-04] - SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-RUN-SHX-13: skip=0"
          When call _shx_mode 'export INTEGRATION_TEST=1' "$_SHX_RESOLVE_SYSTEM"
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: SKIP_INTEGRATION_TESTS=0 is exported"
      Describe "Then: [T-01-03-05] - the exported 0 is kept"
        It "[Normal] T-RUN-SHX-14: skip=0"
          When call _shx_mode 'export SKIP_INTEGRATION_TESTS=0'
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 meets an exported SKIP_INTEGRATION_TESTS=1"
      Describe "Then: [T-01-04-01] - INTEGRATION_TEST=1 wins and SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-RUN-SHX-15: skip=0"
          When call _shx_mode 'export INTEGRATION_TEST=1 SKIP_INTEGRATION_TESTS=1'
          The output should eq "skip=0"
        End
      End
    End
  End
End
