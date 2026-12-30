#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/wsl-rerun.lib.sh
# @(#) : Re-run a check script inside WSL
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/check-ids/libs/wsl-rerun.lib.sh"
#   WSL_REQUIRED_COMMANDS=(bash git sort sed)
#   if wsl_rerun "${BASH_SOURCE[0]}" "$@"; then exit "$WSL_RERUN_STATUS"; fi

if [[ -n ${_LIB_WSL_RERUN_LOADED:-} ]]; then
  return 0
fi
readonly _LIB_WSL_RERUN_LOADED=1

# shellcheck source=../../libs/tempfile.lib.sh disable=SC1091
. "${BASH_SOURCE[0]%/*}/../../libs/tempfile.lib.sh"

#
# @description The text that `bash -c` runs inside WSL, as `bash -c TEXT bash SENTINEL SCRIPT N CMD1..CMDN ARGS...`.
#   SENTINEL and SCRIPT are Windows paths that wslpath -u converts. When needed
#   commands are missing it creates the sentinel, names all of them on stderr and
#   exits 1 without running the script. Otherwise it first converts the variables
#   that DECKRD_WSL_PATHS names with wslpath -u, then creates the sentinel and execs
#   the script, whose status becomes its own. It exits 111 with one error line when a
#   variable cannot be converted or the sentinel cannot be written
#
# shellcheck disable=SC2016 # the text runs in WSL: its $ must not expand here
readonly WSL_RERUN_WRAPPER='sentinel=$1 script=$2 n=$3
shift 3
missing=()
for command_name in "${@:1:n}"; do
  command -v "$command_name" >/dev/null 2>&1 || missing+=("$command_name")
