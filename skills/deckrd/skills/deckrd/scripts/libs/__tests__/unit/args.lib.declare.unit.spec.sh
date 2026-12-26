#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/args.lib.declare.unit.spec.sh
# @(#) : ShellSpec unit tests for args.lib.sh (declarative argument parser) - declarations
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2034

. "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
bootstrap --no-finalize

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/args.lib.sh"
. "${SCRIPT}"

# --- Internal helpers ---

# _aini_positional_count_after_second_init - declare with args_positional, call args_init, and print the element count of _ARGS_POSITIONAL
#
# @stdout element count of _ARGS_POSITIONAL
_aini_positional_count_after_second_init() {
  args_init
  args_positional project type
  args_init
  echo "${#_ARGS_POSITIONAL[@]}"
}

# _aini_options_stale_after_second_init - put a stale key in OPTIONS, call args_init, and print whether the key remains
#
# @stdout "set" (key remains) or "unset" (key removed)
_aini_options_stale_after_second_init() {
  args_init
  # shellcheck disable=SC2154 # stale is an associative array key
  OPTIONS[stale]=x
  args_init
  if [[ -v 'OPTIONS[stale]' ]]; then echo "set"; else echo "unset"; fi
}

# _aini_options_set_stale_after_second_init - put a stale key in OPTIONS_SET, call args_init, and print whether the key remains
#
# @stdout "set" (key remains) or "unset" (key removed)
_aini_options_set_stale_after_second_init() {
  args_init
  OPTIONS_SET[stale]=true
  args_init
  if [[ -v 'OPTIONS_SET[stale]' ]]; then echo "set"; else echo "unset"; fi
}

# _aini_init_inside_function - call args_init inside a function, then write to OPTIONS after the function returns
#
# @stdout line 1: value of OPTIONS[k] / line 2: output of declare -p OPTIONS
_aini_init_inside_function() {
  _aini_wrapper() { args_init; }
  _aini_wrapper
  # shellcheck disable=SC2154 # k is an associative array key
  OPTIONS[k]=v
  echo "${OPTIONS[k]}"
  declare -p OPTIONS
}

# _aini_parse_after_second_init - declare and parse --force, redeclare with args_init, then parse --force again
#
# Returns 9 (broken precondition) if the first parse_args fails.
#
# @return exit status of the second parse_args
_aini_parse_after_second_init() {
  args_init
  args_flag force --force
  parse_args --force || return 9
  args_init
  args_flag verbose --verbose
  parse_args --force
}

# _aflg_parse_force - declare args_flag force <opts...>, run parse_args, and print OPTIONS[force]
#
# @arg $1 string opts option names to declare (space-separated)
# @arg $@ string args arguments passed to parse_args
# @stdout value of OPTIONS[force] ("<unset>" if unset)
# @return exit status of parse_args
_aflg_parse_force() {
  local opts="$1" rc=0
  shift
  args_init
  # shellcheck disable=SC2086 # opts is word-split on purpose
  args_flag force $opts
  parse_args "$@" || rc=$?
  echo "${OPTIONS[force]:-<unset>}"
  return "$rc"
}

# _aval_parse - declare args_value <key> <default> <opts...>, run parse_args, and print OPTIONS[key]
#
# @arg $1 string key     key to declare
# @arg $2 string default default value
# @arg $3 string opts    option names to declare (space-separated)
# @arg $@ string args    arguments passed to parse_args
# @stdout value of OPTIONS[key] ("<unset>" if unset, empty stays empty)
# @return exit status of parse_args
_aval_parse() {
  local key="$1" default="$2" opts="$3" rc=0
  shift 3
  args_init
  # shellcheck disable=SC2086 # opts is word-split on purpose
  args_value "$key" "$default" $opts
  parse_args "$@" || rc=$?
  echo "${OPTIONS[$key]-<unset>}"
  return "$rc"
}

# _apos_parse - declare args_positional project type, run parse_args, and print the positional keys
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: project=<OPTIONS[project]> / line 2: type=<OPTIONS[type]> ("<unset>" if unset)
# @return exit status of parse_args
_apos_parse() {
  local rc=0
  args_init
  args_positional project type
  parse_args "$@" || rc=$?
  echo "project=${OPTIONS[project]-<unset>}"
  echo "type=${OPTIONS[type]-<unset>}"
  return "$rc"
}

# _parg_set_positional - declare args_positional project type, run parse_args, and print OPTIONS_SET
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: project=<OPTIONS_SET[project]> / line 2: type=<OPTIONS_SET[type]>
# @return exit status of parse_args
_parg_set_positional() {
  local rc=0
  args_init
  args_positional project type
  parse_args "$@" || rc=$?
  _parg_print_set project type
  return "$rc"
}

# _parg_set_two_positionals - declare args_flag force --force and args_positional project type, run parse_args, and print the results
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: force=<OPTIONS[force]> / line 2: project=<OPTIONS[project]> / line 3: type=<OPTIONS[type]>
# @return exit status of parse_args
_parg_set_two_positionals() {
  local rc=0
  args_init
  args_flag force --force
  args_positional project type
  parse_args "$@" || rc=$?
  echo "force=${OPTIONS[force]-<unset>}"
  echo "project=${OPTIONS[project]-<unset>}"
  echo "type=${OPTIONS[type]-<unset>}"
  return "$rc"
}

# _parg_print_set - print the OPTIONS_SET value for each given key
#
# @arg $@ string keys keys of OPTIONS_SET
# @stdout one line per key: <key>=<OPTIONS_SET[key]> ("<unset>" if unset)
_parg_print_set() {
  local key
  for key in "$@"; do
    echo "${key}=${OPTIONS_SET[$key]-<unset>}"
  done
}

