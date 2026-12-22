#!/usr/bin/env bash
# skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/__tests__/unit/wsl-rerun.lib.unit.spec.sh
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

# --- Internal helpers ---

# Functions
# Create the fixture: fake commands in .bin, a private TMPDIR, and the working fake wsl.exe
_setup_fixture() {
  _ORIG_PATH="$PATH"
  _ORIG_PWD="$PWD"
  _ORIG_TMPDIR="${TMPDIR-}"
  _FIXTURE="$(mktemp -d)"
  mkdir -p "${_FIXTURE}/.bin" "${_FIXTURE}/tmp"
  export TMPDIR="${_FIXTURE}/tmp" FAKE_DIR="$_FIXTURE"
  export FAKE_UNAME=MINGW64_NT-10.0-26300 FAKE_WSL_STARTED=1 FAKE_WSL_STATUS=0 FAKE_WSL_OUT='' FAKE_WSL_ERR=''
  unset DECKRD_IN_WSL DECKRD_NO_WSL WSL_RERUN_STATUS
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

# Create an executable fake command in .bin. $1: name, $2 onward: lines of the body
_write_command() {
  local name="$1"
  shift
  printf '%s\n' "#!${BASH}" "$@" >"${_FIXTURE}/.bin/${name}"
  chmod +x "${_FIXTURE}/.bin/${name}"
}

# Write the fake uname, cygpath, wslpath and wsl.exe
_write_fakes() {
  _write_command uname \
    'echo "$*" >>"$FAKE_DIR/uname.log"' \
    'if [[ ${1:-} == -s ]]; then echo "$FAKE_UNAME"; else exec "$FAKE_REAL_UNAME" "$@"; fi'
  FAKE_REAL_UNAME="$(command -v uname)"
  export FAKE_REAL_UNAME
  _write_command cygpath \
    'case "$1" in -w) echo "WIN-W:$2" ;; -m) echo "WIN-M:$2" ;; esac'
  _write_command wslpath \
    '[[ $1 == -u ]] && echo "${2#WIN-M:}"'
  _write_command wsl.exe \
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
    _write_command "$name" "exec '$(command -v "$name")' \"\$@\""
  done
  PATH="${_FIXTURE}/.bin" wsl_rerun "$@"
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

# Write the fake check script x.sh: it logs its arguments, one [ ] per line, and exits with 1
_write_check_script() {
  printf '%s\n' 'printf "[%s]\n" "$@" >"$(dirname "$0")/script.log"' 'exit 1' >"${_FIXTURE}/x.sh"
}

# Run the wrapper text of the library as WSL would. $1: sentinel, $2: script, $3: N, $4 onward: N commands, then arguments
_run_wrapper() {
  PATH="${_FIXTURE}/.bin:${_ORIG_PATH}" bash -c "$WSL_RERUN_WRAPPER" bash "$@"
}

# --- Tests ---

# wsl_rerun in wsl-rerun.lib.sh: re-runs a check script inside WSL with one wsl.exe call
Describe 'T-RUN-WRL: wsl_rerun'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'Given: a Windows host and a working wsl.exe'
    Describe 'When: the uname is a Windows one'
      It 'Then: [Normal] T-RUN-WRL-01: uname MINGW64_NT-10.0-26300 runs the script in WSL'
        FAKE_UNAME=MINGW64_NT-10.0-26300
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 0
        The result of function _wsl_calls should equal 1
      End

      It 'Then: [Normal] T-RUN-WRL-02: uname MSYS_NT-10.0-19045 runs the script in WSL'
        FAKE_UNAME=MSYS_NT-10.0-19045
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 0
        The result of function _wsl_calls should equal 1
      End

      It 'Then: [Normal] T-RUN-WRL-03: uname CYGWIN_NT-10.0-19045 runs the script in WSL'
        FAKE_UNAME=CYGWIN_NT-10.0-19045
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
      It 'Then: [Error] T-RUN-WRL-17: exits 111 without the sentinel and without running the script'
        When call _run_wrapper "WIN-M:${_FIXTURE}/tmp/started" "WIN-M:${_FIXTURE}/x.sh" 2 bash no-such-cmd-wrl-test
        The status should equal 111
        The path "${_FIXTURE}/tmp/started" should not be exist
        The path "${_FIXTURE}/script.log" should not be exist
      End
    End

    Describe 'When: the sentinel cannot be written'
      It 'Then: [Error] T-RUN-WRL-18: exits 111 without running the script'
        When call _run_wrapper "WIN-M:${_FIXTURE}/no-such-dir/started" "WIN-M:${_FIXTURE}/x.sh" 2 bash git
        The status should equal 111
        The path "${_FIXTURE}/script.log" should not be exist
        The stderr should be present
      End
    End
  End

  Describe 'Given: wsl.exe did not run the check'
    Describe 'When: wsl.exe fails before the wrapper ran'
      It 'Then: [State] T-RUN-WRL-19: returns 1 with no status and no output'
        FAKE_WSL_STARTED=0
        FAKE_WSL_STATUS=127
        WSL_RERUN_STATUS=stale
        When call _run_wrl /s/x.sh
        The status should equal 1
        The variable WSL_RERUN_STATUS should equal ''
        The output should equal ''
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
      It 'Then: [State] T-RUN-WRL-20: returns 1 without any call or any temp dir'
        When call _run_wrl_without_wsl /s/x.sh
        The status should equal 1
        The output should equal ''
        The result of function _wsl_calls should equal 0
        The result of function _tmp_entries should equal ''
      End

      It 'Then: [Error] T-RUN-WRL-23: prints one notice line that wsl.exe was not found'
        When call _run_wrl_without_wsl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal '[progress] wsl: WSL is unavailable (wsl.exe not found on PATH), running in the current shell'
      End
    End

    Describe 'When: wsl.exe exits non-zero and the wrapper never ran'
      It 'Then: [Error] T-RUN-WRL-24: prints one notice line with the status 127'
        FAKE_WSL_STARTED=0
        FAKE_WSL_STATUS=127
        When call _run_wrl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal '[progress] wsl: WSL is unavailable (wsl.exe did not run the check, status 127), running in the current shell'
        The variable WSL_RERUN_STATUS should equal ''
        The result of function _tmp_entries should equal ''
        The result of function _wsl_calls should equal 1
      End

      It 'Then: [Error] T-RUN-WRL-25: prints one notice line with the status 111 of a missing command in WSL'
        FAKE_WSL_STARTED=0
        FAKE_WSL_STATUS=111
        When call _run_wrl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal '[progress] wsl: WSL is unavailable (wsl.exe did not run the check, status 111), running in the current shell'
      End
    End

    Describe 'When: the host is not a Windows one'
      It 'Then: [Edge] T-RUN-WRL-26: prints no notice on a non-Windows host'
        FAKE_UNAME=Linux
        When call _run_wrl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal ''
        The result of function _wsl_calls should equal 0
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
    Describe 'When: wsl.exe is on PATH'
      It 'Then: [Normal] T-RUN-WRL-29: returns 1 with no call, no output and no temp dir'
        FAKE_UNAME=MINGW64_NT-10.0-26300
        DECKRD_NO_WSL=1
        When call _run_wrl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal ''
        The variable WSL_RERUN_STATUS should be undefined
        The result of function _wsl_calls should equal 0
        The result of function _tmp_entries should equal ''
      End
    End

    Describe 'When: wsl.exe is not on PATH'
      It 'Then: [Edge] T-RUN-WRL-30: returns 1 with no notice, no call and no temp dir'
        FAKE_UNAME=MINGW64_NT-10.0-26300
        DECKRD_NO_WSL=1
        When call _run_wrl_without_wsl /s/x.sh
        The status should equal 1
        The output should equal ''
        The stderr should equal ''
        The result of function _wsl_calls should equal 0
        The result of function _tmp_entries should equal ''
      End
    End
  End

  Describe 'Given: DECKRD_NO_WSL is not exactly 1 on a Windows host'
    Describe 'When: wsl.exe is on PATH'
      # Row name, value (the row unset leaves the variable unset)
      Parameters
        unset ''
        empty ''
        zero 0
        true true
      End

      It "Then: [Edge] T-RUN-WRL-31: DECKRD_NO_WSL as $1 still runs the script in WSL"
        FAKE_UNAME=MINGW64_NT-10.0-26300
        if [[ $1 == unset ]]; then unset DECKRD_NO_WSL; else DECKRD_NO_WSL="$2"; fi
        When call _run_wrl /s/x.sh
        The status should be success
        The variable WSL_RERUN_STATUS should equal 0
        The output should equal ''
        The stderr should equal ''
        The result of function _wsl_calls should equal 1
        The result of function _tmp_entries should equal ''
      End
    End
  End

  Describe 'Given: DECKRD_NO_WSL and DECKRD_IN_WSL are both set'
    Describe 'When: wsl.exe is not on PATH'
      It 'Then: [State] T-RUN-WRL-32: returns 1 with no notice, no call and no temp dir'
        FAKE_UNAME=MINGW64_NT-10.0-26300
        DECKRD_NO_WSL=1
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
End
