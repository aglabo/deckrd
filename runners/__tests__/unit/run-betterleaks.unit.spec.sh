#!/usr/bin/env bash
# src: runners/__tests__/unit/run-betterleaks.unit.spec.sh
# @(#) : ShellSpec unit tests for run-betterleaks.sh main()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/run-betterleaks.sh"

# ─── Internal Helpers

# Creates the fixture directory (_TEST_DIR), the stub argument log (_STUB_LOG),
# and resets the stub exit codes (_STUB_RC for betterleaks, _GIT_RC for git) to 0.
# Sets the git stub argument log (_GIT_LOG), the betterleaks stdin capture (_STDIN_FILE)
# and the diff text the git stub prints (_STUB_DIFF).
# Points PROJECT_ROOT at _TEST_DIR so the repository's configs/betterleaks.toml is not found.
_setup_env() {
  _TEST_DIR=$(mktemp -d)
  # shellcheck disable=SC2034 # read by main() via resolve_config_file in utils.lib.sh
  PROJECT_ROOT="${_TEST_DIR}"
  _STUB_LOG=$(mktemp)
  _STUB_RC=0
  _GIT_RC=0
  _GIT_LOG="${_TEST_DIR}/git.log"
  _STDIN_FILE="${_TEST_DIR}/stdin.txt"
  _STUB_DIFF=$'diff --git a/x b/x\n+added line'
}

# Creates the repository config configs/betterleaks.toml under PROJECT_ROOT (_TEST_DIR).
_create_local_config() {
  mkdir -p "${_TEST_DIR}/configs"
  : > "${_TEST_DIR}/configs/betterleaks.toml"
}

# Creates the global config global-configs/betterleaks.toml under the given config directory.
# Arguments: $1 - user config directory (e.g. <tmp>/xdg or <tmp>/home/.config)
_create_global_config() {
  mkdir -p "$1/global-configs"
  : > "$1/global-configs/betterleaks.toml"
}

# Points XDG_CONFIG_HOME at _TEST_DIR/xdg and creates the global config there.
_use_global_config() {
  XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
  _create_global_config "${XDG_CONFIG_HOME}"
}

# Prints the betterleaks arguments expected in staged mode, one per line.
# Arguments: $1 - config file path
_staged_args() {
  printf '%s\n' stdin --git-diff --config "$1" --no-banner --redact
}

# Prints the betterleaks arguments expected in outgoing mode, one per line.
# Arguments: $1 - config file path
_outgoing_args() {
  printf '%s\n' git --commit-list-file=- --include=merges --config "$1" --no-banner --redact
}

# Prints the git arguments expected in outgoing mode, one per line.
# Arguments: $1 - remote name
_rev_list_args() {
  printf '%s\n' rev-list HEAD --branches --tags --not "--remotes=$1"
}

# Removes the fixture directory and the stub argument log.
_cleanup_env() {
  rm -rf "${_TEST_DIR}"
  rm -f "${_STUB_LOG}"
}

# Stub replacing betterleaks: appends each argument to _STUB_LOG, one per line,
# saves stdin to _STDIN_FILE in stdin and git modes, and returns _STUB_RC.
betterleaks() {
  printf '%s\n' "$@" >> "${_STUB_LOG}"
  if [[ ${1-} == stdin || ${1-} == git ]]; then
    cat > "${_STDIN_FILE}"
  fi
  return "${_STUB_RC}"
}

# Stub replacing git: appends each argument to _GIT_LOG, one per line,
# prints _STUB_DIFF, and returns _GIT_RC.
git() {
  printf '%s\n' "$@" >> "${_GIT_LOG}"
  printf '%s\n' "${_STUB_DIFF}"
  return "${_GIT_RC}"
}

# ─── Tests

