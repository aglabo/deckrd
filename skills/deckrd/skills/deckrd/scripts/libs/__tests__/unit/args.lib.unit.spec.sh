#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/args.lib.unit.spec.sh
# @(#) : ShellSpec unit tests for args.lib.sh (declarative argument parser)
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2034

. "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh" --no-finalize

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/args.lib.sh"
. "${SCRIPT}"

# --- Internal helpers ---

# _aini_key_of_count_after_second_init - declare with args_flag, call args_init, and print the element count of _ARGS_KEY_OF
#
# @stdout element count of _ARGS_KEY_OF
_aini_key_of_count_after_second_init() {
  args_init
  args_flag force --force
  args_init
  echo "${#_ARGS_KEY_OF[@]}"
}

# _aini_type_count_after_second_init - declare with args_value, call args_init, and print the element count of _ARGS_TYPE
#
# @stdout element count of _ARGS_TYPE
_aini_type_count_after_second_init() {
  args_init
  args_value model sonnet --model
  args_init
  echo "${#_ARGS_TYPE[@]}"
}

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

# _aflg_tables_after_declare - declare args_flag force -f --force and print the registered internal tables
#
# @stdout line 1: _ARGS_TYPE[force] / line 2: _ARGS_KEY_OF[-f] / line 3: _ARGS_KEY_OF[--force]
_aflg_tables_after_declare() {
  args_init
  args_flag force -f --force
  echo "${_ARGS_TYPE[force]:-<unset>}"
  echo "${_ARGS_KEY_OF[-f]:-<unset>}"
  echo "${_ARGS_KEY_OF[--force]:-<unset>}"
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

# _aval_tables_after_declare - declare args_value model sonnet -m --model and print the registered internal tables
#
# @stdout line 1: _ARGS_TYPE[model] / line 2: _ARGS_KEY_OF[-m] / line 3: _ARGS_KEY_OF[--model]
_aval_tables_after_declare() {
  args_init
  args_value model sonnet -m --model
  echo "${_ARGS_TYPE[model]:-<unset>}"
  echo "${_ARGS_KEY_OF[-m]:-<unset>}"
  echo "${_ARGS_KEY_OF[--model]:-<unset>}"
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

# _apos_parse_with_force - declare args_flag force --force and args_positional project type, then run parse_args
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: project=<value> / line 2: type=<value> / line 3: force=<value> ("<unset>" if unset)
# @return exit status of parse_args
_apos_parse_with_force() {
  local rc=0
  args_init
  args_flag force --force
  args_positional project type
  parse_args "$@" || rc=$?
  echo "project=${OPTIONS[project]-<unset>}"
  echo "type=${OPTIONS[type]-<unset>}"
  echo "force=${OPTIONS[force]-<unset>}"
  return "$rc"
}

# _apos_table_after_declare - declare args_positional project type and print the contents of _ARGS_POSITIONAL
#
# @stdout the elements of _ARGS_POSITIONAL joined by spaces
_apos_table_after_declare() {
  args_init
  args_positional project type
  echo "${_ARGS_POSITIONAL[*]}"
}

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

# _parg_parse_value - declare args_value model sonnet --model and run parse_args (no output)
#
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_parg_parse_value() {
  args_init
  args_value model sonnet --model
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

# _parg_parse_file - declare args_positional file and run parse_args (no output)
#
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_parg_parse_file() {
  args_init
  args_positional file
  parse_args "$@"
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

# _apex_parse - declare args_positional project type and run parse_args (no output)
#
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_apex_parse() {
  args_init
  args_positional project type
  parse_args "$@"
}

# _apex_parse_undeclared - run parse_args without declaring positionals (no output)
#
# @arg $@ string args arguments passed to parse_args
# @return exit status of parse_args
_apex_parse_undeclared() {
  args_init
  parse_args "$@"
}

# _arest_print_rest - print the element count of ARGS_REST and each element
#
# @stdout line 1: count=<n> / following: [<element>] per element
_arest_print_rest() {
  echo "count=${#ARGS_REST[@]}"
  local v
  for v in "${ARGS_REST[@]}"; do
    printf '[%s]\n' "$v"
  done
}

# _arest_parse_project - declare args_positional project and args_rest, run parse_args, and print the results
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: project=<OPTIONS[project]> / following: output of _arest_print_rest
# @return exit status of parse_args
_arest_parse_project() {
  local rc=0
  args_init
  args_positional project
  args_rest
  parse_args "$@" || rc=$?
  echo "project=${OPTIONS[project]-<unset>}"
  _arest_print_rest
  return "$rc"
}

# _arest_parse - declare args_rest only, run parse_args, and print ARGS_REST
#
# @arg $@ string args arguments passed to parse_args
# @stdout output of _arest_print_rest
# @return exit status of parse_args
_arest_parse() {
  local rc=0
  args_init
  args_rest
  parse_args "$@" || rc=$?
  _arest_print_rest
  return "$rc"
}

# _arest_parse_undeclared_rest - declare args_positional project without args_rest, run parse_args, and print ARGS_REST
#
# @arg $@ string args arguments passed to parse_args
# @stdout output of _arest_print_rest
# @return exit status of parse_args
_arest_parse_undeclared_rest() {
  local rc=0
  args_init
  args_positional project
  parse_args "$@" || rc=$?
  _arest_print_rest
  return "$rc"
}

# _arest_parse_twice - declare args_rest, run parse_args with "a b" then "c", and print ARGS_REST
#
# Returns 9 (broken precondition) if the first parse_args fails.
#
# @stdout output of _arest_print_rest
# @return exit status of the second parse_args
_arest_parse_twice() {
  local rc=0
  args_init
  args_rest
  parse_args a b || return 9
  parse_args c || rc=$?
  _arest_print_rest
  return "$rc"
}

# _arest_parse_raw_values - run _arest_parse with a newline value, an empty string and duplicates
#
# The values live here because ShellSpec rewrites $'..\n..' on a "When call" line.
#
# @stdout output of _arest_print_rest
# @return exit status of parse_args
_arest_parse_raw_values() {
  _arest_parse $'x\ny' '' dup dup
}

# _arest_init_after_parse - fill ARGS_REST, call args_init, and print ARGS_REST
#
# Returns 9 (broken precondition) if parse_args fails.
#
# @stdout output of _arest_print_rest
_arest_init_after_parse() {
  args_init
  args_rest
  parse_args a || return 9
  args_init
  _arest_print_rest
}

# _arest_parse_after_init - declare args_rest, call args_init again, then run parse_args (no output)
#
# @return exit status of parse_args
_arest_parse_after_init() {
  args_init
  args_rest
  args_init
  parse_args x
}

# _apas_parse - declare args_passthrough, run parse_args, and print ARGS_REST
#
# @arg $@ string args arguments passed to parse_args
# @stdout output of _arest_print_rest
# @return exit status of parse_args
_apas_parse() {
  local rc=0
  args_init
  args_passthrough
  parse_args "$@" || rc=$?
  _arest_print_rest
  return "$rc"
}

# _apas_parse_flag - declare the flag --force and args_passthrough, run parse_args, and print force and ARGS_REST
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: force=<OPTIONS[force]> / following: output of _arest_print_rest
# @return exit status of parse_args
_apas_parse_flag() {
  local rc=0
  args_init
  args_flag force --force
  args_passthrough
  parse_args "$@" || rc=$?
  echo "force=${OPTIONS[force]-<unset>}"
  _arest_print_rest
  return "$rc"
}

# _apas_parse_value - declare the value option --model and args_passthrough, run parse_args, and print model and ARGS_REST
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: model=<OPTIONS[model]> / following: output of _arest_print_rest
# @return exit status of parse_args
_apas_parse_value() {
  local rc=0
  args_init
  args_value model "" --model
  args_passthrough
  parse_args "$@" || rc=$?
  echo "model=${OPTIONS[model]-<unset>}"
  _arest_print_rest
  return "$rc"
}

# _apas_parse_after_init - declare args_passthrough, call args_init again, then run parse_args and print ARGS_REST
#
# @arg $@ string args arguments passed to parse_args
# @stdout output of _arest_print_rest
# @return exit status of parse_args
_apas_parse_after_init() {
  local rc=0
  args_init
  args_passthrough
  args_init
  parse_args "$@" || rc=$?
  _arest_print_rest
  return "$rc"
}

# _apas_parse_help - declare args_passthrough, run parse_args, and print SHOW_HELP and ARGS_REST
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: help=<OPTIONS[SHOW_HELP]> / following: output of _arest_print_rest
# @return exit status of parse_args
_apas_parse_help() {
  local rc=0
  args_init
  args_passthrough
  parse_args "$@" || rc=$?
  echo "help=${OPTIONS[SHOW_HELP]-<unset>}"
  _arest_print_rest
  return "$rc"
}

# _apas_parse_project - declare args_positional project and args_passthrough, run parse_args, and print project and ARGS_REST
#
# @arg $@ string args arguments passed to parse_args
# @stdout line 1: project=<OPTIONS[project]> / following: output of _arest_print_rest
# @return exit status of parse_args
_apas_parse_project() {
  local rc=0
  args_init
  args_positional project
  args_passthrough
  parse_args "$@" || rc=$?
  echo "project=${OPTIONS[project]-<unset>}"
  _arest_print_rest
  return "$rc"
}

Describe "args.lib.sh"
  Describe "T-LIB-AINI: args_init"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-AINI-01: clears the existing _ARGS_KEY_OF"
        When call _aini_key_of_count_after_second_init
        The status should equal 0
        The output should equal "0"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AINI-02: clears the existing _ARGS_TYPE"
        When call _aini_type_count_after_second_init
        The status should equal 0
        The output should equal "0"
        The stderr should equal ""
      End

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

      It "Then: [Normal] T-LIB-AFLG-04: the flag type and all aliases are registered in the internal tables"
        When call _aflg_tables_after_declare
        The status should equal 0
        The line 1 of output should equal "flag"
        The line 2 of output should equal "force"
        The line 3 of output should equal "force"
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

      It "Then: [Normal] T-LIB-AVAL-05: the third alias --ai-model sets the same key"
        When call _aval_parse model sonnet "-m --model --ai-model" --ai-model haiku
        The status should equal 0
        The output should equal "haiku"
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AVAL-06: the value type and all aliases are registered in the internal tables"
        When call _aval_tables_after_declare
        The status should equal 0
        The line 1 of output should equal "value"
        The line 2 of output should equal "model"
        The line 3 of output should equal "model"
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-AVAL-07: a value containing spaces is kept as is"
        When call _aval_parse msg "" "--msg" --msg "a b"
        The status should equal 0
        The output should equal "a b"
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

      It "Then: [Normal] T-LIB-APOS-03: registered in the internal tables in declaration order"
        When call _apos_table_after_declare
        The status should equal 0
        The output should equal "project type"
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
        When call _apos_parse_with_force foo --force bar
        The status should equal 0
        The line 1 of output should equal "project=foo"
        The line 2 of output should equal "type=bar"
        The line 3 of output should equal "force=true"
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

      It "Then: [Error] T-LIB-PARG-14: an unknown option after a valid value option still returns 1"
        When call _parg_parse_value --model opus --bogus
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --bogus"
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-PARG-15: a lone \"-\" is a positional (stdin by convention), not an option"
        When call _parg_parse_file -
        The status should equal 0
        The variable OPTIONS[file] should equal "-"
      End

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

      It "Then: [Edge] T-LIB-PARG-23: a lone \"-\" is accepted but \"-x\" is still an unknown option"
        When call _afix_parse_flag - -x
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: -x"
        The variable OPTIONS[name] should equal "-"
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

      It "Then: [Error] T-LIB-PARG-19: does not exit the calling shell even on error"
        # shellcheck disable=SC2016 # $1 is expanded in the child bash
        When run bash -c '. "$1"; args_init; parse_args --bogus; echo still-running' _ "${SCRIPT}"
        The output should equal "still-running"
      End
    End

    Describe "When: false-negative check (static check)"
      It "Then: [Normal] T-LIB-PARG-20: no exit statement in the library body"
        When run grep -nE '(^|[;&[:space:]])exit([[:space:]]|$)' "${SCRIPT}"
        The status should equal 1
        The output should equal ""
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

      It "Then: [Normal] T-LIB-PARG-28: a bare \"--\" ends the options and is accepted"
        When call _parg_parse_flag --force --
        The status should equal 0
        The variable ARGS_ERROR should equal ""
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
      It "Then: [Error] T-LIB-ATKV-01: a value option last with no next argument returns 1 with no output and sets an error"
        When call _atkv_parse --model
        The status should equal 1
        The variable ARGS_ERROR should equal "--model requires a value"
        The output should equal ""
        The stderr should equal ""
      End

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
    Describe "When: error cases"
      It "Then: [Error] T-LIB-APEX-01: one positional beyond the declared count returns 1 with no output and sets \"Unexpected argument: baz\""
        When call _apex_parse foo bar baz
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument: baz"
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-APEX-02: with no positional declared, the first one sets \"Unexpected argument: foo\""
        When call _apex_parse_undeclared foo
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument: foo"
      End

      It "Then: [Edge] T-LIB-APEX-03: a lone \"-\" with no positional left and no args_rest sets \"Unexpected argument: -\""
        When call _apex_parse_undeclared -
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

  Describe "T-LIB-AREST: args_rest"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-AREST-01: arguments beyond the declared keys are appended to ARGS_REST in order"
        When call _arest_parse_project p a b
        The status should equal 0
        The output should equal $'project=p\ncount=2\n[a]\n[b]'
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AREST-02: with no positional key declared, every argument goes to ARGS_REST"
        When call _arest_parse a b
        The status should equal 0
        The output should equal $'count=2\n[a]\n[b]'
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-AREST-03: exactly as many arguments as keys leaves ARGS_REST empty"
        When call _arest_parse_project p
        The status should equal 0
        The output should equal $'project=p\ncount=0'
        The stderr should equal ""
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-AREST-04: without args_rest, an extra argument is an error and is not added to ARGS_REST"
        When call _arest_parse_undeclared_rest p extra
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument: extra"
        The output should equal "count=0"
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-AREST-09: a bare '-' is a positional argument, not an option"
        When call _arest_parse_project p -
        The status should equal 0
        The output should equal $'project=p\ncount=1\n[-]'
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-AREST-05: newlines, empty strings and duplicates are kept as is and in order"
        When call _arest_parse_raw_values
        The status should equal 0
        The output should equal $'count=4\n[x\ny]\n[]\n[dup]\n[dup]'
        The stderr should equal ""
      End
    End

    Describe "When: state transitions"
      It "Then: [Normal] T-LIB-AREST-06: each parse_args call empties ARGS_REST and keeps the declaration"
        When call _arest_parse_twice
        The status should equal 0
        The output should equal $'count=1\n[c]'
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-AREST-07: args_init empties ARGS_REST"
        When call _arest_init_after_parse
        The status should equal 0
        The output should equal "count=0"
        The stderr should equal ""
      End

      It "Then: [Error] T-LIB-AREST-08: args_init cancels the args_rest declaration"
        When call _arest_parse_after_init
        The status should equal 1
        The variable ARGS_ERROR should equal "Unexpected argument: x"
        The output should equal ""
        The stderr should equal ""
      End
    End
  End

  Describe "T-LIB-APAS: args_passthrough"
    Describe "When: normal cases"
      It "Then: [Normal] T-LIB-APAS-01: undeclared options are appended to ARGS_REST in order"
        When call _apas_parse --alpha -b --gamma
        The status should equal 0
        The output should equal $'count=3\n[--alpha]\n[-b]\n[--gamma]'
        The variable ARGS_ERROR should equal ""
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-APAS-02: a declared flag is applied and not collected"
        When call _apas_parse_flag --force --other
        The status should equal 0
        The output should equal $'force=true\ncount=1\n[--other]'
        The stderr should equal ""
      End

      It "Then: [Normal] T-LIB-APAS-03: a declared value option in = form is applied and not collected"
        When call _apas_parse_value --model=opus
        The status should equal 0
        The output should equal $'model=opus\ncount=0'
        The stderr should equal ""
      End
    End

    Describe "When: error cases"
      It "Then: [Error] T-LIB-APAS-04: args_init cancels args_passthrough"
        When call _apas_parse_after_init --unknown
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --unknown"
        The output should equal "count=0"
        The stderr should equal ""
      End
    End

    Describe "When: edge cases"
      It "Then: [Edge] T-LIB-APAS-05: an undeclared = form token is kept unmodified"
        When call _apas_parse '--name=a=b c'
        The status should equal 0
        The output should equal $'count=1\n[--name=a=b c]'
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-APAS-06: --help is collected instead of requesting help"
        When call _apas_parse_help --help
        The status should equal 0
        The output should equal $'help=false\ncount=1\n[--help]'
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-APAS-07: \"--\" is collected"
        When call _apas_parse --
        The status should equal 0
        The output should equal $'count=1\n[--]'
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-APAS-08: a bare '-' is still a positional"
        When call _apas_parse_project -
        The status should equal 0
        The output should equal $'project=-\ncount=0'
        The stderr should equal ""
      End
    End
  End
End