done
shift "$n"
if ((!${#missing[@]})); then
  for name in ${DECKRD_WSL_PATHS-}; do
    value=$(wslpath -u "${!name}" 2>/dev/null) || {
      printf "Error: WSL cannot convert %s=%s: set it to a path that WSL can see\n" "$name" "${!name}" >&2
      exit 111
    }
    export "$name=$value"
  done
  unset DECKRD_WSL_PATHS
fi
: 2>/dev/null >"$(wslpath -u "$sentinel" 2>/dev/null)" || {
  printf "Error: WSL cannot write to the temp dir %s: set TMPDIR to a directory that WSL can see\n" "${sentinel%/*}" >&2
  exit 111
}
if ((${#missing[@]})); then
  printf "Error: not found in WSL: %s: install it in WSL\n" "${missing[*]}" >&2
  exit 1
fi
exec bash "$(wslpath -u "$script")" "$@"'

#
# @description Check that the host is a Windows one (uname -s: MINGW*, MSYS* or CYGWIN*)
# @exitcode 0 A Windows host
# @exitcode 1 Any other host
#
_wsl_is_windows_host() {
  case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*) return 0 ;;
    *) return 1 ;;
  esac
}

#
# @description Make the one wsl.exe call: cd to the current directory, set
#   DECKRD_IN_WSL=1, pass the host variables that are set and run WSL_RERUN_WRAPPER.
#   WSL does not inherit them: DECKRD_DOCS, DECKRD_DOCS_DIR, MODULE_DOCS_SUBDIR and
#   TEST_ID_CHECK_ROOT go as cygpath -m paths when absolute, listed in
#   DECKRD_WSL_PATHS for the wrapper. Relative and empty values and
#   DECKRD_PROGRESS_INTERVAL go unchanged. stdout and stderr are the caller's own
#   and no argument is converted by MSYS (MSYS2_ARG_CONV_EXCL is set for this call only)
# @arg $1 string The sentinel path (current shell form)
# @arg $2 string The script path (current shell form)
# @arg $@ string The arguments of the script
# @exitcode * The exit status of wsl.exe
#
_wsl_call() {
  local sentinel="$1" script="$2" name
  local -a passed=() paths=()
  shift 2
  for name in DECKRD_DOCS DECKRD_DOCS_DIR MODULE_DOCS_SUBDIR TEST_ID_CHECK_ROOT; do
    [[ -n ${!name+set} ]] || continue
    case ${!name} in
      /* | [A-Za-z]:[/\\]*)
        passed+=("${name}=$(cygpath -m "${!name}")")
        paths+=("$name")
        ;;
      *) passed+=("${name}=${!name}") ;;
    esac
  done
  [[ -z ${DECKRD_PROGRESS_INTERVAL+set} ]] || passed+=("DECKRD_PROGRESS_INTERVAL=${DECKRD_PROGRESS_INTERVAL}")
  ((${#paths[@]} == 0)) || passed+=("DECKRD_WSL_PATHS=${paths[*]}")
  MSYS2_ARG_CONV_EXCL='*' wsl.exe --cd "$(cygpath -w "$PWD")" -e env DECKRD_IN_WSL=1 ${passed[@]+"${passed[@]}"} \
    bash -c "$WSL_RERUN_WRAPPER" bash "$(cygpath -m "$sentinel")" "$(cygpath -m "$script")" \
    "${#WSL_REQUIRED_COMMANDS[@]}" "${WSL_REQUIRED_COMMANDS[@]}" "$@"
}

#
# @description Re-run a check script inside WSL with ONE wsl.exe call. The caller
#   declares WSL_REQUIRED_COMMANDS (the commands the script needs in WSL). A
#   sentinel file that the wrapper creates once it has checked the commands tells
#   "WSL did not run the check" from "the check ran": the status of wsl.exe is the
#   status of the script only when the sentinel exists. A Windows host never runs
#   the check in the current shell.
#
#   | Situation                                | wsl.exe status    | Sentinel | Result                          |
#   | ---------------------------------------- | ----------------- | -------- | ------------------------------- |
#   | DECKRD_IN_WSL is set (nested re-run)     | no call           | no       | return 1                        |
#   | not a Windows host                       | no call           | no       | return 1                        |
#   | wsl.exe not on PATH                      | no call           | no       | return 0, WSL_RERUN_STATUS 1    |
#   | the sentinel dir cannot be made          | no call           | no       | return 0, WSL_RERUN_STATUS 1    |
#   | wsl.exe fails before running (no distro) | 0, 1, 127, ...    | no       | return 0, WSL_RERUN_STATUS 1    |
#   | a needed command is missing in WSL       | 1                 | yes      | return 0, WSL_RERUN_STATUS 1    |
#   | the sentinel cannot be written in WSL    | 111               | no       | return 0, WSL_RERUN_STATUS 1    |
#   | a path variable cannot be converted      | 111               | no       | return 0, WSL_RERUN_STATUS 1    |
#   | the check passes                         | 0                 | yes      | return 0, WSL_RERUN_STATUS 0    |
#   | the check finds a problem                | 1 or any non-zero | yes      | return 0, WSL_RERUN_STATUS kept |
#
#   When WSL cannot run the check on a Windows host, one error line that says how to
#   fix it goes to stderr. The wrapper prints the lines for a missing command, the
#   temp dir and a variable (the status 111 adds no other line):
#     Error: not found in WSL: CMD...: install it in WSL
#     Error: WSL cannot write to the temp dir DIR: set TMPDIR to a directory that WSL can see
#     Error: WSL cannot convert NAME=VALUE: set it to a path that WSL can see
#     Error: wsl.exe not found on PATH: install WSL or add wsl.exe to PATH
#     Error: cannot make a temp dir: set TMPDIR to an existing absolute directory
#     Error: wsl.exe did not run the check, status N: install a WSL distribution and check that "wsl.exe -e bash -c true" works
#
#   DECKRD_IN_WSL is set by the call itself, so a script re-run in WSL never nests;
#   the guard is the first statement, before uname.
#
#   The sentinel lies in a private temp dir that make_temp() makes under TMPDIR (a
#   relative TMPDIR is rejected); it is removed on every exit
# @arg $1 string The script to re-run (its path in the current shell)
# @arg $@ string The arguments of the script, passed unchanged
# @set WSL_RERUN_STATUS The exit status of the script run in WSL, 1 when WSL cannot run it, else empty
# @exitcode 0 The caller exits with WSL_RERUN_STATUS
# @exitcode 1 Not a Windows host or already in WSL: the caller runs the check in the current shell
#
wsl_rerun() {
  [[ -z ${DECKRD_IN_WSL:-} ]] || return 1
  local script="$1"
  shift
  WSL_RERUN_STATUS=
  _wsl_is_windows_host || return 1
  command -v wsl.exe > /dev/null 2>&1 || {
    printf '%s\n' 'Error: wsl.exe not found on PATH: install WSL or add wsl.exe to PATH' >&2
    WSL_RERUN_STATUS=1
    return 0
  }
  local dir sentinel started=1 status=0
  dir="$(make_temp -d)" || {
    printf '%s\n' 'Error: cannot make a temp dir: set TMPDIR to an existing absolute directory' >&2
    WSL_RERUN_STATUS=1
    return 0
  }
  sentinel="${dir}/started"
  _wsl_call "$sentinel" "$script" "$@" || status=$?
  [[ -e $sentinel ]] || started=0
  rm -rf "$dir"
  if ((! started)); then
    ((status == 111)) || printf 'Error: wsl.exe did not run the check, status %s: install a WSL distribution and check that "wsl.exe -e bash -c true" works\n' "$status" >&2
    status=1
  fi
  # shellcheck disable=SC2034 # read by the caller
  WSL_RERUN_STATUS="$status"
}
