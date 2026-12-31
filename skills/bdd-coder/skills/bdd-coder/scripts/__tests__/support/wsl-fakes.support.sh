#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/support/wsl-fakes.support.sh
# @(#) : Shared fake WSL commands for the specs
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @file wsl-fakes.support.sh
# @brief Fake uname, cygpath, wslpath and wsl.exe that the WSL re-run specs share
# @description
#   Support file for the specs of check-test-ids.sh, check-test-abbrs.sh and wsl-rerun.lib.sh.
#   It is not a spec (its name does not match *.spec.sh) and it is not a library of the scripts.
#   Source it at the top of a spec, and fail loudly when it is missing:
#
#     . "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/support/wsl-fakes.support.sh" || exit 1
#
#   A second load does nothing (double-load guard). The array WSLFX_FUNCTIONS lists
#   every function of the file, so a spec can check that none is missing.
#
#   Contract: the functions read only these names and call no function of a spec.
#   - _FIXTURE: the fixture directory of the spec. The fakes go to ${_FIXTURE}/.bin
#   - FAKE_DIR: the directory where the fake wsl.exe writes wsl.log (normally _FIXTURE)
#     wslfx_enter_windows sets it and the FAKE_ variables below to their defaults
#   - FAKE_UNAME: what the fake uname prints for -s
#   - FAKE_WSL_STATUS, FAKE_WSL_OUT, FAKE_WSL_ERR: exit status, stdout and stderr of the fake wsl.exe
#
#   The fake wsl.exe that works creates the sentinel and logs one call to ${FAKE_DIR}/wsl.log:
#   <sentinel>, the script, N, the N commands, the arguments, and a closing -- line.
#
# @version 0.1.0

# shellcheck shell=bash
# shellcheck disable=SC2016,SC2034 # fake script text is single-quoted on purpose; WSLFX_FUNCTIONS is read by the specs

[[ -z ${_WSLFX_LOADED:-} ]] || return 0
_WSLFX_LOADED=1

# Names of the functions of this file (checked by the guard example of wsl-rerun.lib.unit.spec.sh)
WSLFX_FUNCTIONS=(
  wslfx_write_command
  wslfx_write_wsl_fakes
  wslfx_write_wsl_runner
  wslfx_path_without_wsl
  wslfx_found_without_wsl
  wslfx_calls
  wslfx_read_argv
  wslfx_script_and_args
  wslfx_commands
  wslfx_enter_windows
  wslfx_leave_windows
)

#
# @description Create an executable fake command in ${_FIXTURE}/.bin
# @arg $1 string Command name
# @arg $@ string Lines of the bash script (from the second argument on)
#
wslfx_write_command() {
  local name="$1"
  shift
  mkdir -p "${_FIXTURE}/.bin"
  printf '%s\n' "#!${BASH}" "$@" > "${_FIXTURE}/.bin/${name}"
  chmod +x "${_FIXTURE}/.bin/${name}"
}

#
# @description Write the fake uname, cygpath and wsl.exe. The fake wsl.exe that works creates the
#   sentinel, logs the elements of the call from the sentinel on to wsl.log, prints
#   FAKE_WSL_OUT and FAKE_WSL_ERR and exits with FAKE_WSL_STATUS
#
wslfx_write_wsl_fakes() {
  wslfx_write_command uname 'if [[ ${1:-} == -s ]]; then echo "$FAKE_UNAME"; else exec "$FAKE_REAL_UNAME" "$@"; fi'
  FAKE_REAL_UNAME="$(command -v uname)"
  export FAKE_REAL_UNAME
  wslfx_write_command cygpath 'case "$1" in -w) echo "WIN-W:$2" ;; -m) echo "WIN-M:$2" ;; esac'
  wslfx_write_command wsl.exe \
    'args=("$@")' \
    'for i in "${!args[@]}"; do' \
    '  if [[ ${args[i]} == -c ]]; then' \
    '    : >"${args[i + 3]#WIN-M:}"' \
    '    { printf "%s\n" "<sentinel>" "${args[@]:i + 4}"; echo --; } >>"$FAKE_DIR/wsl.log"' \
    '    break' \
    '  fi' \
    'done' \
    '[[ -z $FAKE_WSL_OUT ]] || printf "%s\n" "$FAKE_WSL_OUT"' \
    '[[ -z $FAKE_WSL_ERR ]] || printf "%s\n" "$FAKE_WSL_ERR" >&2' \
    'exit "$FAKE_WSL_STATUS"'
}

