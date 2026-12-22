#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/run-watched.wsl.unit.spec.sh
# @(#) : BDD unit tests for run-watched.sh run through the real wsl.exe
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# --- Test base ---

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- Code under test ---

_SCRIPT="${RWW_SCRIPT_OVERRIDE:-${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/run-watched.sh}"

# Reason shown when the WSL examples are skipped (used by every `Skip if` line below)
_WSL_SKIP_REASON="WSL is not available"

# --- Internal helpers ---

# Functions

# win_marked_count - count the wsl.exe processes whose command line holds the marker
#
# powershell.exe is used because MSYS ps and tasklist.exe show no wsl.exe command line.
# The Name filter keeps powershell.exe itself and any unmarked wsl.exe of the user out of the count.
#
# @arg $1 string The full marker text, e.g. rwd-wsl-<N> or rwd-wsl-keep-<M>
# @stdout The count
win_marked_count() {
  powershell.exe -NoProfile -Command "@(Get-CimInstance Win32_Process -Filter \"Name='wsl.exe'\" | Where-Object { \$_.CommandLine -like '*$1*' }).Count" 2> /dev/null | tr -d '\r'
}

# win_stop_marked - stop the wsl.exe processes whose command line holds the marker
#
# @arg $1 string The full marker text (see win_marked_count)
win_stop_marked() {
  powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='wsl.exe'\" | Where-Object { \$_.CommandLine -like '*$1*' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force }" > /dev/null 2>&1
}

# wsl_count - count the processes inside WSL whose command line matches the pattern
#
# The bracket form keeps the probing sh and grep out of the count.
#
# @arg $1 string Bracket-form grep pattern, e.g. "[s]leep 300\.123"
# @stdout The count
wsl_count() {
  wsl.exe -e sh -c "ps -eo args | grep -c \"$1\" || true" 2> /dev/null | tr -d '\r'
}

# wsl_stop_marked - stop the processes inside WSL whose command line matches one of the example's own patterns
#
# Never pass a generic name: only the patterns that hold the example's unique numbers.
#
# @arg $@ string Bracket-form pkill patterns, e.g. "[s]leep 300\.123"
wsl_stop_marked() {
  local p cmd=''
  for p in "$@"; do cmd+="pkill -f \"$p\"; "; done
  wsl.exe -e sh -c "${cmd}true" > /dev/null 2>&1
}

# wsl_unavailable - succeed when this host cannot run the real wsl.exe
#
# Do NOT write the negation in the `Skip if` line (see command_missing in spec_helper.sh).
#
# @return 0 if wsl.exe is not on PATH or `wsl.exe -e true` fails, 1 if WSL works
wsl_unavailable() {
  ! command -v wsl.exe > /dev/null 2>&1 || ! wsl.exe -e true > /dev/null 2>&1
}

# setup_fake_wsl - make an empty temp dir to use as the whole PATH of one helper example
#
# @set FAKE_WSL_DIR The new directory
setup_fake_wsl() { FAKE_WSL_DIR=$(mktemp -d); }

# cleanup_fake_wsl - remove the temp dir of the example
cleanup_fake_wsl() { rm -rf "${FAKE_WSL_DIR:?}"; }

# run_unavailable_with_fake - run wsl_unavailable with PATH set to the temp dir and print its status
#
# No real wsl.exe is started: PATH holds only the fake one.
#
# @arg $1 string Exit status of the fake wsl.exe, or "none" for a PATH without wsl.exe
# @stdout RC=<status of wsl_unavailable>
run_unavailable_with_fake() {
  local rc
  if [[ $1 != none ]]; then
    printf '#!/bin/sh\nexit %s\n' "$1" > "$FAKE_WSL_DIR/wsl.exe"
    chmod +x "$FAKE_WSL_DIR/wsl.exe"
  fi
  PATH="$FAKE_WSL_DIR" wsl_unavailable
  rc=$?
  printf 'RC=%s' "$rc"
}

# skip_guard_report - report whether each WSL example of this spec starts with the reason-constant skip line
#
# Reads the spec file itself. For the examples 63, 80 and 82 (the list in the awk `ids` variable), the line right
# after the `It` title must be `Skip if "$_WSL_SKIP_REASON" wsl_unavailable`, so a host without WSL skips them and never passes them.
#
# @stdout 63:<guarded|unguarded>|80:<guarded|unguarded>|82:<guarded|unguarded>
skip_guard_report() {
  awk -v want='Skip if "$_WSL_SKIP_REASON" wsl_unavailable' -v ids='63 80 82' '
    function trim(t) { gsub(/^[ \t]+|[ \t]+$/, "", t); return t }
    BEGIN { split(ids, id, " ") }
    /^[ \t]*It "\[[A-Za-z ]+\] T-NL-RWW-[0-9]+:/ { n = $0; sub(/.*T-NL-RWW-/, "", n); sub(/:.*/, "", n); getline; r[n] = (trim($0) == want) ? "guarded" : "unguarded" }
    END { for (i = 1; i in id; i++) printf "%s%s:%s", (i > 1 ? "|" : ""), id[i], r[id[i]] }
  ' "$SHELLSPEC_SPECFILE"
}

