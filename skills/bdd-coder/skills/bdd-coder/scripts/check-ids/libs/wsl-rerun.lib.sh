#!/usr/bin/env bash
# skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/wsl-rerun.lib.sh - Re-run a check script inside WSL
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

#
# @description The text that `bash -c` runs inside WSL, as `bash -c TEXT bash SENTINEL SCRIPT N CMD1..CMDN ARGS...`.
#   SENTINEL and SCRIPT are Windows paths that wslpath -u converts. It exits 111
#   when a needed command is missing or the sentinel cannot be written, so the
#   script has not run. Otherwise it creates the sentinel and execs the script,
#   whose status becomes its own
#
# shellcheck disable=SC2016 # the text runs in WSL: its $ must not expand here
readonly WSL_RERUN_WRAPPER='sentinel=$1 script=$2 n=$3
shift 3
for command_name in "${@:1:n}"; do
  command -v "$command_name" >/dev/null 2>&1 || exit 111
done
shift "$n"
: >"$(wslpath -u "$sentinel")" || exit 111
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
# @description Print the one notice line on stderr that WSL did not run the check
# @arg $1 string The reason, shown in parentheses
#
_wsl_notice() {
  printf '%s\n' "[progress] wsl: WSL is unavailable (${1}), running in the current shell" >&2
}

#
# @description Make the one wsl.exe call: cd to the current directory, set
#   DECKRD_IN_WSL=1 and run WSL_RERUN_WRAPPER. stdout and stderr are the caller's own
#   and no argument is converted by MSYS (MSYS2_ARG_CONV_EXCL is set for this call only)
# @arg $1 string The sentinel path (current shell form)
# @arg $2 string The script path (current shell form)
# @arg $@ string The arguments of the script
# @exitcode * The exit status of wsl.exe
#
_wsl_call() {
  local sentinel="$1" script="$2"
  shift 2
  MSYS2_ARG_CONV_EXCL='*' wsl.exe --cd "$(cygpath -w "$PWD")" -e env DECKRD_IN_WSL=1 \
    bash -c "$WSL_RERUN_WRAPPER" bash "$(cygpath -m "$sentinel")" "$(cygpath -m "$script")" \
    "${#WSL_REQUIRED_COMMANDS[@]}" "${WSL_REQUIRED_COMMANDS[@]}" "$@"
}

#
# @description Re-run a check script inside WSL with ONE wsl.exe call. The caller
#   declares WSL_REQUIRED_COMMANDS (the commands the script needs in WSL). A
#   sentinel file that the wrapper creates only after the commands are found tells
#   "WSL did not run the check" from "the check ran": the status of wsl.exe is read
#   only when the sentinel exists, never to decide a fallback.
#
#   | Situation                                | wsl.exe status    | Sentinel | Result                         |
#   | ---------------------------------------- | ----------------- | -------- | ------------------------------ |
#   | DECKRD_IN_WSL is set (nested re-run)     | no call           | no       | return 1                       |
#   | DECKRD_NO_WSL is 1 (switch chosen)       | no call           | no       | return 1, no notice            |
#   | not a Windows host                       | no call           | no       | return 1                       |
#   | wsl.exe not on PATH                      | no call           | no       | return 1                       |
#   | wsl.exe fails before running (no distro) | 1, 127, 255 ...   | no       | return 1                       |
#   | a needed command is missing in WSL       | 111 (diagnostic)  | no       | return 1                       |
#   | the sentinel cannot be written in WSL    | 111 (diagnostic)  | no       | return 1                       |
#   | the check passes                         | 0                 | yes      | return 0, WSL_RERUN_STATUS 0   |
#   | the check finds a problem                | 1 or any non-zero | yes      | return 0, WSL_RERUN_STATUS kept |
#
#   On a Windows host, when WSL did not run the check (the rows "wsl.exe not on PATH"
#   to "the sentinel cannot be written"), one notice line goes to stderr before return 1:
#     [progress] wsl: WSL is unavailable (wsl.exe not found on PATH), running in the current shell
#     [progress] wsl: WSL is unavailable (wsl.exe did not run the check, status N), running in the current shell
#   The other rows print no notice.
#
#   DECKRD_IN_WSL is set by the call itself, so a script re-run in WSL never nests;
#   the guard is the first statement, before uname.
#
#   DECKRD_NO_WSL=1 forces the current shell on a Windows host. Only the exact value 1
#   forces: unset, empty, 0, true and any other value use WSL as before. Its guard
#   stands right after the DECKRD_IN_WSL guard, before uname, the wsl.exe test and
#   every notice, so a forced run prints nothing and makes no call.
#   The private temp dir of the sentinel is removed on every exit
# @arg $1 string The script to re-run (its path in the current shell)
# @arg $@ string The arguments of the script, passed unchanged
# @set WSL_RERUN_STATUS The exit status of the script run in WSL (empty when it did not run)
# @exitcode 0 The script ran in WSL, WSL_RERUN_STATUS holds its status
# @exitcode 1 The script did not run in WSL: the caller runs it in the current shell
#
wsl_rerun() {
  [[ -z ${DECKRD_IN_WSL:-} ]] || return 1
  [[ ${DECKRD_NO_WSL:-} != 1 ]] || return 1
  local script="$1"
  shift
  WSL_RERUN_STATUS=
  _wsl_is_windows_host || return 1
  command -v wsl.exe > /dev/null 2>&1 || {
    _wsl_notice 'wsl.exe not found on PATH'
    return 1
  }
  local dir sentinel started=1 status=0
  dir="$(mktemp -d)" || return 1
  sentinel="${dir}/started"
  _wsl_call "$sentinel" "$script" "$@" || status=$?
  [[ -e $sentinel ]] || started=0
  rm -rf "$dir"
  if ((! started)); then
    _wsl_notice "wsl.exe did not run the check, status ${status}"
    return 1
  fi
  # shellcheck disable=SC2034 # read by the caller
  WSL_RERUN_STATUS="$status"
}
