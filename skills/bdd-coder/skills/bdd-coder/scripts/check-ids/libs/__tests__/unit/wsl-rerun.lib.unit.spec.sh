#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/__tests__/unit/wsl-rerun.lib.unit.spec.sh
# @(#) : BDD unit tests for wsl-rerun.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- Target under test ---
_LIBRARY_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs"
_LIBRARY="${_LIBRARY_DIR}/wsl-rerun.lib.sh"
Include "$_LIBRARY"

# Shared fake WSL commands (wslfx_*). A missing file stops the whole spec
# shellcheck source=/dev/null
. "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/support/wsl-fakes.support.sh" || exit 1

# The shared WSL fakes (support file) and the functions its contract promises
_SUPPORT_FILE="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/support/wsl-fakes.support.sh"
_SUPPORT_FUNCTIONS=(
  wslfx_write_command wslfx_write_wsl_fakes wslfx_write_wsl_runner wslfx_path_without_wsl
  wslfx_found_without_wsl wslfx_calls wslfx_read_argv wslfx_script_and_args wslfx_commands
  wslfx_enter_windows wslfx_leave_windows
)

# --- Internal helpers ---

# Constants
# The error line for a Windows host without wsl.exe
_NOT_FOUND_ERROR='Error: wsl.exe not found on PATH: install WSL or add wsl.exe to PATH'
# The host variables that the script in WSL reads
_PASSED_VARS=(DECKRD_DOCS DECKRD_DOCS_DIR MODULE_DOCS_SUBDIR TEST_ID_CHECK_ROOT DECKRD_PROGRESS_INTERVAL)

# Functions
# Print the error line for a wsl.exe that did not run the check. $1: its exit status
_not_run_error() {
  printf 'Error: wsl.exe did not run the check, status %s: install a WSL distribution and check that "wsl.exe -e bash -c true" works\n' "$1"
}

# Create the fixture: fake commands in .bin, a private TMPDIR, and the working fake wsl.exe
_setup_fixture() {
  _ORIG_PATH="$PATH"
  _ORIG_PWD="$PWD"
  _ORIG_TMPDIR="${TMPDIR-}"
  _FIXTURE="$(mktemp -d "${TMPDIR:-/tmp}/deckrd-wrl.XXXXXX")"
  mkdir -p "${_FIXTURE}/.bin" "${_FIXTURE}/tmp"
  export TMPDIR="${_FIXTURE}/tmp" FAKE_DIR="$_FIXTURE"
  export FAKE_UNAME=MINGW64_NT-10.0-26300 FAKE_WSL_STARTED=1 FAKE_WSL_STATUS=0 FAKE_WSL_OUT='' FAKE_WSL_ERR=''
  unset DECKRD_IN_WSL WSL_RERUN_STATUS "${_PASSED_VARS[@]}"
  declare -ga WSL_REQUIRED_COMMANDS=(bash git)
  _write_fakes
  cd "$_FIXTURE" || return 1
}

# Remove the fixture and restore the environment
_teardown_fixture() {
  cd "$_ORIG_PWD" || return 1
  rm -rf "$_FIXTURE"
  if [[ -n $_ORIG_TMPDIR ]]; then export TMPDIR="$_ORIG_TMPDIR"; else unset TMPDIR; fi
}