Describe "args.lib.sh"
  Describe "T-LIB-AINI: args_init"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-AINI-03: clears the existing _ARGS_POSITIONAL"
        When call _aini_positional_count_after_second_init
        The status should equal 0
        The output should equal "0"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AINI-04: clears stale OPTIONS keys"
        When call _aini_options_stale_after_second_init
        The status should equal 0
        The output should equal "unset"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AINI-05: clears stale OPTIONS_SET keys"
        When call _aini_options_set_stale_after_second_init
        The status should equal 0
        The output should equal "unset"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AINI-06: empties ARGS_ERROR and returns 0"
        ARGS_ERROR="old"
        When call args_init
        The status should equal 0
        The variable ARGS_ERROR should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-AINI-07: called right after source in a fresh bash with set -u, creates global associative arrays"
        # shellcheck disable=SC2016 # $1 is expanded in the child bash
        When run bash -u -c '. "$1"; args_init; declare -p OPTIONS OPTIONS_SET _ARGS_KEY_OF _ARGS_TYPE' _ "${SCRIPT}"
        The status should equal 0
        The line 1 of output should start with "declare -A OPTIONS"
        The line 2 of output should start with "declare -A OPTIONS_SET"
        The line 3 of output should start with "declare -A _ARGS_KEY_OF"
        The line 4 of output should start with "declare -A _ARGS_TYPE"
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-AINI-08: OPTIONS stays a global associative array even when called inside a function"
        When call _aini_init_inside_function
        The status should equal 0
        The line 1 of output should equal "v"
        The line 2 of output should start with "declare -A OPTIONS"
        The stderr should equal ""
      End
    End

    Describe "When: state transitions"
      It "Then: [Normal] T-LIB-AINI-09: after re-initialization, --force declared the first time becomes unknown"
        When call _aini_parse_after_second_init
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --force"
        The output should equal ""
        The stderr should equal ""
      End
    End
  End

  Describe "T-LIB-AFLG: args_flag"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-AFLG-01: false when not given"
        When call _aflg_parse_force "--force"
        The status should equal 0
        The output should equal "false"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AFLG-02: true when --force is given"
        When call _aflg_parse_force "--force" --force
        The status should equal 0
        The output should equal "true"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AFLG-03: the same key is true when the alias -f is given"
        When call _aflg_parse_force "-f --force" -f
        The status should equal 0
        The output should equal "true"
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-AFLG-05: giving the same flag twice succeeds and stays true"
        When call _aflg_parse_force "--force" --force --force
        The status should equal 0
        The output should equal "true"
        The variable ARGS_ERROR should equal ""
        The stderr should equal ""
      End
    End
  End

  Describe "T-LIB-AVAL: args_value"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-AVAL-01: default value when not given"
        When call _aval_parse model sonnet "--model"
        The status should equal 0
        The output should equal "sonnet"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AVAL-02: an empty default stays empty"
        When call _aval_parse model "" "--model"
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AVAL-03: a space-separated value overrides the default"
        When call _aval_parse model sonnet "--model" --model opus
        The status should equal 0
        The output should equal "opus"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AVAL-04: the short alias -m sets the same key"
        When call _aval_parse model sonnet "-m --model --ai-model" -m opus
        The status should equal 0
        The output should equal "opus"
        The stderr should equal ""
      End
    End

    Describe "When: whitespace boundaries of the value"
      Parameters
        "01" "  opus  "
        "02" " "
      End

      It "Then: [Edge] T-LIB-AVAL-08-$1: the value '$2' is stored untrimmed"
        When call _aval_parse model sonnet "--model" --model "$2"
        The status should equal 0
        The output should equal "$2"
      End
    End
  End

  Describe "T-LIB-APOS: args_positional"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-APOS-01: exactly as many positionals as declared are assigned in declaration order"
        When call _apos_parse foo bar
        The status should equal 0
        The line 1 of output should equal "project=foo"
        The line 2 of output should equal "type=bar"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-APOS-02: missing positionals become empty strings"
        When call _apos_parse foo
        The status should equal 0
        The line 1 of output should equal "project=foo"
        The line 2 of output should equal "type="
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-APOS-04: all keys are empty strings when no positional is given"
        When call _apos_parse
        The status should equal 0
        The line 1 of output should equal "project="
        The line 2 of output should equal "type="
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-APOS-05: positional order is kept even with options in between"
        When call _parg_set_two_positionals foo --force bar
        The status should equal 0
        The line 1 of output should equal "force=true"
        The line 2 of output should equal "project=foo"
        The line 3 of output should equal "type=bar"
        The stderr should equal ""
      End
    End

    Describe "When: empty and whitespace arguments"
      It "Then: [Edge] T-LIB-APOS-06: an empty argument takes its slot and does not shift the next one"
        When call _apos_parse "" bar
        The status should equal 0
        The line 1 of output should equal "project="
        The line 2 of output should equal "type=bar"
      End

      It "Then: [Edge] T-LIB-APOS-07: surrounding whitespace of a positional is kept"
        When call _apos_parse " foo " bar
        The status should equal 0
        The line 1 of output should equal "project= foo "
      End

      It "Then: [Edge] T-LIB-APOS-08: an explicit empty argument is marked in OPTIONS_SET"
        When call _parg_set_positional ""
        The status should equal 0
        The line 1 of output should equal "project=true"
        The line 2 of output should equal "type=<unset>"
      End
    End
  End
End
