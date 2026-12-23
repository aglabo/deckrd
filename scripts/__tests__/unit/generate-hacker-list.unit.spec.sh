#!/usr/bin/env bash
# src: scripts/__tests__/unit/generate-hacker-list.unit.spec.sh
# @(#) : BDD unit tests for generate-hacker-list.sh - _parse_args
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
# Sourcing skips main (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/generate-hacker-list.sh"

# Stands in for yq: accepts only -r FILTER FILE, then prints the input as it is
yq() {
  [[ $# -eq 3 && $1 == -r ]] || return 2
  cat "$3"
}

_setup_input() {
  _DIR="$(make_spec_tmpdir)"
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

_main_from_root() {
  (cd "$SHELLSPEC_PROJECT_ROOT" && main "$@")
}

# As in a real run: errexit and pipefail are on, so a failing yq aborts main
_main_strict() {
  (set -eo pipefail; _main_from_root "$@")
}

# Succeeds when $1 is a regular, readable file
_is_readable_file() {
  [[ -f $1 && -r $1 ]]
}

# Runs the script as a command, so the real yq is used instead of the stub
_run_script_from_root() {
  (cd "$SHELLSPEC_PROJECT_ROOT" && bash scripts/generate-hacker-list.sh "$@")
}

_no_real_yq() {
  [[ -z $(type -P yq) ]]
}

_no_jq() {
  [[ -z $(type -P jq) ]]
}

# Prints one line per usage EXAMPLES path (last word, with "/" and ".yaml") that is not a file under the repo root
_missing_example_paths() {
  local path count=0
  while read -r path; do
    count=$((count + 1))
    _is_readable_file "${SHELLSPEC_PROJECT_ROOT}/${path}" || echo "missing: ${path}"
  done < <(usage | awk '/^EXAMPLES:/ { f = 1; next } f && $NF ~ /\/.*\.yaml$/ { print $NF }')
  ((count > 0)) || echo "no example path found"
}

Describe "T-GHL-DI: default input"
  BeforeEach '_setup_input'
  AfterEach '_teardown_input'

  Describe "Given: the script runs from the repo root"
    Describe "When: main is called with no input argument"
      Describe "Then: [T-01-01] - the default file is resolved"
        It "[Normal] T-GHL-DI-01: the header names the real default file"
          When call _main_from_root
          The status should be success
          The line 1 of output should start with "# @(#) Hacker Name List"
          The line 1 of output should include "skills/deckrd/_data/hackers.meta.yaml"
          The stderr should not include "No such file"
        End

        It "[Normal] T-GHL-DI-02: DEFAULT_INPUT is a readable file under the repo root"
          When call _is_readable_file "${SHELLSPEC_PROJECT_ROOT}/${DEFAULT_INPUT}"
          The status should be success
        End
      End
    End

    Describe "When: usage is printed"
      Describe "Then: [T-02-01] - every example path is an existing file"
        It "[Normal] T-GHL-DI-03: the example paths exist under the repo root"
          When call _missing_example_paths
          The output should eq ""
        End
      End
    End

    Describe "When: main is called with an explicit input file"
      Describe "Then: [T-03-01] - that file is read instead of the default"
        It "[Normal] T-GHL-DI-04: the explicit file is read"
          When call _main_from_root "${_DIR}/in.yaml"
          The status should be success
          The line 1 of output should end with "from ${_DIR}/in.yaml"
          The line 2 of output should eq "alpha"
          The line 3 of output should eq "beta"
        End
      End
    End

    Describe "When: main is called with a nonexistent input file"
      Describe "Then: [T-04-01] - it fails without falling back to the default"
        It "[Error] T-GHL-DI-05: a missing explicit file is an error"
          When run _main_strict "${_DIR}/missing.yaml"
          The status should be failure
          The stderr should include "${_DIR}/missing.yaml"
          The output should eq ""
        End
      End
    End
    Describe "When: the script is run with the real yq and no input argument"
      Describe "Then: [T-05-01] - the real default file yields names"
        It "[Normal] T-GHL-DI-06: the default file is parsed by the real yq"
          Skip if "yq is not installed" _no_real_yq
          When run _run_script_from_root
          The status should be success
          The line 1 of output should end with "from skills/deckrd/_data/hackers.meta.yaml"
          The output should include "dijkstra"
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

# Writes the JSON array $1 as the fixture short.json
_write_short_json() {
  printf '%s' "$1" >"${_DIR}/short.json"
}

# Runs main with a jq-backed yq stub that evaluates the real filter on the JSON array $1
_main_via_jq() {
  _write_short_json "$1"
  (
    yq() {
      [[ $# -eq 3 && $1 == -r ]] || return 2
      jq -r "$2" "$3"
    }
    main "${_DIR}/short.json"
  )
}

Describe "T-GHL-SH: .short extraction"
  BeforeEach '_setup_input'
  AfterEach '_teardown_input'

  Describe "Given: entries read through a jq-backed yq"
    Describe "When: main is called"
      Describe "Then: [T-01-01] - entries with short are printed, sorted and deduplicated"
        It "[Normal] T-GHL-SH-01: a single entry with short is printed"
          Skip if "jq is not installed" _no_jq
          When call _main_via_jq '[{"short":"alpha"}]'
          The status should be success
          The line 1 of output should start with "# @(#) Hacker Name List"
          The line 2 of output should eq "alpha"
          The lines of output should eq 2
        End

        It "[Normal] T-GHL-SH-02: unsorted entries with a duplicate are sorted and deduplicated"
          Skip if "jq is not installed" _no_jq
          When call _main_via_jq '[{"short":"beta"},{"short":"alpha"},{"short":"beta"}]'
          The line 2 of output should eq "alpha"
          The line 3 of output should eq "beta"
          The lines of output should eq 3
        End
      End

      Describe "Then: [T-02-01] - entries without a usable short print nothing"
        It "[Error] T-GHL-SH-03: an entry without the short key prints no null"
          Skip if "jq is not installed" _no_jq
          When call _main_via_jq '[{"name":"nobody"}]'
          The output should not include "null"
          The lines of output should eq 1
        End

        It "[Error] T-GHL-SH-04: an explicit null short prints no null"
          Skip if "jq is not installed" _no_jq
          When call _main_via_jq '[{"short":null}]'
          The output should not include "null"
          The lines of output should eq 1
        End

        It "[Error] T-GHL-SH-05: a mixed list skips the entry without short"
          Skip if "jq is not installed" _no_jq
          When call _main_via_jq '[{"short":"beta"},{"name":"nobody"},{"short":"alpha"},{"short":"beta"}]'
          The output should not include "null"
          The line 2 of output should eq "alpha"
          The line 3 of output should eq "beta"
          The lines of output should eq 3
        End
      End

      Describe "Then: [T-03-01] - empty values print nothing"
        It "[Edge] T-GHL-SH-06: an empty string short prints nothing"
          Skip if "jq is not installed" _no_jq
          When call _main_via_jq '[{"short":""}]'
          The lines of output should eq 1
        End

        It "[Edge] T-GHL-SH-07: an empty list prints the header only"
          Skip if "jq is not installed" _no_jq
          When call _main_via_jq '[]'
          The lines of output should eq 1
        End
      End
    End
  End

  Describe "Given: the script is run as a command with the real yq"
    Describe "When: an entry has no short key"
      Describe "Then: [T-04-01] - the real yq prints no null"
        It "[FN check] T-GHL-SH-08: an entry without short prints no null"
          Skip if "yq is not installed" _no_real_yq
          _write_short_json '[{"name":"nobody"}]'
          When run _run_script_from_root "${_DIR}/short.json"
          The status should be success
          The output should not include "null"
          The lines of output should eq 1
        End
      End
    End
  End
End