# setup_wsl_marker - pick the unique numbers of the example
#
# RWW_N is for the wrapped command, RWW_M for the unrelated processes; they never match.
#
# @set RWW_N Number of the wrapped command
# @set RWW_M Number of the unrelated processes
setup_wsl_marker() {
  RWW_N="$RANDOM$RANDOM"
  RWW_M="$RANDOM$RANDOM"
  while [[ $RWW_M == "$RWW_N" ]]; do RWW_M="$RANDOM$RANDOM"; done
}

# cleanup_wsl_marker - stop only what the example started, found by its markers
#
# Does nothing on a host without WSL: the examples are skipped there and started nothing.
cleanup_wsl_marker() {
  local marker
  wsl_unavailable && return 0
  for marker in "rwd-wsl-$RWW_N" "rwd-wsl-keep-$RWW_M" "rwd-wsl-other-$RWW_M"; do win_stop_marked "$marker"; done
  wsl_stop_marked "[s]leep 300\\.$RWW_N" "[r]wd-wsl-$RWW_N" "[s]leep 301\\.$RWW_M" "[s]leep 302\\.$RWW_M" "[r]wd-wsl-keep-$RWW_M" "[r]wd-wsl-other-$RWW_M"
}

# start_unrelated - start two unrelated wsl.exe sessions in the background, before the wrapper
#
# They are siblings of the wrapper, not descendants of the wrapped command, so run-watched.sh must leave them alone.
# Markers: sleep 301.<M> with rwd-wsl-keep-<M>, and sleep 302.<M> with rwd-wsl-other-<M>.
start_unrelated() {
  wsl.exe -e sh -c "sleep 301.$RWW_M; : rwd-wsl-keep-$RWW_M" > /dev/null 2>&1 &
  wsl.exe -e sh -c "sleep 302.$RWW_M; : rwd-wsl-other-$RWW_M" > /dev/null 2>&1 &
}

# probe_unrelated - print the counts of the unrelated processes
#
# Polls up to about 3 s for the expected counts (WSL starts asynchronously). A lost process shows as a smaller count.
# WSLEXE counts the marked sessions (keep, other) that still have a wsl.exe: one session may show more than one wsl.exe.
#
# @arg $1 string Prefix of the printed names
# @stdout <prefix>SLEEP=<n>|<prefix>WSLEXE=<n>
probe_unrelated() {
  local sl=0 win=0 i
  for i in 1 2 3 4 5 6; do
    sl=$(wsl_count "^[s]leep 301\\.$RWW_M\$")
    win=0
    [[ $(win_marked_count "rwd-wsl-keep-$RWW_M") -gt 0 ]] && ((win++))
    [[ $(win_marked_count "rwd-wsl-other-$RWW_M") -gt 0 ]] && ((win++))
    [[ $sl == 1 && $win == 2 ]] && break
    command sleep 0.5
  done
  printf '%sSLEEP=%s|%sWSLEXE=%s' "$1" "$sl" "$1" "$win"
}

# probe_wsl_left - print the counts of what the wrapped command left behind
#
# Polls up to about 3 s: WSL reaps asynchronously.
#
# @arg $1 string Prefix of the printed names (optional)
# @stdout <prefix>WSLEXE=<n>|<prefix>SLEEP=<n>|<prefix>MARK=<n>
probe_wsl_left() {
  local win=0 sl=0 mk=0 i
  for i in 1 2 3 4 5 6; do
    win=$(win_marked_count "rwd-wsl-$RWW_N")
    sl=$(wsl_count "[s]leep 300\\.$RWW_N")
    mk=$(wsl_count "[r]wd-wsl-$RWW_N")
    [[ $win == 0 && $sl == 0 && $mk == 0 ]] && break
    command sleep 0.5
  done
  printf '%sWSLEXE=%s|%sSLEEP=%s|%sMARK=%s' "${1-}" "$win" "${1-}" "$sl" "${1-}" "$mk"
}

# run_wsl_wrapper - run a silent wsl.exe sleep under run-watched.sh and wait for the idle kill
#
# @return The exit status of run-watched.sh (124 after the idle kill)
run_wsl_wrapper() {
  timeout -s KILL 60 bash "$_SCRIPT" --idle 2 -- wsl.exe -e sh -c "sleep 300.$RWW_N; : rwd-wsl-$RWW_N" > /dev/null 2>&1
}