# Write the fake uname, cygpath, wslpath and wsl.exe.
# Not the shared wslfx_write_wsl_fakes: this model also writes uname.log, wslpath, wsl.env and wsl.argv.N
_write_fakes() {
  wslfx_write_command uname \
    'echo "$*" >>"$FAKE_DIR/uname.log"' \
    'if [[ ${1:-} == -s ]]; then echo "$FAKE_UNAME"; else exec "$FAKE_REAL_UNAME" "$@"; fi'
  FAKE_REAL_UNAME="$(command -v uname)"
  export FAKE_REAL_UNAME
  wslfx_write_command cygpath \
    'case "$1" in -w) echo "WIN-W:$2" ;; -m) echo "WIN-M:$2" ;; esac'
  wslfx_write_command wslpath \
    '[[ $1 == -u ]] && echo "${2#WIN-M:}"'
  wslfx_write_command wsl.exe \
    'shopt -s nullglob; calls=("$FAKE_DIR"/wsl.argv.*)' \
    'printf "%s\0" "$@" >"$FAKE_DIR/wsl.argv.$((${#calls[@]} + 1))"' \
    'echo "MSYS2_ARG_CONV_EXCL=${MSYS2_ARG_CONV_EXCL-unset}" >>"$FAKE_DIR/wsl.env"' \
    'args=("$@")' \
    'if [[ $FAKE_WSL_STARTED == 1 ]]; then' \
    '  for i in "${!args[@]}"; do' \
    '    if [[ ${args[i]} == -c ]]; then : >"${args[i + 3]#WIN-M:}"; break; fi' \
    '  done' \
    'fi' \
    '[[ -z $FAKE_WSL_OUT ]] || printf "%s\n" "$FAKE_WSL_OUT"' \
    '[[ -z $FAKE_WSL_ERR ]] || printf "%s\n" "$FAKE_WSL_ERR" >&2' \
    'exit "$FAKE_WSL_STATUS"'
}

# Run wsl_rerun with the fakes first on PATH. $@: wsl_rerun arguments
_run_wrl() {
  PATH="${_FIXTURE}/.bin:${_ORIG_PATH}" wsl_rerun "$@"
}

# Run wsl_rerun with a PATH that holds only the fakes and the real mktemp and rm, and no wsl.exe. $@: wsl_rerun arguments
_run_wrl_without_wsl() {
  local name
  rm -f "${_FIXTURE}/.bin/wsl.exe"
  for name in mktemp rm; do
    wslfx_write_command "$name" "exec '$(command -v "$name")' \"\$@\""
  done
  PATH="${_FIXTURE}/.bin" wsl_rerun "$@"
}

