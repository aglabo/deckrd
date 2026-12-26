#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/args.lib.rest.unit.spec.sh
# @(#) : ShellSpec unit tests for args.lib.sh (declarative argument parser) - args_rest and args_passthrough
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

    Describe "When: arguments that look like options"
      It "Then: [Edge] T-LIB-AREST-10: after \"--\", option-like arguments beyond the keys go to ARGS_REST"
        When call _arest_parse_project -- p --x
        The status should equal 0
        The output should equal $'project=p\ncount=1\n[--x]'
        The stderr should equal ""
      End

      It "Then: [Error] T-LIB-AREST-11: args_rest does not accept an unknown option"
        When call _arest_parse --bogus
        The status should equal 1
        The variable ARGS_ERROR should equal "Unknown option: --bogus"
        The output should equal "count=0"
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

    Describe "When: values and help"
      It "Then: [Normal] T-LIB-APAS-09: a declared value option in space form is applied and not collected"
        When call _apas_parse_value --model opus
        The status should equal 0
        The output should equal $'model=opus\ncount=0'
        The stderr should equal ""
      End

      It "Then: [Edge] T-LIB-APAS-10: -h is collected instead of requesting help"
        When call _apas_parse_help -h
        The status should equal 0
        The output should equal $'help=false\ncount=1\n[-h]'
      End

      It "Then: [Error] T-LIB-APAS-11: a declared flag in = form is still rejected"
        When call _apas_parse_flag --force=yes
        The status should equal 1
        The variable ARGS_ERROR should equal "--force does not take a value"
        The output should equal $'force=false\ncount=0'
      End

      It "Then: [Edge] T-LIB-APAS-12: the token after an undeclared option fills the declared positional"
        When call _apas_parse_project --opt val
        The status should equal 0
        The output should equal $'project=val\ncount=1\n[--opt]'
      End
    End
  End
End