# run_wsl_kill_case - kill an idle wsl.exe-wrapped sleep by run-watched.sh and print status and left-overs
#
# @arg $1 string Prefix of the left-over names (optional)
# @stdout RC=<status>|<prefix>WSLEXE=<n>|<prefix>SLEEP=<n>|<prefix>MARK=<n>
run_wsl_kill_case() {
  local rc
  run_wsl_wrapper
  rc=$?
  printf 'RC=%s|' "$rc"
  probe_wsl_left "${1-}"
}

# run_wsl_unrelated_case - kill the wrapped command with two unrelated wsl.exe sessions running, and count both sides
#
# @stdout BEFORE_SLEEP=<n>|BEFORE_WSLEXE=<n>|RC=<status>|WRAP_WSLEXE=<n>|WRAP_SLEEP=<n>|WRAP_MARK=<n>|AFTER_SLEEP=<n>|AFTER_WSLEXE=<n>
run_wsl_unrelated_case() {
  start_unrelated
  printf '%s|%s|' "$(probe_unrelated BEFORE_)" "$(run_wsl_kill_case WRAP_)"
  probe_unrelated AFTER_
}

# --- Tests ---

Describe "T-NL-RWW: run-watched.sh through wsl.exe"
  Describe "Given: a host and a fake wsl.exe on a PATH of its own"
    BeforeEach setup_fake_wsl
    AfterEach cleanup_fake_wsl
    Describe "When: wsl_unavailable runs with PATH set to the temp dir"
      Describe "Then: [T-01-01-01] - the status tells whether the WSL examples are skipped"
        Parameters
          0 1
          none 0
          1 0
        End
        It "[Error] T-NL-RWW-79: a fake wsl.exe '$1' (exit status, or none) gives RC=$2"
          When call run_unavailable_with_fake "$1"
          The output should equal "RC=$2"
        End
      End
    End
  End

  Describe "Given: the reason shown for a skipped WSL example"
    Describe "When: the reason constant of both Skip lines is read"
      Describe "Then: [T-01-03-01] - the reason names the missing WSL"
        It "[Edge] T-NL-RWW-67: the reason contains 'WSL is not available'"
          The value "$_WSL_SKIP_REASON" should include "WSL is not available"
        End
      End
    End
  End

  Describe "Given: the three examples that need the real wsl.exe"
    Describe "When: the line after each of their titles is read"
      Describe "Then: [T-01-04-01] - all three are guarded by the skip line with the reason constant"
        It "[FN check] T-NL-RWW-68: prints 63:guarded|80:guarded|82:guarded"
          When call skip_guard_report
          The output should equal "63:guarded|80:guarded|82:guarded"
        End
      End
    End
  End

  Describe "Given: a command run through the real wsl.exe, with markers of its own"
    BeforeEach setup_wsl_marker
    AfterEach cleanup_wsl_marker

    Describe "When: a silent sleep idles past the limit under run-watched.sh"
      Describe "Then: [T-01-01-01] - exit 124 and no wsl.exe or WSL-side sleep is left"
        It "[Normal] T-NL-RWW-80: prints RC=124 and no marked wsl.exe, sleep 300 or marker left"
          Skip if "$_WSL_SKIP_REASON" wsl_unavailable
          When call run_wsl_kill_case
          The output should equal "RC=124|WSLEXE=0|SLEEP=0|MARK=0"
        End
      End
    End

    Describe "When: unrelated WSL processes were started before the wrapper and the wrapped command is killed"
      Describe "Then: [T-01-01-01] - only the wrapped command stops"
        It "[Normal] T-NL-RWW-63: keeps the unrelated sleep 301 and the marked wsl.exe alive"
          Skip if "$_WSL_SKIP_REASON" wsl_unavailable
          When call run_wsl_unrelated_case
          The output should equal "BEFORE_SLEEP=1|BEFORE_WSLEXE=2|RC=124|WRAP_WSLEXE=0|WRAP_SLEEP=0|WRAP_MARK=0|AFTER_SLEEP=1|AFTER_WSLEXE=2"
        End
      End
    End

    Describe "When: the kill example would need the real wsl.exe but no command ran"
      Describe "Then: [T-01-02-01] - the probe finds nothing of an idle marker when no command ran"
        It "[Error] T-NL-RWW-82: prints no marked wsl.exe, sleep 300 or marker for an unused number"
          Skip if "$_WSL_SKIP_REASON" wsl_unavailable
          When call probe_wsl_left
          The output should equal "WSLEXE=0|SLEEP=0|MARK=0"
        End
      End
    End
  End
End
