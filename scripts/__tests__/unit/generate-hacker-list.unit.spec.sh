#!/usr/bin/env bash
# src: scripts/__tests__/unit/generate-hacker-list.unit.spec.sh
# @(#) : BDD unit tests for generate-hacker-list.sh - _parse_args
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# Sourcing skips main (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/generate-hacker-list.sh"

# Stands in for yq: accepts only the expected filter, then prints the input as it is
yq() {
  [[ $# -eq 3 && $1 == -r && $2 == '.[] | .short' ]] || return 2
  cat "$3"
}

_setup_input() {
  _DIR="$(mktemp -d)"
  printf 'beta\n\n   \nalpha\nbeta\n' >"${_DIR}/in.yaml"
  : >"${_DIR}/empty.yaml"
}

_teardown_input() {
  rm -rf "$_DIR"
}

# Runs main with -o, then prints the written file without its timestamped header
_main_to_file() {
  main -o "${_DIR}/out.txt" "$1" && tail -n +2 "${_DIR}/out.txt"
}

Describe "T-GHL-MN: main"
  BeforeEach '_setup_input'
  AfterEach '_teardown_input'

  Describe "Given: yq returns names with blanks and duplicates"
    Describe "When: main is called"
      Describe "Then: [T-04-01] - prints the header and the sorted unique names"
        It "[Normal] T-GHL-MN-01: a file argument is read and printed to stdout"
          When call main "${_DIR}/in.yaml"
          The status should be success
          The line 1 of output should start with "# @(#) Hacker Name List"
          The line 2 of output should eq "alpha"
          The line 3 of output should eq "beta"
          The lines of output should eq 3
        End

        It "[Normal] T-GHL-MN-02: -i reads stdin"
          Data
            #|b
            #|a
          End
          When call main -i
          The line 2 of output should eq "a"
          The line 3 of output should eq "b"
        End

        It "[Normal] T-GHL-MN-03: -o writes the file and reports on stderr"
          When call _main_to_file "${_DIR}/in.yaml"
          The line 1 of output should eq "alpha"
          The line 2 of output should eq "beta"
          The stderr should eq "Generated: ${_DIR}/out.txt"
        End

        It "[Edge] T-GHL-MN-04: an empty input prints the header only"
          When call main "${_DIR}/empty.yaml"
          The status should be success
          The output should start with "# @(#) Hacker Name List"
          The lines of output should eq 1
        End
      End
    End
  End

  Describe "Given: yq is not installed"
    _main_without_yq() {
      unset -f yq
      PATH="$_DIR" main "${_DIR}/in.yaml"
    }

    Describe "When: main is called"
      Describe "Then: [T-04-02] - reports it and returns 1"
        It "[Error] T-GHL-MN-05: yq is required"
          When run _main_without_yq
          The status should be failure
          The stderr should eq "Error: yq is required"
        End
      End
    End
  End
End

Describe "T-GHL-PA: _parse_args"
  Describe "Given: the script is sourced with default settings"
    Describe "When: _parse_args is called with arguments"
      Describe "Then: [T-01-01] - sets the configuration and returns 0"
        It "[Normal] T-GHL-PA-01: -i sets use_stdin"
          When call _parse_args -i
          The status should be success
          The variable use_stdin should eq "true"
        End

        It "[Normal] T-GHL-PA-02: -o FILE sets output_file"
          When call _parse_args -o list.txt
          The status should be success
          The variable output_file should eq "list.txt"
        End

        It "[Normal] T-GHL-PA-03: a file argument sets input_file"
          When call _parse_args in.yaml
          The status should be success
          The variable input_file should eq "in.yaml"
        End

        It "[Edge] T-GHL-PA-04: no argument keeps the defaults"
          When call _parse_args
          The status should be success
          The variable use_stdin should eq "false"
          The variable output_file should eq ""
          The variable input_file should eq ""
        End
      End

      Describe "Then: [T-01-02] - accepts the getopts argument forms"
        It "[Edge] T-GHL-PA-08: -oFILE sets output_file"
          When call _parse_args -oList.txt
          The status should be success
          The variable output_file should eq "List.txt"
        End

        It "[Edge] T-GHL-PA-09: -io FILE sets use_stdin and output_file"
          When call _parse_args -io list.txt
          The status should be success
          The variable use_stdin should eq "true"
          The variable output_file should eq "list.txt"
        End

        It "[Edge] T-GHL-PA-10: -- ends the options"
          When call _parse_args -- -in.yaml
          The status should be success
          The variable input_file should eq "-in.yaml"
          The variable use_stdin should eq "false"
        End
      End

      Describe "Then: [T-02-01] - reports the parse error and returns 1"
        It "[Error] T-GHL-PA-05: -o without value -> requires a value"
          When call _parse_args -o
          The status should be failure
          The stderr should start with "Error: -o requires a value"
        End

        It "[Error] T-GHL-PA-06: unknown option -> Unknown option"
          When call _parse_args -x
          The status should be failure
          The stderr should start with "Error: Unknown option: -x"
        End
      End
    End
  End

  Describe "Given: the script is run as a command"
    Describe "When: -h is given"
      Describe "Then: [T-03-01] - shows the usage and exits 0"
        It "[Normal] T-GHL-PA-07: -h -> usage"
          When run command bash "${SHELLSPEC_PROJECT_ROOT}/scripts/generate-hacker-list.sh" -h
          The status should be success
          The output should start with "Usage:"
        End
      End
    End
  End
End
