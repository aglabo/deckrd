#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/args.lib.parse.unit.spec.sh
# @(#) : ShellSpec unit tests for args.lib.sh (declarative argument parser) - parse_args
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

# _parg_parse_mixed - declare a flag, a value and positionals, then run parse_args with mixed arguments
#
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_parg_parse_mixed() {
  args_init
  args_flag force --force
  args_value model sonnet --model
  args_positional project
  parse_args "$@"
}

# _parg_parse_after_stale_error - parse --force with a stale error left in ARGS_ERROR
#
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_parg_parse_after_stale_error() {
  args_init
  args_flag force --force
  ARGS_ERROR="old"
  parse_args "$@"
}

# _parg_parse_bare - run parse_args with nothing declared
#
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_parg_parse_bare() {
  args_init
  parse_args "$@"
}

# _parg_show_help - print the value of OPTIONS[SHOW_HELP] (accessor to read the result after When call)
#
# @stdout value of OPTIONS[SHOW_HELP] ("<unset>" if unset)
_parg_show_help() {
  echo "${OPTIONS[SHOW_HELP]-<unset>}"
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

# _parg_set_flag - declare args_flag force --force, run parse_args, and print OPTIONS_SET[force]
#
# @arg $@ string args arguments passed to parse_args
# @stdout force=<OPTIONS_SET[force]>
# @return exit status of parse_args
_parg_set_flag() {
  local rc=0
  args_init
  args_flag force --force
  parse_args "$@" || rc=$?
  _parg_print_set force
  return "$rc"
}

# _parg_set_value - declare args_value model sonnet -m --model, run parse_args, and print the value and OPTIONS_SET
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: value=<OPTIONS[model]> / line 2: model=<OPTIONS_SET[model]> / line 3: -m=<OPTIONS_SET[-m]>
# @return exit status of parse_args
_parg_set_value() {
  local rc=0
  args_init
  args_value model sonnet -m --model
  parse_args "$@" || rc=$?
  echo "value=${OPTIONS[model]-<unset>}"
  _parg_print_set model -m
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

# _parg_parse_flag - declare args_flag force <opt> and run parse_args (no output)
#
# @arg $1 string opt  option name to declare
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_parg_parse_flag() {
  local opt="$1"
  shift
  args_init
  args_flag force "$opt"
  parse_args "$@"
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

# _aspl_parse - declare args_value model <default> --model, run parse_args, and print the value and OPTIONS_SET
#
# @arg $1 string default default value of model
# @arg $@ string args    arguments passed to parse_args
# @stdout line 1: value=<OPTIONS[model]> / line 2: model=<OPTIONS_SET[model]>
# @return exit status of parse_args
_aspl_parse() {
  local rc=0 default="$1"
  shift
  args_init
  args_value model "$default" --model
  parse_args "$@" || rc=$?
  echo "value=${OPTIONS[model]-<unset>}"
  _parg_print_set model
  return "$rc"
}

# _atkv_parse - declare args_value model sonnet -m --model and run parse_args (no output)
#
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_atkv_parse() {
  args_init
  args_value model sonnet -m --model
  parse_args "$@"
}

# _afix_parse_value - declare args_value model, run parse_args, and print whether model is in OPTIONS_SET
#
# @arg $@ string args arguments passed to parse_args
# @stdout "set" or "unset"
_afix_parse_value() {
  args_init
  args_value model sonnet --model
  local rc=0
  parse_args "$@" || rc=$?
  if [[ -n "${OPTIONS_SET[model]+x}" ]]; then echo set; else echo unset; fi
  return "$rc"
}

# _afix_parse_flag - declare args_flag force and args_positional name, then run parse_args (no output)
#
# @arg $@ string args arguments passed to parse_args
_afix_parse_flag() {
  args_init
  args_flag force --force
  args_positional name
  parse_args "$@"
}

# _parg_print_mixed - run _parg_parse_mixed and print the three results
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: force=<value> / line 2: model=<value> / line 3: project=<value>
# @return exit status of parse_args
_parg_print_mixed() {
  local rc=0
  _parg_parse_mixed "$@" || rc=$?
  echo "force=${OPTIONS[force]-<unset>}"
  echo "model=${OPTIONS[model]-<unset>}"
  echo "project=${OPTIONS[project]-<unset>}"
  return "$rc"
}

# _parg_parse_after_help - parse --help, then parse no arguments with the same declarations
#
# Returns 9 (broken precondition) if the first parse_args fails or does not set SHOW_HELP.
#
# @return exit status of the second parse_args
_parg_parse_after_help() {
  args_init
  parse_args --help || return 9
  [[ ${OPTIONS[SHOW_HELP]} == true ]] || return 9
  parse_args
}

Describe "args.lib.sh"
  Describe "T-LIB-PARG: parse_args"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-PARG-01: a successful call mixing flags, values and positionals returns 0 with no output"
        When call _parg_parse_mixed --force --model opus foo
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The variable ARGS_ERROR should equal ""
      End

      It "Then: [Normal] T-LIB-PARG-02: the previous error does not remain after a success"
        When call _parg_parse_after_stale_error --force
        The status should equal 0
        The variable ARGS_ERROR should equal ""
      End

      It "Then: [Normal] T-LIB-PARG-03: --help sets SHOW_HELP=true and returns 0 with no output"
        When call _parg_parse_bare --help
        The status should equal 0
        The result of function _parg_show_help should equal "true"
        The output should equal ""
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-PARG-04: -h sets SHOW_HELP=true and returns 0"
        When call _parg_parse_bare -h
        The status should equal 0
        The result of function _parg_show_help should equal "true"
      End

      It "Then: [Normal] T-LIB-PARG-05: SHOW_HELP=false when help is not given"
        When call _parg_parse_bare
        The status should equal 0
        The result of function _parg_show_help should equal "false"
      End

      It "Then: [Normal] T-LIB-PARG-06: an unknown option after help is not evaluated and 0 is returned at once"
        When call _parg_parse_bare --help --bogus
        The status should equal 0
        The result of function _parg_show_help should equal "true"
        The variable ARGS_ERROR should equal ""
      End

      It "Then: [Normal] T-LIB-PARG-07: OPTIONS_SET is true for a given flag"
        When call _parg_set_flag --force
        The status should equal 0
        The output should equal "force=true"
      End

      It "Then: [Normal] T-LIB-PARG-08: a flag not given is absent from OPTIONS_SET"
        When call _parg_set_flag
        The status should equal 0
        The output should equal "force=<unset>"
      End

      It "Then: [Normal] T-LIB-PARG-09: a value option left at its default is absent from OPTIONS_SET"
        When call _parg_set_value
        The status should equal 0
        The line 1 of output should equal "value=sonnet"
        The line 2 of output should equal "model=<unset>"
      End

      It "Then: [Normal] T-LIB-PARG-10: a value option given by alias is true in OPTIONS_SET under the key name"
        When call _parg_set_value -m opus
        The status should equal 0
        The line 2 of output should equal "model=true"
        The line 3 of output should equal "-m=<unset>"
      End

      It "Then: [Normal] T-LIB-PARG-11: OPTIONS_SET is true only for the positionals given"
        When call _parg_set_positional foo
        The status should equal 0
        The line 1 of output should equal "project=true"
        The line 2 of output should equal "type=<unset>"
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-PARG-12: an unknown long option returns 1 with no output and sets an error"
        When call _parg_parse_flag --force --bogus
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --bogus"
        The output should equal ""
        The stderr should equal ""
      End

      It "Then: [Error] T-LIB-PARG-13: an unknown short option returns 1 and sets an error"
        When call _parg_parse_flag -f -x
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: -x"
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-PARG-21: a lone \"-\" marks its positional key in OPTIONS_SET"
        When call _parg_set_positional -
        The status should equal 0
        The line 1 of output should equal "project=true"
        The line 2 of output should equal "type=<unset>"
      End

      It "Then: [Edge] T-LIB-PARG-22: a lone \"-\" is accepted as the value of a value option"
        When call _parg_set_value --model -
        The status should equal 0
        The line 1 of output should equal "value=-"
        The line 2 of output should equal "model=true"
      End

      It "Then: [Edge] T-LIB-PARG-24: a lone \"-\" takes the first positional slot and keeps the order of the others"
        When call _parg_set_two_positionals --force - name
        The status should equal 0
        The line 1 of output should equal "force=true"
        The line 2 of output should equal "project=-"
        The line 3 of output should equal "type=name"
      End

      It "Then: [Edge] T-LIB-PARG-25: a flag after a lone \"-\" is still parsed as an option"
        When call _parg_set_two_positionals - --force
        The status should equal 0
        The line 1 of output should equal "force=true"
        The line 2 of output should equal "project=-"
        The line 3 of output should equal "type="
      End
    End

    Describe "When: state transitions (caller's strict mode)"
      It "Then: [Normal] T-LIB-PARG-16: later steps run even when an error is returned to a set -eo pipefail caller"
        # shellcheck disable=SC2016 # $1 and $rc are expanded in the child bash
        When run bash -c 'set -eo pipefail; . "$1"; args_init; rc=0; parse_args --bogus || rc=$?; echo "after rc=$rc"' _ "${SCRIPT}"
        The status should equal 0
        The output should equal "after rc=1"
      End

      It "Then: [Edge] T-LIB-PARG-17: with set -u, no positional declaration and no arguments does not cause unbound"
        # shellcheck disable=SC2016 # $1 is expanded in the child bash
        When run bash -u -c '. "$1"; args_init; parse_args; echo ok' _ "${SCRIPT}"
        The status should equal 0
        The output should equal "ok"
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-PARG-18: with set -u, referencing an unset value or positional does not cause unbound"
        # shellcheck disable=SC2016 # $1 and ${OPTIONS[...]} are expanded in the child bash
        When run bash -u -c '. "$1"; args_init; args_value model "" --model; args_positional project; parse_args; echo "[${OPTIONS[model]}][${OPTIONS[project]}]"' _ "${SCRIPT}"
        The status should equal 0
        The output should equal "[][]"
        The stderr should equal ""
      End
    End

    Describe "When: option tokens at the boundary"
      It "Then: [Error] T-LIB-PARG-26: an option name with trailing whitespace is unknown"
        When call _parg_parse_flag --force "--force "
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --force "
      End

      It "Then: [Error] T-LIB-PARG-27: an option name with leading whitespace is treated as a positional"
        When call _parg_parse_flag --force " --force"
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument:  --force"
      End

      It "Then: [Error] T-LIB-PARG-29: an empty argument with no positional declared is rejected"
        When call _parg_parse_flag --force ""
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument: "
      End

      It "Then: [Error] T-LIB-PARG-30: an option-like token after \"--\" is a positional"
        When call _parg_parse_flag --force -- --force
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument: --force"
      End

      It "Then: [Normal] T-LIB-PARG-31: \"--\" is not a positional and every later argument is assigned as a positional"
        When call _parg_set_two_positionals -- proj name
        The status should equal 0
        The line 2 of output should equal "project=proj"
        The line 3 of output should equal "type=name"
        The variable ARGS_ERROR should equal ""
      End

      It "Then: [Normal] T-LIB-PARG-32: without args_passthrough, -x and --help after \"--\" are positionals and not options"
        When call _parg_set_two_positionals -- -x --help
        The status should equal 0
        The line 2 of output should equal "project=-x"
        The line 3 of output should equal "type=--help"
        The result of function _parg_show_help should equal "false"
      End

      It "Then: [Error] T-LIB-PARG-33: without args_passthrough and args_rest, more arguments after \"--\" than positional keys are rejected"
        When call _parg_set_two_positionals -- proj name extra
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument: extra"
        The line 2 of output should equal "project=proj"
        The line 3 of output should equal "type=name"
      End

      It "Then: [Normal] T-LIB-PARG-34: an inline value consumes one argument and the next one is a positional"
        When call _parg_print_mixed --model=opus proj
        The status should equal 0
        The output should equal $'force=false\nmodel=opus\nproject=proj'
      End

      It "Then: [Normal] T-LIB-PARG-35: a flag, a space-separated value and a positional each get their value"
        When call _parg_print_mixed --force --model opus foo
        The status should equal 0
        The output should equal $'force=true\nmodel=opus\nproject=foo'
      End

      It "Then: [Error] T-LIB-PARG-36: an unknown option before --help fails and help is not requested"
        When call _parg_parse_bare --bogus --help
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --bogus"
        The result of function _parg_show_help should equal "false"
      End

      It "Then: [Edge] T-LIB-PARG-37: a value option given twice takes the last value"
        When call _parg_set_value --model a --model b
        The status should equal 0
        The line 1 of output should equal "value=b"
      End

      It "Then: [Error] T-LIB-PARG-38: the = form of a short option is unknown as a whole"
        When call _atkv_parse -m=opus
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: -m=opus"
      End

      It "Then: [Error] T-LIB-PARG-39: --help in = form is not help and is reported as unknown"
        When call _parg_parse_bare --help=x
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --help"
        The result of function _parg_show_help should equal "false"
      End

      It "Then: [Edge] T-LIB-PARG-40: the next call resets SHOW_HELP to false"
        When call _parg_parse_after_help
        The status should equal 0
        The result of function _parg_show_help should equal "false"
      End
    End
  End

  Describe "T-LIB-ASPL: --name=value splitting (_args_option, via parse_args)"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-ASPL-01: --model=opus is split into name and value and the value is taken"
        When call _aspl_parse sonnet --model=opus
        The status should equal 0
        The line 1 of output should equal "value=opus"
        The line 2 of output should equal "model=true"
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-ASPL-02: when the value contains \"=\", split only at the first \"=\""
        When call _aspl_parse "" --model=a=b
        The status should equal 0
        The line 1 of output should equal "value=a=b"
      End
    End
  End

  Describe "T-LIB-ATKV: _args_take_value (via parse_args)"
    Describe "When: error cases"
      It "Then: [Error] T-LIB-ATKV-02: an empty next argument returns 1 and sets an error"
        When call _atkv_parse --model ""
        The status should equal 1
        The variable ARGS_ERROR should equal "--model requires a value"
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-ATKV-04: the error message uses the short alias -m that was actually given"
        When call _atkv_parse -m
        The status should equal 1
        The variable ARGS_ERROR should equal "-m requires a value"
      End
    End
  End

  Describe "T-LIB-APEX: _args_positional (via parse_args)"
    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-APEX-03: a lone \"-\" with no positional left and no args_rest sets \"Unexpected argument: -\""
        When call _parg_parse_bare -
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument: -"
        The output should equal ""
        The stderr should equal ""
      End
    End
  End

  Describe "T-LIB-AFIX: parse_args fixes"
    Describe "When: error cases"
      It "Then: [Error] T-LIB-AFIX-01: --model without a value leaves no model in OPTIONS_SET (FIX-01)"
        When call _afix_parse_value --model
        The status should equal 1
        The variable ARGS_ERROR should equal "--model requires a value"
        The output should equal "unset"
        The stderr should equal ""
      End

      It "Then: [Error] T-LIB-AFIX-02: --model= also leaves no model in OPTIONS_SET (FIX-01)"
        When call _afix_parse_value --model=
        The status should equal 1
        The variable ARGS_ERROR should equal "--model requires a value"
        The output should equal "unset"
      End

      It "Then: [Error] T-LIB-AFIX-03: a flag with =value returns 1 with no output and sets an error (FIX-02)"
        When call _afix_parse_flag --force=yes
        The status should equal 1
        The variable ARGS_ERROR should equal "--force does not take a value"
        The variable "OPTIONS[name]" should equal ""
        The output should equal ""
        The stderr should equal ""
      End

      It "Then: [Error] T-LIB-AFIX-04: the = form of an unknown option is reported by the name before = (FIX-02)"
        When call _afix_parse_flag --x=1
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --x"
      End
    End
  End
End