# Load the support file in a subshell and print one line for every problem. Returns 1 on a problem
_check_support_file() {
  local out
  [[ -f $_SUPPORT_FILE ]] || { echo "support file is missing: ${_SUPPORT_FILE}" && return 1; }
  out="$(
    # shellcheck disable=SC1090
    . "$_SUPPORT_FILE" || { echo "support file does not load" && exit 0; }
    local name
    ((${#WSLFX_FUNCTIONS[@]} > 0)) || echo "WSLFX_FUNCTIONS is empty"
    for name in "${_SUPPORT_FUNCTIONS[@]}" "${WSLFX_FUNCTIONS[@]}"; do
      declare -F "$name" >/dev/null || echo "function is not defined: ${name}"
    done
    wslfx_calls() { echo redefined; }
    # shellcheck disable=SC1090
    . "$_SUPPORT_FILE"
    [[ $(wslfx_calls) == redefined ]] || echo "second load redefined wslfx_calls"
  )"
  [[ -z $out ]] || { echo "$out" && return 1; }
}

# Print the entries of TMPDIR, one per line
_tmp_entries() {
  ls -A "$TMPDIR"
}

# Print the number of wsl.exe calls recorded by the fake (0 when it was never called)
_wsl_calls() {
  local calls=()
  shopt -s nullglob
  calls=("${_FIXTURE}"/wsl.argv.*)
  echo "${#calls[@]}"
}

# Print the arguments of the first wsl.exe call, one per line, from the element $1 (0-based).
# The wrapper text prints as <wrapper> and the sentinel as <sentinel>. $2: printf format of an element
_wsl_argv() {
  local -a argv=()
  local element
  mapfile -d '' -t argv <"${_FIXTURE}/wsl.argv.1"
  for element in "${argv[@]:$1}"; do
    if [[ $element == "$WSL_RERUN_WRAPPER" ]]; then
      printf '%s\n' '<wrapper>'
    elif [[ $element == "WIN-M:${TMPDIR}/"*/started ]]; then
      printf '%s\n' '<sentinel>'
    else
      printf "${2:-%s\n}" "$element"
    fi
  done
}

# Run wsl_rerun and print the script arguments of the wsl.exe call, each one in [ ].
# They follow the 14 fixed elements of the call. $@: wsl_rerun arguments
_run_wrl_args() {
  _run_wrl "$@"
  _wsl_argv 14 '[%s]\n'
}

# Run wsl_rerun and print the arguments of the wsl.exe call from the element $1. $2 onward: wsl_rerun arguments
_run_wrl_argv() {
  local from="$1"
  shift
  _run_wrl "$@"
  _wsl_argv "$from"
}

# Run wsl_rerun and print the sentinel argument of the wsl.exe call (element 9, 0-based). $@: wsl_rerun arguments
_run_wrl_sentinel() {
  local -a argv
  _run_wrl "$@"
  mapfile -d '' -t argv <"${_FIXTURE}/wsl.argv.1"
  echo "${argv[9]}"
}

# Write the fake check script x.sh: it logs its arguments, one [ ] per line, and exits with 1
_write_check_script() {
  printf '%s\n' 'printf "[%s]\n" "$@" >"$(dirname "$0")/script.log"' 'exit 1' >"${_FIXTURE}/x.sh"
}

# Fake a WSL that runs the wrapper and x.sh. It drops the host values of the passed variables, as WSL
# does not inherit them, and its wslpath puts /mnt/wsl before every path but the sentinel and the script.
# x.sh writes the variables that it reads to script.log
_write_env_runner() {
  local drop='' name
  for name in "${_PASSED_VARS[@]}"; do drop+=" -u ${name}"; done
  wslfx_write_command wslpath \
    'path=${2#WIN-M:}' \
    'case $path in */started | */x.sh) echo "$path" ;; *) echo "/mnt/wsl${path}" ;; esac'
  wslfx_write_command wsl.exe \
    'while [[ $1 != -e ]]; do shift; done' \
    'shift' \
    "exec env${drop} \"\$@\""
  printf '%s\n' "for name in DECKRD_IN_WSL ${_PASSED_VARS[*]}; do" \
    '  printf "%s=%s\n" "$name" "${!name-<unset>}"' \
    'done >"$(dirname "$0")/script.log"' >"${_FIXTURE}/x.sh"
}

# Print what x.sh reads: DECKRD_IN_WSL=1, then the passed variables. $@: the expected value of each one
_env_lines() {
  local i
  echo 'DECKRD_IN_WSL=1'
  for i in "${!_PASSED_VARS[@]}"; do
    printf '%s=%s\n' "${_PASSED_VARS[i]}" "${@:i+1:1}"
  done
}

# Run the wrapper text of the library as WSL would. $1: sentinel, $2: script, $3: N, $4 onward: N commands, then arguments
_run_wrapper() {
  PATH="${_FIXTURE}/.bin:${_ORIG_PATH}" bash -c "$WSL_RERUN_WRAPPER" bash "$@"
}

# --- Tests ---

# Retired IDs (never reused). Their examples became rows of a Parameters table or merged into another example:
#   T-RUN-WRL-02, T-RUN-WRL-03 -> rows MSYS_NT and CYGWIN_NT of T-RUN-WRL-01
#   T-RUN-WRL-25               -> the status 111 of T-RUN-WRL-24
#   T-RUN-WRL-31               -> same class as T-RUN-WRL-29 (no special value of DECKRD_NO_WSL)

# wsl_rerun in wsl-rerun.lib.sh: re-runs a check script inside WSL with one wsl.exe call
Describe 'T-RUN-WRL: wsl_rerun'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'Given: a Windows host and a working wsl.exe'
    Describe 'When: the uname is a Windows one'
      # Windows uname (MSYS and CYGWIN rows replace the retired T-RUN-WRL-02 and -03)
      Parameters
        MINGW64_NT-10.0-26300
        MSYS_NT-10.0-19045
        CYGWIN_NT-10.0-19045
      End

      It "Then: [Normal] T-RUN-WRL-01: uname $1 runs the script in WSL"
        FAKE_UNAME=$1
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 0
        The result of function _wsl_calls should equal 1
      End
    End

    Describe 'When: the call is made'
      It 'Then: [Normal] T-RUN-WRL-04: calls wsl.exe exactly once'
        When call _run_wrl /s/x.sh
        The result of function _wsl_calls should equal 1
      End

      It 'Then: [Normal] T-RUN-WRL-05: passes the cwd, the marker, the wrapper, the sentinel, the script and the commands as separate elements'
        When call _run_wrl_argv 0 /s/x.sh
        The output should equal "$(printf '%s\n' --cd "WIN-W:${PWD}" -e env DECKRD_IN_WSL=1 bash -c '<wrapper>' bash '<sentinel>' WIN-M:/s/x.sh 2 bash git)"
      End

      It 'Then: [Normal] T-RUN-WRL-45: puts the sentinel in a deckrd temp dir under TMPDIR and removes it'
        When call _run_wrl_sentinel /s/x.sh
        The output should match pattern "WIN-M:${TMPDIR}/deckrd-temp.??????/started"
        The result of function _tmp_entries should equal ''
      End

      It 'Then: [Normal] T-RUN-WRL-06: turns the MSYS argument conversion off for the call only'
        unset MSYS2_ARG_CONV_EXCL
        When call _run_wrl /s/x.sh
        The contents of file "${_FIXTURE}/wsl.env" should equal 'MSYS2_ARG_CONV_EXCL=*'
        The variable MSYS2_ARG_CONV_EXCL should be undefined
      End
    End

    Describe 'When: wsl.exe runs the check and returns'
      It 'Then: [Normal] T-RUN-WRL-07: passes the exit status 3 through'
        FAKE_WSL_STATUS=3
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 3
      End

      It 'Then: [Normal] T-RUN-WRL-08: returns 0 with the exit status 1 of a check that found a problem'
        FAKE_WSL_STATUS=1
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
      End

      It 'Then: [Normal] T-RUN-WRL-09: passes the exit status 0 through'
        FAKE_WSL_STATUS=0
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 0
      End

      It 'Then: [Normal] T-RUN-WRL-35: passes the exit status 127 of the check through without a message'
        FAKE_WSL_STATUS=127
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 127
        The output should equal ''
        The stderr should equal ''
      End

      It 'Then: [Normal] T-RUN-WRL-10: leaves the stdout of the check unchanged'
        FAKE_WSL_OUT='OK: 1 files, 1 group IDs, 1 case IDs'
        When call _run_wrl /s/x.sh
        The output should equal 'OK: 1 files, 1 group IDs, 1 case IDs'
      End

      It 'Then: [Normal] T-RUN-WRL-11: leaves the stderr of the check unchanged'
        FAKE_WSL_ERR='Error: x'
        When call _run_wrl /s/x.sh
        The output should equal ''
        The stderr should equal 'Error: x'
      End
    End

    Describe 'When: a path variable holds a forward-slash drive-letter path'
      It 'Then: [Edge] T-RUN-WRL-49: passes it converted and lists it in DECKRD_WSL_PATHS'
        export TEST_ID_CHECK_ROOT='C:/x'
        When call _run_wrl_argv 4 /s/x.sh
        The line 2 of output should equal 'TEST_ID_CHECK_ROOT=WIN-M:C:/x'
        The line 3 of output should equal 'DECKRD_WSL_PATHS=TEST_ID_CHECK_ROOT'
      End
    End

    Describe 'When: a path variable holds a backslash drive-letter path'
      It 'Then: [Edge] T-RUN-WRL-50: passes it converted and lists it in DECKRD_WSL_PATHS'
        export TEST_ID_CHECK_ROOT='C:\x'
        When call _run_wrl_argv 4 /s/x.sh
        The line 2 of output should equal 'TEST_ID_CHECK_ROOT=WIN-M:C:\x'
        The line 3 of output should equal 'DECKRD_WSL_PATHS=TEST_ID_CHECK_ROOT'
      End
    End

    Describe 'When: the check script has arguments'
      It 'Then: [Edge] T-RUN-WRL-12: passes --lang and sh,dart as two elements after the commands'
        When call _run_wrl_args /s/x.sh --lang sh,dart
        The output should equal "$(printf '%s\n' '[--lang]' '[sh,dart]')"
      End

      It 'Then: [Edge] T-RUN-WRL-13: passes an argument with a space as one element'
        When call _run_wrl_args /s/x.sh 'a b'
        The output should equal '[a b]'
      End

      It 'Then: [Edge] T-RUN-WRL-14: passes an empty argument as one empty element'
        When call _run_wrl_args /s/x.sh ''
        The output should equal '[]'
      End

      It 'Then: [Edge] T-RUN-WRL-15: passes no element after the commands when there are no arguments'
        When call _run_wrl_args /s/x.sh
        The output should equal ''
      End
    End
  End

  Describe 'Given: the wrapper text run directly with a fake wslpath'
    BeforeEach '_write_check_script'

    Describe 'When: every needed command exists'
      It 'Then: [Normal] T-RUN-WRL-16: creates the sentinel, runs the script with its arguments and returns its status'
        When call _run_wrapper "WIN-M:${_FIXTURE}/tmp/started" "WIN-M:${_FIXTURE}/x.sh" 2 bash git 'a b' ''
        The status should equal 1
        The path "${_FIXTURE}/tmp/started" should be file
        The contents of file "${_FIXTURE}/script.log" should equal "$(printf '%s\n' '[a b]' '[]')"
      End
    End

    Describe 'When: a needed command is missing'
      It 'Then: [Error] T-RUN-WRL-17: names it on stderr, creates the sentinel and returns 1 without running the script'
        When call _run_wrapper "WIN-M:${_FIXTURE}/tmp/started" "WIN-M:${_FIXTURE}/x.sh" 2 bash no-such-cmd-wrl-test
        The status should equal 1
        The stderr should equal 'Error: not found in WSL: no-such-cmd-wrl-test: install it in WSL'
        The path "${_FIXTURE}/tmp/started" should be file
        The path "${_FIXTURE}/script.log" should not be exist
      End

      It 'Then: [Error] T-RUN-WRL-36: names every missing command and returns 1 without running the script'
        When call _run_wrapper "WIN-M:${_FIXTURE}/tmp/started" "WIN-M:${_FIXTURE}/x.sh" 3 no-such-cmd-wrl-a bash no-such-cmd-wrl-b
        The status should equal 1
        The stderr should equal 'Error: not found in WSL: no-such-cmd-wrl-a no-such-cmd-wrl-b: install it in WSL'
        The path "${_FIXTURE}/script.log" should not be exist
      End
    End

    Describe 'When: a path variable cannot be converted'
      It 'Then: [Error] T-RUN-WRL-48: exits 111 with one error that names the variable, without running the script'
        wslfx_write_command wslpath \
          'case $2 in */deckrd-bad) echo "wslpath: $2" >&2; exit 1 ;; *) echo "${2#WIN-M:}" ;; esac'
        export TEST_ID_CHECK_ROOT='//host/deckrd-bad' DECKRD_WSL_PATHS=TEST_ID_CHECK_ROOT
        When call _run_wrapper "WIN-M:${_FIXTURE}/tmp/started" "WIN-M:${_FIXTURE}/x.sh" 2 bash git
        The status should equal 111
        The path "${_FIXTURE}/tmp/started" should not be exist
        The path "${_FIXTURE}/script.log" should not be exist
        The stderr should equal 'Error: WSL cannot convert TEST_ID_CHECK_ROOT=//host/deckrd-bad: set it to a path that WSL can see'
      End
    End

    Describe 'When: the sentinel cannot be written'
      It 'Then: [Error] T-RUN-WRL-18: exits 111 with one error that names the temp dir, without running the script'
        When call _run_wrapper "WIN-M:${_FIXTURE}/no-such-dir/started" "WIN-M:${_FIXTURE}/x.sh" 2 bash git
        The status should equal 111
        The path "${_FIXTURE}/script.log" should not be exist
        The stderr should equal "Error: WSL cannot write to the temp dir WIN-M:${_FIXTURE}/no-such-dir: set TMPDIR to a directory that WSL can see"
      End
    End
  End

  Describe 'Given: a Windows host and a wsl.exe that runs the wrapper'
    BeforeEach '_write_check_script' 'wslfx_write_wsl_runner'

    Describe 'When: a needed command is missing in WSL'
      It 'Then: [State] T-RUN-WRL-37: returns 0 with the status 1 and only the missing command error'
        WSL_REQUIRED_COMMANDS=(bash no-such-cmd-wrl-test)
        When call _run_wrl "${_FIXTURE}/x.sh"
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The output should equal ''
        The stderr should equal 'Error: not found in WSL: no-such-cmd-wrl-test: install it in WSL'
        The path "${_FIXTURE}/script.log" should not be exist
      End
    End
  End

  Describe 'Given: a Windows host with variables set for the check'
    BeforeEach '_write_env_runner'

    Describe 'When: the path variables are set'
      It 'Then: [Normal] T-RUN-WRL-38: the script reads each one as one WSL path'
        export DECKRD_DOCS=/h/docs DECKRD_DOCS_DIR='/h/docs dir' MODULE_DOCS_SUBDIR=/h/docs/ns/mod TEST_ID_CHECK_ROOT=/h/root
        When call _run_wrl "${_FIXTURE}/x.sh"
        The variable WSL_RERUN_STATUS should equal 0
        The contents of file "${_FIXTURE}/script.log" should equal "$(_env_lines /mnt/wsl/h/docs '/mnt/wsl/h/docs dir' /mnt/wsl/h/docs/ns/mod /mnt/wsl/h/root '<unset>')"
      End
    End

    Describe 'When: DECKRD_PROGRESS_INTERVAL is set'
      It 'Then: [Normal] T-RUN-WRL-39: the script reads it unchanged'
        export DECKRD_PROGRESS_INTERVAL=3
        When call _run_wrl "${_FIXTURE}/x.sh"
        The contents of file "${_FIXTURE}/script.log" should equal "$(_env_lines '<unset>' '<unset>' '<unset>' '<unset>' 3)"
      End
    End

    Describe 'When: only TEST_ID_CHECK_ROOT is set'
      It 'Then: [Edge] T-RUN-WRL-40: the other variables stay unset for the script'
        export TEST_ID_CHECK_ROOT=/h/root
        When call _run_wrl "${_FIXTURE}/x.sh"
        The contents of file "${_FIXTURE}/script.log" should equal "$(_env_lines '<unset>' '<unset>' '<unset>' /mnt/wsl/h/root '<unset>')"
      End
    End

    Describe 'When: the path variables hold absolute paths with a space'
      It 'Then: [Normal] T-RUN-WRL-41: converts each one and keeps it one value'
        export DECKRD_DOCS='/c/deckrd a/docs' DECKRD_DOCS_DIR='/c/deckrd a/docs-dir'
        export MODULE_DOCS_SUBDIR='/c/deckrd a/module' TEST_ID_CHECK_ROOT='/c/deckrd a/root'
        When call _run_wrl "${_FIXTURE}/x.sh"
        The contents of file "${_FIXTURE}/script.log" should equal "$(_env_lines '/mnt/wsl/c/deckrd a/docs' '/mnt/wsl/c/deckrd a/docs-dir' '/mnt/wsl/c/deckrd a/module' '/mnt/wsl/c/deckrd a/root' '<unset>')"
      End
    End

    Describe 'When: DECKRD_PROGRESS_INTERVAL is 5'
      It 'Then: [Normal] T-RUN-WRL-42: the script reads 5'
        export DECKRD_PROGRESS_INTERVAL=5
        When call _run_wrl "${_FIXTURE}/x.sh"
        The contents of file "${_FIXTURE}/script.log" should equal "$(_env_lines '<unset>' '<unset>' '<unset>' '<unset>' 5)"
      End
    End

    Describe 'When: a path variable holds a relative path'
      It 'Then: [Edge] T-RUN-WRL-43: the script reads the same relative path'
        export TEST_ID_CHECK_ROOT='deckrd sub/root'
        When call _run_wrl "${_FIXTURE}/x.sh"
        The contents of file "${_FIXTURE}/script.log" should equal "$(_env_lines '<unset>' '<unset>' '<unset>' 'deckrd sub/root' '<unset>')"
      End
    End

    Describe 'When: the variables are unset or empty'
      It 'Then: [Edge] T-RUN-WRL-44: the script reads each one as unset or empty'
        export DECKRD_DOCS_DIR='' MODULE_DOCS_SUBDIR='' TEST_ID_CHECK_ROOT='' DECKRD_PROGRESS_INTERVAL=''
        When call _run_wrl "${_FIXTURE}/x.sh"
        The variable WSL_RERUN_STATUS should equal 0
        The contents of file "${_FIXTURE}/script.log" should equal "$(_env_lines '<unset>' '' '' '' '')"
      End
    End
  End

  Describe 'Given: a Windows host where the sentinel dir cannot be made'
    Describe 'When: TMPDIR is relative'
      It 'Then: [Error] T-RUN-WRL-46: returns 0 with the status 1, an error about TMPDIR and no call'
        export TMPDIR=tmp
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The output should equal ''
        The stderr should include 'set TMPDIR to an existing absolute directory'
        The result of function _wsl_calls should equal 0
      End
    End

    Describe 'When: TMPDIR does not exist'
      It 'Then: [Edge] T-RUN-WRL-47: returns 0 with the status 1, an error about TMPDIR and no call'
        export TMPDIR="${_FIXTURE}/no-such-dir"
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The output should equal ''
        The stderr should include 'set TMPDIR to an existing absolute directory'
        The result of function _wsl_calls should equal 0
      End
    End
  End

  Describe 'Given: wsl.exe did not run the check'
    Describe 'When: wsl.exe fails before the wrapper ran'
      It 'Then: [Error] T-RUN-WRL-19: returns 0 with the status 1 and the error for the wsl.exe status 127'
        FAKE_WSL_STARTED=0
        FAKE_WSL_STATUS=127
        WSL_RERUN_STATUS=stale
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The output should equal ''
        The stderr should equal "$(_not_run_error 127)"
        The result of function _wsl_calls should equal 1
        The result of function _tmp_entries should equal ''
      End
    End

    Describe 'When: wsl.exe ran the check'
      It 'Then: [State] T-RUN-WRL-21: removes the sentinel directory after the call'
        When call _run_wrl /s/x.sh
        The status should be success
        The result of function _tmp_entries should equal ''
      End
    End

    Describe 'When: DECKRD_IN_WSL is set'
      It 'Then: [State] T-RUN-WRL-22: returns 1 before uname, wsl.exe and mktemp are used'
        DECKRD_IN_WSL=1
        When call _run_wrl /s/x.sh
        The status should equal 1
        The path "${_FIXTURE}/uname.log" should not be exist
        The result of function _wsl_calls should equal 0
        The result of function _tmp_entries should equal ''
      End
    End

    Describe 'When: wsl.exe is not on PATH'
      It 'Then: [State] T-RUN-WRL-20: returns 0 with the status 1 and no call or temp dir'
        When call _run_wrl_without_wsl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The output should equal ''
        The stderr should equal "$_NOT_FOUND_ERROR"
        The result of function _wsl_calls should equal 0
        The result of function _tmp_entries should equal ''
      End

      It 'Then: [Error] T-RUN-WRL-23: prints one error line that says how to fix it'
        When call _run_wrl_without_wsl /s/x.sh
        The status should be success
        The stderr should equal "$_NOT_FOUND_ERROR"
      End
    End

    Describe 'When: the wrapper exits 111 before the check'
      It 'Then: [Error] T-RUN-WRL-24: returns 0 with the status 1 and only the error of the wrapper for the status 111'
        FAKE_WSL_STARTED=0
        FAKE_WSL_STATUS=111
        FAKE_WSL_ERR='Error: from the wrapper'
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The output should equal ''
        The stderr should equal 'Error: from the wrapper'
        The result of function _wsl_calls should equal 1
        The result of function _tmp_entries should equal ''
      End
    End

    Describe 'When: wsl.exe exits 0 without running the check'
      It 'Then: [Edge] T-RUN-WRL-34: returns 0 with the status 1 and the error'
        FAKE_WSL_STARTED=0
        FAKE_WSL_STATUS=0
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The stderr should equal "$(_not_run_error 0)"
      End
    End

    Describe 'When: the host is not a Windows one'
      # Host uname (Linux is also a host that is itself WSL)
      Parameters
        Linux
        Darwin
      End

      It "Then: [Edge] T-RUN-WRL-26: prints no notice and makes no call on a non-Windows host ($1)"
        FAKE_UNAME=$1
        When call _run_wrl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal ''
        The result of function _wsl_calls should equal 0
        The result of function _tmp_entries should equal ''
      End
    End

    Describe 'When: DECKRD_IN_WSL is set and wsl.exe is not on PATH'
      It 'Then: [State] T-RUN-WRL-27: prints no notice on a nested re-run'
        DECKRD_IN_WSL=1
        When call _run_wrl_without_wsl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal ''
        The result of function _wsl_calls should equal 0
      End
    End

    Describe 'When: wsl.exe ran the check and it found a problem'
      It 'Then: [State] T-RUN-WRL-28: prints no notice for the exit status 1'
        FAKE_WSL_STATUS=1
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The output should equal ''
        The stderr should equal ''
      End
    End
  End

  Describe 'Given: DECKRD_NO_WSL is 1 on a Windows host'
    Describe 'When: wsl.exe works'
      It 'Then: [Normal] T-RUN-WRL-29: runs the script in WSL with one call, the switch having no effect'
        DECKRD_NO_WSL=1
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 0
        The output should equal ''
        The stderr should equal ''
        The result of function _wsl_calls should equal 1
        The result of function _tmp_entries should equal ''
      End
    End

    Describe 'When: wsl.exe is not on PATH'
      It 'Then: [Edge] T-RUN-WRL-30: fails with the same error, the switch having no effect'
        DECKRD_NO_WSL=1
        When call _run_wrl_without_wsl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 1
        The output should equal ''
        The stderr should equal "$_NOT_FOUND_ERROR"
        The result of function _wsl_calls should equal 0
        The result of function _tmp_entries should equal ''
      End
    End
  End

  Describe 'Given: a run inside WSL (DECKRD_IN_WSL is set)'
    Describe 'When: wsl.exe is not on PATH'
      It 'Then: [State] T-RUN-WRL-32: returns 1 silently with no call or temp dir, even without wsl.exe'
        DECKRD_NO_WSL=1 # an ignored value
        DECKRD_IN_WSL=1
        When call _run_wrl_without_wsl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal ''
        The result of function _wsl_calls should equal 0
        The result of function _tmp_entries should equal ''
      End
    End
  End

  Describe 'Given: the shared WSL fakes support file'
    Describe 'When: it is loaded in a subshell'
      It 'Then: [Error] T-RUN-WRL-33: the file exists, declares every function of its contract and loads once'
        When call _check_support_file
        The status should be success
        The output should equal ''
      End
    End
  End
End
