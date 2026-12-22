#!/usr/bin/env bash
# src: scripts/__tests__/unit/setup-dev-env.unit.spec.sh
# @(#) : BDD unit tests for setup-dev-env.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
# Sourcing skips main (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/setup-dev-env.sh"

_CI_VARS=(CI GITHUB_ACTIONS GITLAB_CI CIRCLECI JENKINS_HOME TRAVIS BUILDKITE DRONE TF_BUILD)

_clear_ci() {
  unset "${_CI_VARS[@]}"
}

_setup_tools() {
  _TOOLS="$(make_spec_tmpdir)"
}

_teardown_tools() {
  rm -rf "$_TOOLS"
}

Describe "T-SDE-CI: is_ci_environment"
  BeforeEach '_clear_ci'

  Describe "Given: no CI variable is set"
    Describe "When: is_ci_environment is called"
      Describe "Then: [T-03-01] - returns 1"
        It "[Normal] T-SDE-CI-01: returns failure"
          When call is_ci_environment
          The status should be failure
        End

        It "[Edge] T-SDE-CI-02: an empty CI variable counts as unset"
          _empty_ci() { CI="" is_ci_environment; }
          When call _empty_ci
          The status should be failure
        End
      End
    End
  End

  Describe "Given: one CI variable is set"
    Describe "When: is_ci_environment is called"
      Describe "Then: [T-03-02] - returns 0"
        Parameters
          "01" CI
          "02" GITHUB_ACTIONS
          "03" GITLAB_CI
          "04" CIRCLECI
          "05" JENKINS_HOME
          "06" TRAVIS
          "07" BUILDKITE
          "08" DRONE
          "09" TF_BUILD
        End

        It "[Normal] T-SDE-CI-03-$1: detects $2"
          _with_var() {
            export "$1=1"
            is_ci_environment
          }
          When run _with_var "$2"
          The status should be success
        End
      End
    End
  End
End

Describe "T-SDE-LH: setup_lefthook"
  Describe "Given: lefthook is not on PATH"
    is_lefthook_available() { return 1; }

    Describe "When: setup_lefthook is called"
      Describe "Then: [T-04-01] - returns 1 with a hint"
        It "[Error] T-SDE-LH-01: reports that lefthook is not found"
          When call setup_lefthook
          The status should be failure
          The stderr should include "lefthook not found"
        End
      End
    End
  End

  Describe "Given: lefthook is on PATH"
    Describe "When: setup_lefthook is called"
      Describe "Then: [T-04-02] - installs the hooks only when needed"
        It "[Normal] T-SDE-LH-02: installed hooks are left as they are"
          lefthook() { [[ $1 == check-install ]]; }
          When call setup_lefthook
          The status should be success
          The output should eq "lefthook hooks are already installed."
        End

        It "[Normal] T-SDE-LH-03: missing hooks are installed"
          lefthook() { [[ $1 == install ]]; }
          When call setup_lefthook
          The status should be success
          The output should include "installed successfully"
        End

        It "[Error] T-SDE-LH-04: a failed install returns 1"
          lefthook() { return 1; }
          When call setup_lefthook
          The status should be failure
          The output should include "Installing"
          The stderr should include "lefthook install failed"
        End
      End
    End
  End
End

Describe "T-SDE-SS: setup_shellspec"
  BeforeEach '_setup_tools'
  AfterEach '_teardown_tools'

  Describe "Given: a target directory"
    Describe "When: setup_shellspec is called"
      Describe "Then: [T-05-01] - clones only when shellspec is absent"
        It "[Normal] T-SDE-SS-01: an existing shellspec is not cloned again"
          git() { echo "unexpected clone" >&2; return 1; }
          : >"${_TOOLS}/shellspec"
          When call setup_shellspec "$_TOOLS"
          The status should be success
          The output should eq "shellspec is already installed in $_TOOLS"
        End

        It "[Edge] T-SDE-SS-02: a path with spaces is passed to git unchanged"
          git() { echo "git:${*: -1}"; }
          When call setup_shellspec "${_TOOLS}/a b"
          The status should be success
          The output should include "installed successfully to ${_TOOLS}/a b"
        End

        It "[Error] T-SDE-SS-03: a failed clone over an existing directory gives a hint"
          git() { return 1; }
          When call setup_shellspec "$_TOOLS"
          The status should be failure
          The output should include "Installing"
          The stderr should include "already exists but is incomplete"
        End
      End
    End
  End
End

Describe "T-SDE-IT: is_agla_tool_installed"
  BeforeEach '_setup_tools'
  AfterEach '_teardown_tools'

  Describe "Given: an incomplete tool directory"
    Describe "When: is_agla_tool_installed is called"
      Describe "Then: [T-06-02] - returns 1"
        Parameters
          "01" "node_modules/.bin is missing" "t/bin"
          "02" "bin is missing" "t/node_modules/.bin"
          "03" "the checkout is missing" "."
        End

        It "[Error] T-SDE-IT-01-$1: $2"
          mkdir -p "${_TOOLS}/$3"
          When call is_agla_tool_installed t "$_TOOLS"
          The status should be failure
        End
      End
    End
  End
End