Describe 'T-RUN-MBL: run-betterleaks.sh main()'
  BeforeEach '_setup_env'
  AfterEach '_cleanup_env'

  Describe 'When: Normal cases'
    It "[Normal] T-RUN-MBL-01: no arguments -> filesystem --config <global> --no-banner --redact ."
      _use_global_config
      When call main
      The status should equal 0
      The lines of contents of file "${_STUB_LOG}" should equal 6
      The line 1 of contents of file "${_STUB_LOG}" should equal "filesystem"
      The line 2 of contents of file "${_STUB_LOG}" should equal "--config"
      The line 3 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/xdg/global-configs/betterleaks.toml"
      The line 4 of contents of file "${_STUB_LOG}" should equal "--no-banner"
      The line 5 of contents of file "${_STUB_LOG}" should equal "--redact"
      The line 6 of contents of file "${_STUB_LOG}" should equal "."
    End

    It "[Normal] T-RUN-MBL-02: main a b -> one filesystem <options> a b"
      _use_global_config
      When call main a b
      The status should equal 0
      The lines of contents of file "${_STUB_LOG}" should equal 7
      The line 1 of contents of file "${_STUB_LOG}" should equal "filesystem"
      The line 2 of contents of file "${_STUB_LOG}" should equal "--config"
      The line 3 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/xdg/global-configs/betterleaks.toml"
      The line 4 of contents of file "${_STUB_LOG}" should equal "--no-banner"
      The line 5 of contents of file "${_STUB_LOG}" should equal "--redact"
      The line 6 of contents of file "${_STUB_LOG}" should equal "a"
      The line 7 of contents of file "${_STUB_LOG}" should equal "b"
    End

    It "[Normal] T-RUN-MBL-03: main --staged -> git diff --cached piped to stdin --git-diff <options>"
      _use_global_config
      When call main --staged
      The status should equal 0
      The contents of file "${_GIT_LOG}" should equal "$(printf '%s\n' diff --cached --no-ext-diff --no-textconv \
        --no-color --src-prefix=a/ --dst-prefix=b/)"
      The contents of file "${_STUB_LOG}" should equal "$(_staged_args "${_TEST_DIR}/xdg/global-configs/betterleaks.toml")"
      The contents of file "${_STDIN_FILE}" should equal "${_STUB_DIFF}"
    End

    It "[Normal] T-RUN-MBL-04: <tmp>/configs/betterleaks.toml exists -> the repository config takes priority"
      _create_local_config
      _use_global_config
      When call main
      The status should equal 0
      The line 3 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/configs/betterleaks.toml"
    End

    It "[Normal] T-RUN-MBL-10: main --outgoing origin -> git rev-list piped to git --commit-list-file=- <options>"
      _create_local_config
      _STUB_DIFF=$'1111111111111111111111111111111111111111\n2222222222222222222222222222222222222222'
      When call main --outgoing origin
      The status should equal 0
      The contents of file "${_GIT_LOG}" should equal "$(_rev_list_args origin)"
      The contents of file "${_STUB_LOG}" should equal "$(_outgoing_args "${_TEST_DIR}/configs/betterleaks.toml")"
      The contents of file "${_STDIN_FILE}" should equal "${_STUB_DIFF}"
    End
  End

  Describe 'When: Error cases'
    It "[Error] T-RUN-MBL-05: betterleaks returns 1 (leaks found) -> main returns 1 unchanged"
      _STUB_RC=1
      _create_local_config
      When call main
      The status should equal 1
    End

    It "[Error] T-RUN-MBL-06: no config locally or globally -> returns 78, betterleaks not called"
      XDG_CONFIG_HOME="${_TEST_DIR}/xdg"
      HOME="${_TEST_DIR}/home"
      When call main
      The status should equal 78
      The stderr should equal "Error: config file not found: ${_TEST_DIR}/configs/betterleaks.toml (local), no global-configs directory: ${_TEST_DIR}/xdg/global-configs, ${_TEST_DIR}/home/.config/global-configs (global)"
      The contents of file "${_STUB_LOG}" should equal ""
    End

    It "[Error] T-RUN-MBL-09: main a b with betterleaks returning 1 -> one call, returns 1"
      _STUB_RC=1
      _create_local_config
      When call main a b
      The status should equal 1
      The lines of contents of file "${_STUB_LOG}" should equal 7
      The line 1 of contents of file "${_STUB_LOG}" should equal "filesystem"
      The line 2 of contents of file "${_STUB_LOG}" should equal "--config"
      The line 3 of contents of file "${_STUB_LOG}" should equal "${_TEST_DIR}/configs/betterleaks.toml"
      The line 4 of contents of file "${_STUB_LOG}" should equal "--no-banner"
      The line 5 of contents of file "${_STUB_LOG}" should equal "--redact"
      The line 6 of contents of file "${_STUB_LOG}" should equal "a"
      The line 7 of contents of file "${_STUB_LOG}" should equal "b"
    End

    It "[Error] T-RUN-MBL-12: main --outgoing without a remote -> returns 2, betterleaks not called"
      _create_local_config
      When call main --outgoing
      The status should equal 2
      The stderr should equal "Error: --outgoing requires a remote name"
      The contents of file "${_STUB_LOG}" should equal ""
    End

    It '[Error] T-RUN-MBL-13: main --outgoing "" -> returns 2, betterleaks not called'
      _create_local_config
      When call main --outgoing ""
      The status should equal 2
      The stderr should equal "Error: --outgoing requires a remote name"
      The contents of file "${_STUB_LOG}" should equal ""
    End

    It "[Error] T-RUN-MBL-14: main --outgoing origin with betterleaks returning 1 -> returns 1"
      _STUB_RC=1
      _create_local_config
      When call main --outgoing origin
      The status should equal 1
    End

    It "[Error] T-RUN-MBL-16: main --staged with betterleaks returning 1 -> returns 1"
      _STUB_RC=1
      _create_local_config
      When call main --staged
      The status should equal 1
    End

    It "[Error] T-RUN-MBL-17: main --staged with git diff failing, betterleaks succeeding -> returns non-zero"
      _GIT_RC=128
      _create_local_config
      When call main --staged
      The status should not equal 0
      The contents of file "${_STUB_LOG}" should equal "$(_staged_args "${_TEST_DIR}/configs/betterleaks.toml")"
    End

    It "[Error] T-RUN-MBL-18: main --outgoing origin with git rev-list failing, betterleaks succeeding -> returns non-zero"
      _GIT_RC=128
      _create_local_config
      When call main --outgoing origin
      The status should not equal 0
      The contents of file "${_STUB_LOG}" should equal "$(_outgoing_args "${_TEST_DIR}/configs/betterleaks.toml")"
    End
  End

  Describe 'When: Edge cases'
    It "[Edge] T-RUN-MBL-07: main --staged a -> paths are ignored in staged mode"
      _create_local_config
      When call main --staged a
      The status should equal 0
      The contents of file "${_STUB_LOG}" should equal "$(_staged_args "${_TEST_DIR}/configs/betterleaks.toml")"
    End

    It '[Edge] T-RUN-MBL-08: main "my dir" -> forwarded as a single argument'
      _create_local_config
      When call main "my dir"
      The status should equal 0
      The lines of contents of file "${_STUB_LOG}" should equal 6
      The line 1 of contents of file "${_STUB_LOG}" should equal "filesystem"
      The line 6 of contents of file "${_STUB_LOG}" should equal "my dir"
    End

    It "[Edge] T-RUN-MBL-11: main --outgoing origin a -> trailing paths are ignored"
      _create_local_config
      When call main --outgoing origin a
      The status should equal 0
      The contents of file "${_GIT_LOG}" should equal "$(_rev_list_args origin)"
      The contents of file "${_STUB_LOG}" should equal "$(_outgoing_args "${_TEST_DIR}/configs/betterleaks.toml")"
    End

    It "[Edge] T-RUN-MBL-15: main --outgoing origin --staged -> --staged takes priority"
      _create_local_config
      When call main --outgoing origin --staged
      The status should equal 0
      The contents of file "${_STUB_LOG}" should equal "$(_staged_args "${_TEST_DIR}/configs/betterleaks.toml")"
    End
  End
End
