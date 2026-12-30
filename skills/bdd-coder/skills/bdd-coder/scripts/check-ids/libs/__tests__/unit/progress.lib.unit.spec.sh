#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs/__tests__/unit/progress.lib.unit.spec.sh
# @(#) : BDD unit tests for progress.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- Target under test ---
_LIBRARY_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/check-ids/libs"
_LIBRARY="${_LIBRARY_DIR}/progress.lib.sh"
Include "$_LIBRARY"

# --- Internal helpers ---

# Fake clock: the library reads the time through _progress_now, so a fixed value makes every boundary exact
_FAKE_NOW=0
_progress_now() {
  _PROGRESS_NOW=$_FAKE_NOW
}

# Start a run with interval $1 at clock 0 (the value is exported only for the example)
_start_run() {
  export DECKRD_PROGRESS_INTERVAL="$1"
  _FAKE_NOW=0
  progress_reset
}

# Start a run with interval $1, then tick once per remaining argument. Each argument is "<clock> <step> <n> <m>"
_ticks_at() {
  local interval="$1" tick
  shift
  _start_run "$interval"
  for tick in "$@"; do
    # shellcheck disable=SC2086 # the argument is four words on purpose
    set -- $tick
    _FAKE_NOW=$1
    progress_tick "$2" "$3" "$4"
  done
}

# --- Tests ---

# progress_tick in progress.lib.sh: prints the [progress] line on stderr, at most once per interval
Describe 'T-RUN-PRG: progress_tick'
  Describe 'Given: interval 10 and a reset at clock 0'
    Describe 'When: a tick runs at clock 12'
      It 'Then: [Normal] T-RUN-PRG-01: prints one line on stderr only'
        When call _ticks_at 10 '12 ids:sh 3 10'
        The status should be success
        The output should equal ''
        The stderr should equal '[progress] ids:sh 3/10'
      End
    End

    Describe 'When: a second tick runs 3 s after a print'
      It 'Then: [Normal] T-RUN-PRG-02: prints only the first line'
        When call _ticks_at 10 '12 ids:sh 3 10' '15 ids:sh 4 10'
        The status should be success
        The stderr should equal '[progress] ids:sh 3/10'
      End
    End

    Describe 'When: a second tick runs one full interval after a print'
      It 'Then: [Normal] T-RUN-PRG-03: prints both lines'
        When call _ticks_at 10 '12 ids:sh 3 10' '22 ids:sh 9 10'
        The status should be success
        The stderr should equal $'[progress] ids:sh 3/10\n[progress] ids:sh 9/10'
      End
    End

    Describe 'When: a tick runs one second before the interval'
      It 'Then: [Edge] T-RUN-PRG-04: prints nothing'
        When call _ticks_at 10 '9 ids:sh 1 10'
        The status should be success
        The stderr should equal ''
      End
    End

    Describe 'When: a tick runs exactly at the interval'
      It 'Then: [Edge] T-RUN-PRG-05: prints one line'
        When call _ticks_at 10 '10 ids:sh 1 10'
        The status should be success
        The stderr should equal '[progress] ids:sh 1/10'
      End
    End

    Describe 'When: a silent tick runs under set -e'
      # A child shell: set -e is ignored in a subshell that runs inside a tested command (When call)
      _silent_tick_under_set_e() {
        DECKRD_PROGRESS_INTERVAL=10 bash -c 'set -e
          . "$1"
          _progress_now() { _PROGRESS_NOW=0; }
          progress_reset
          progress_tick ids:sh 1 10
          echo after' bash "$_LIBRARY"
      }

      It 'Then: [State] T-RUN-PRG-10: returns 0 and the shell goes on'
        When call _silent_tick_under_set_e
        The status should be success
        The output should equal 'after'
        The stderr should equal ''
      End
    End

    Describe 'When: a due tick runs with PATH set to an empty directory'
      _tick_with_empty_path() {
        local empty saved_path="$PATH" status
        empty="$(mktemp -d)"
        _start_run 10
        _FAKE_NOW=12
        PATH="$empty"
        progress_tick ids:sh 3 10
        status=$?
        PATH="$saved_path"
        rmdir "$empty"
        return "$status"
      }

      It 'Then: [State] T-RUN-PRG-11: prints the line without any external command'
        When call _tick_with_empty_path
        The status should be success
        The stderr should equal '[progress] ids:sh 3/10'
      End
    End
  End

  Describe 'Given: interval 0 and a reset at clock 0'
    Describe 'When: two ticks run at clock 0'
      It 'Then: [Edge] T-RUN-PRG-06: prints a line at every tick'
        When call _ticks_at 0 '0 ids:sh 0 2' '0 ids:sh 1 2'
        The status should be success
        The stderr should equal $'[progress] ids:sh 0/2\n[progress] ids:sh 1/2'
      End
    End

    Describe 'When: a tick runs with a total of 0'
      It 'Then: [Edge] T-RUN-PRG-07: prints 0/0 without dividing'
        When call _ticks_at 0 '0 abbrs:decls 0 0'
        The status should be success
        The stderr should equal '[progress] abbrs:decls 0/0'
      End
    End
  End

  Describe 'Given: a non-numeric interval and a reset at clock 0'
    Describe 'When: a tick runs at clock 9'
      It 'Then: [Error] T-RUN-PRG-08: falls back to the interval 10 and prints nothing'
        When call _ticks_at abc '9 ids:sh 1 10'
        The status should be success
        The stderr should equal ''
      End
    End
  End

  Describe 'Given: the interval 08 and a reset at clock 0'
    Describe 'When: a tick runs at clock 8'
      It 'Then: [Error] T-RUN-PRG-09: reads 08 as decimal 8 and prints one line'
        When call _ticks_at 08 '8 ids:sh 2 10'
        The status should be success
        The stderr should equal '[progress] ids:sh 2/10'
      End
    End
  End
End