Describe "T-SDE-AT: setup_agla_tool"
  BeforeEach '_setup_tools'
  AfterEach '_teardown_tools'

  _make_installed() { mkdir -p "${_TOOLS}/t/bin" "${_TOOLS}/t/node_modules/.bin"; }

  Describe "Given: a tools directory"
    Describe "When: setup_agla_tool is called"
      Describe "Then: [T-06-01] - runs only the missing steps"
        It "[Normal] T-SDE-AT-01: an installed tool is skipped"
          _make_installed
          When call setup_agla_tool t "$_TOOLS"
          The status should be success
          The output should eq "t is already installed in ${_TOOLS}/t"
        End

        It "[Edge] T-SDE-AT-02: a checkout without dependencies is not cloned again"
          mkdir -p "${_TOOLS}/t/bin"
          git() { echo "unexpected clone" >&2; return 1; }
          pnpm() { return 0; }
          When call setup_agla_tool t "$_TOOLS"
          The status should be success
          The output should include "t installed successfully"
        End

        It "[Error] T-SDE-AT-03: a failed clone returns 1"
          git() { return 1; }
          When call setup_agla_tool t "$_TOOLS"
          The status should be failure
          The output should include "Installing"
          The stderr should eq "Error: t installation failed"
        End

        It "[Error] T-SDE-AT-04: a failed pnpm install returns 1"
          git() { return 0; }
          pnpm() { return 1; }
          When call setup_agla_tool t "$_TOOLS"
          The status should be failure
          The output should include "Installing"
          The stderr should include "t pnpm install failed"
        End

        It "[Normal] T-SDE-AT-05: a missing tool is cloned, installed and reported with the PATH hint"
          # The clone destination is the last argument; pnpm gets it after --dir
          git() { mkdir -p "${*: -1}/bin"; }
          pnpm() { mkdir -p "$2/node_modules/.bin"; }
          When call setup_agla_tool t "$_TOOLS"
          The status should be success
          The output should include "installed successfully"
          The output should include "Add to PATH:"
          The path "${_TOOLS}/t/bin" should be directory
          The path "${_TOOLS}/t/node_modules/.bin" should be directory
        End
      End
    End
  End
End

Describe "T-SDE-MN: main"
  BeforeEach '_clear_ci'

  # Each stub prints its arguments, and fails when its step name is _FAILING_STEP
  _step() { echo "$*"; [[ " $* " != *" ${_FAILING_STEP:-none} "* ]]; }
  setup_lefthook() { _step lefthook "$@"; }
  setup_shellspec() { _step shellspec "$@"; }
  setup_agla_tool() { _step tool "$@"; }

  # Prints the output expected when every step ran with the shellspec directory $1
  _all_steps() {
    printf '%s\n' "Local development environment detected." lefthook "shellspec $1" \
      "tool agla-dev-tools" "tool agla-doc-tools"
  }

  Describe "Given: the setup steps are stubbed"
    Describe "When: main is called"
      Describe "Then: [T-07-01] - runs every step with the chosen directory"
        It "[Normal] T-SDE-MN-01: no argument uses the default directory"
          When call main
          The status should be success
          The output should eq "$(_all_steps .tools/shellspec)"
        End

        It "[Edge] T-SDE-MN-02: an empty argument uses the default directory"
          When call main ""
          The status should be success
          The output should eq "$(_all_steps .tools/shellspec)"
        End

        It "[Normal] T-SDE-MN-06: a directory argument is passed to setup_shellspec"
          When call main tools/spec
          The status should be success
          The output should eq "$(_all_steps tools/spec)"
        End
      End

      Describe "Then: [T-07-03] - returns 1 after every step ran"
        Parameters
          "01" lefthook
          "02" shellspec
          "03" agla-dev-tools
          "04" agla-doc-tools
        End

        It "[Error] T-SDE-MN-03-$1: $2 fails"
          _FAILING_STEP="$2"
          When call main
          The status should be failure
          The output should eq "$(_all_steps .tools/shellspec)"
        End
      End

      Describe "Then: [T-07-02] - skips every step"
        It "[Normal] T-SDE-MN-04: in CI"
          _in_ci() { CI=1 main; }
          When call _in_ci
          The status should be success
          The output should eq "CI environment detected. Skipping dev tools install."
        End

        It "[Normal] T-SDE-MN-05: -h shows the usage"
          When call main -h
          The status should be success
          The output should start with "Usage:"
        End
      End
    End
  End
End

Describe "T-SDE-PA: _parse_args"
  Describe "Given: the script is sourced"
    Describe "When: _parse_args is called with arguments"
      Describe "Then: [T-01-01] - sets the options and returns 0"
        It "[Normal] T-SDE-PA-01: a directory argument sets OPTIONS[SHELLSPEC_DIR]"
          shellspec_dir() { _parse_args "$@" && echo "${OPTIONS[SHELLSPEC_DIR]}"; }
          When call shellspec_dir tools/spec
          The status should be success
          The output should eq "tools/spec"
        End

        It "[Edge] T-SDE-PA-05: no argument leaves OPTIONS[SHELLSPEC_DIR] empty"
          shellspec_dir() { _parse_args "$@" && echo "[${OPTIONS[SHELLSPEC_DIR]}]"; }
          When call shellspec_dir
          The status should be success
          The output should eq "[]"
        End

        It "[Edge] T-SDE-PA-04: extra arguments are ignored"
          shellspec_dir() { _parse_args "$@" && echo "${OPTIONS[SHELLSPEC_DIR]}"; }
          When call shellspec_dir tools/spec extra
          The status should be success
          The output should eq "tools/spec"
        End

        It "[Normal] T-SDE-PA-02: -h sets OPTIONS[SHOW_HELP]"
          show_help() { _parse_args "$@" && echo "${OPTIONS[SHOW_HELP]}"; }
          When call show_help -h
          The status should be success
          The output should eq "true"
        End
      End

      Describe "Then: [T-02-01] - reports the parse error and returns 1"
        It "[Error] T-SDE-PA-03: unknown option -> Unknown option"
          When call _parse_args -x
          The status should be failure
          The stderr should eq "Error: Unknown option: -x"
        End
      End
    End
  End
End