#
# @description Replace the fake wsl.exe with one that runs the command after -e like WSL does (the real
#   wrapper and the real script, with the marker from the argv), and write a fake wslpath that drops the
#   WIN-M: prefix. It logs one -- line per call and stops with status 99 without running anything after
#   the 3rd call, so a broken marker gives a failing example and never an endless recursion
#
wslfx_write_wsl_runner() {
  wslfx_write_command wslpath '[[ $1 == -u ]] && echo "${2#WIN-M:}"'
  wslfx_write_command wsl.exe \
    'echo -- >>"$FAKE_DIR/wsl.log"' \
    '(($(grep -c "^--$" "$FAKE_DIR/wsl.log") <= 3)) || exit 99' \
    'args=("$@")' \
    'for i in "${!args[@]}"; do' \
    '  if [[ ${args[i]} == -e ]]; then' \
    '    exec "${args[@]:i + 1}"' \
    '  fi' \
    'done' \
    'exit 98'
}

#
# @description Print a PATH without wsl.exe: the fixture .bin (fake uname and cygpath only) first, then
#   every entry of the current PATH that holds no wsl.exe. A real wsl.exe is on PATH under Git Bash and
#   under WSL interop
# @stdout The PATH value, without a newline
#
wslfx_path_without_wsl() {
  local dir path="${_FIXTURE}/.bin"
  rm -f "${_FIXTURE}/.bin/wsl.exe"
  while IFS= read -r -d: dir || [[ -n $dir ]]; do
    [[ -e ${dir}/wsl.exe ]] || path+=":${dir}"
  done <<< "${PATH}"
  printf '%s' "$path"
}

#
# @description Print what command -v wsl.exe finds on the PATH of wslfx_path_without_wsl (nothing when none)
#
wslfx_found_without_wsl() {
  PATH="$(wslfx_path_without_wsl)" command -v wsl.exe || true
}

#
# @description Print the number of wsl.exe calls that the fake recorded (0 when it was never called)
#
wslfx_calls() {
  [[ -f ${_FIXTURE}/wsl.log ]] || { echo 0 && return 0; }
  grep -c '^--$' "${_FIXTURE}/wsl.log"
}

#
# @description Read the first recorded call into argv of the caller. The elements are
#   <sentinel>, the script, N, the N commands, the arguments, and the closing --
#
wslfx_read_argv() {
  mapfile -t argv < "${_FIXTURE}/wsl.log"
}

#
# @description Print the script path and the script arguments of the first recorded call
#
wslfx_script_and_args() {
  local -a argv
  wslfx_read_argv
  printf '%s\n' "${argv[1]}" "${argv[@]:$((3 + argv[2])):$((${#argv[@]} - 4 - argv[2]))}"
}

#
# @description Print the number N and the N commands of the first recorded call, one per line
#
wslfx_commands() {
  local -a argv
  wslfx_read_argv
  printf '%s\n' "${argv[@]:2:$((1 + argv[2]))}"
}

#
# @description Turn the fixture into a Windows host with a working fake wsl.exe: a private TMPDIR, the
#   defaults of the FAKE_ variables, the fakes of wslfx_write_wsl_fakes, and the marker DECKRD_IN_WSL
#   removed so that a run reaches the WSL re-run. wslfx_leave_windows restores TMPDIR
#
wslfx_enter_windows() {
  _WSLFX_ORIG_TMPDIR="${TMPDIR-}"
  unset DECKRD_IN_WSL
  mkdir -p "${_FIXTURE}/tmp"
  export TMPDIR="${_FIXTURE}/tmp" FAKE_DIR="$_FIXTURE"
  export FAKE_UNAME=MINGW64_NT-10.0-26300 FAKE_WSL_STATUS=0 FAKE_WSL_OUT='' FAKE_WSL_ERR=''
  wslfx_write_wsl_fakes
}

#
# @description Restore the TMPDIR that wslfx_enter_windows replaced
#
wslfx_leave_windows() {
  if [[ -n $_WSLFX_ORIG_TMPDIR ]]; then export TMPDIR="$_WSLFX_ORIG_TMPDIR"; else unset TMPDIR; fi
}
