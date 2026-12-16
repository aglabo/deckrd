#!/usr/bin/env bash
# src: ./scripts/generate-hacker-list.sh
# @(#) : Extract .short names from hackers.meta.yaml
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# shellcheck shell=bash

set -euo pipefail

_AGLA_LIB_DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/libs"
# shellcheck source=libs/args.lib.sh disable=SC1091
. "${_AGLA_LIB_DIR}/args.lib.sh"

DEFAULT_INPUT="skills/deckrd/_data/hackers.meta.yaml"

usage() {
  cat << EOF
Usage: $(basename "$0") [OPTIONS] [INPUT_FILE]

Extract .short names from a hackers metadata YAML file.

OPTIONS:
  -i          Read YAML from stdin
  -o FILE     Write output to FILE (default: stdout)
  -h          Show this help

ARGS:
  INPUT_FILE  Input YAML file (ignored if -i is set; default: ${DEFAULT_INPUT})

EXAMPLES:
  $(basename "$0") ${DEFAULT_INPUT}
  cat hackers.meta.yaml | $(basename "$0") -i
  $(basename "$0") -o hacker-list.txt ${DEFAULT_INPUT}
EOF
}

##
# @description Rewrite getopts-style forms into the ones parse_args accepts
# Splits -oFILE and clustered flags (-io FILE), and ends the options at "--".
# @arg $@ string Command-line arguments
# @set _ARGV Options and arguments before "--"
# @set _OPERANDS Arguments after "--"
_expand_args() {
  _ARGV=()
  _OPERANDS=()
  local arg
  while (($# > 0)); do
    arg="$1"
    shift
    case "$arg" in
      --)
        _OPERANDS=("$@")
        return 0
        ;;
      -[ih]?*) # split off the first flag and examine the rest again
        _ARGV+=("${arg:0:2}")
        set -- "-${arg:2}" "$@"
        ;;
      -o?*) _ARGV+=(-o "${arg:2}") ;;
      -o)
        _ARGV+=(-o)
        # the value is taken as it is, even when it looks like an option
        if (($# > 0)); then
          _ARGV+=("$1")
          shift
        fi
        ;;
      *) _ARGV+=("$arg") ;;
    esac
  done
}

##
# @description Parse command-line arguments
# @arg $@ string Command-line arguments
# @set use_stdin true when -i is given
# @set output_file Output file path (empty means stdout)
# @set input_file Input file path (empty if not given)
# @set OPTIONS[SHOW_HELP] true when -h or --help is given
# @stderr Error message and usage on an invalid argument
# @return 0 On success
# @return 1 On an invalid argument
_parse_args() {
  args_init
  args_flag USE_STDIN -i
  args_value OUTPUT "" -o
  args_positional INPUT_FILE
  args_rest # extra arguments are ignored

  _expand_args "$@"
  if ! parse_args "${_ARGV[@]}"; then
    echo "Error: ${ARGS_ERROR}" >&2
    usage >&2
    return 1
  fi

  use_stdin="${OPTIONS[USE_STDIN]}"
  output_file="${OPTIONS[OUTPUT]}"
  input_file="${OPTIONS[INPUT_FILE]:-${_OPERANDS[0]:-}}"
}

##
# @description Main entry point
# @arg $@ string Command-line arguments
# @return 0 On success
# @return 1 On an invalid argument or when yq is missing
main() {
  _parse_args "$@" || return 1

  if [[ ${OPTIONS[SHOW_HELP]} == true ]]; then
    usage
    return 0
  fi

  if ! command -v yq > /dev/null 2>&1; then
    echo "Error: yq is required" >&2
    return 1
  fi

  local input_source
  if "$use_stdin"; then
    input_source="/dev/stdin"
  else
    input_source="${input_file:-$DEFAULT_INPUT}"
  fi

  local result generated_at header
  result=$(yq -r '.[] | select(.short != null) | .short' "$input_source" | awk 'NF' | sort -u)
  generated_at=$(date '+%Y-%m-%d %H:%M:%S %Z')
  header="# @(#) Hacker Name List -- generated: ${generated_at} from ${input_source}"

  if [[ -n $output_file ]]; then
    {
      printf '%s\n' "$header"
      printf '%s\n' "$result"
    } > "$output_file"
    echo "Generated: $output_file" >&2
  else
    printf '%s\n' "$header"
    printf '%s\n' "$result"
  fi
}

# Skip execution when this script is sourced
if [[ ${BASH_SOURCE[0]} != "$0" ]]; then
  return 0
fi

main "$@"
