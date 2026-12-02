#!/usr/bin/env bash
# ai-runner-build.spec.sh - ShellSpec tests for _build_ai_command
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/ai-runner.lib.sh"
. "$SCRIPT"

Describe "ai-runner.sh"
  Describe "T-LIB-ABC: _build_ai_command"
    Describe "Given: the claude CLI and a model name"
      Describe "When: _build_ai_command is called"
        Parameters
          "claude" "claude-3-opus" "--model" "claude-3-opus"
          "claude" "sonnet" "--model" "sonnet"
          "claude" "opus" "--model" "opus"
          "claude" "haiku" "--model" "haiku"
          "claude" "opusplan" "--model" "opusplan"
        End

        It "Then: [Normal] T-LIB-ABC-01: cmd contains $3 $4"
          _cmd=()
          When call _build_ai_command "$1" "$2" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "$3"
          The variable '_cmd[*]' should include "$4"
        End
      End
    End

    Describe "Given: model names with special options"
      Describe "When: _build_ai_command is called"
        It "Then: [Normal] T-LIB-ABC-02: opusplan includes --thinking"
          _cmd=()
          When call _build_ai_command "claude" "opusplan" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "--thinking"
        End

        It "Then: [Normal] T-LIB-ABC-03: sonnet-1m includes --context-window 1000000"
          _cmd=()
          When call _build_ai_command "claude" "sonnet-1m" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "--context-window"
          The variable '_cmd[*]' should include "1000000"
        End

        It "Then: [Normal] T-LIB-ABC-04: default does not include --model"
          _cmd=()
          When call _build_ai_command "claude" "default" _cmd
          The status should equal 0
          The variable '_cmd[*]' should not include "--model"
        End
      End
    End

    Describe "Given: the copilot CLI and a prefixed model name"
      Describe "When: _build_ai_command is called"
        It "Then: [Normal] T-LIB-ABC-05: github-copilot/gpt-4o -> model is gpt-4o (prefix stripped)"
          _cmd=()
          When call _build_ai_command "copilot" "github-copilot/gpt-4o" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "gpt-4o"
          The variable '_cmd[*]' should not include "github-copilot"
        End
      End
    End

    Describe "Given: the copilot CLI and an unsupported model name"
      Describe "When: _build_ai_command is called"
        It "Then: [Error] T-LIB-ABC-06: returns exit 1"
          _cmd=()
          When call _build_ai_command "copilot" "unknown-model" _cmd
          The status should equal 1
        End
      End
    End

    Describe "Given: the codex CLI and an openai model name"
      Describe "When: _build_ai_command is called"
        It "Then: [Normal] T-LIB-ABC-10: codex includes exec and --model <model>"
          _cmd=()
          When call _build_ai_command "codex" "gpt-4o" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "exec"
          The variable '_cmd[*]' should include "--model"
          The variable '_cmd[*]' should include "gpt-4o"
        End

        # codex exec refuses to start when cwd is outside a git repository. run_ai does not cd,
        # so if this flag is lost, callers outside a repository silently get an empty response
        It "Then: [Normal] T-LIB-ABC-11: codex keeps --skip-git-repo-check"
          _cmd=()
          When call _build_ai_command "codex" "gpt-4o" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "--skip-git-repo-check"
        End

        # A short flag cannot be protected by a partial match. "-s" is a substring of "--skip-git-repo-check",
        # so `should include "-s"` passes even if -s read-only is removed.
        # Fix it with an exact match including the order
        It "Then: [Normal] T-LIB-ABC-12: the codex argv matches exactly, including the isolation flags"
          _cmd=()
          When call _build_ai_command "codex" "gpt-4o" _cmd
          The status should equal 0
          The variable '_cmd[*]' should equal "codex exec --model gpt-4o --skip-git-repo-check --ignore-user-config -s read-only --color never"
        End

        # Flag that stops the user-configured (~/.codex/config.toml) MCP servers from starting. Without it,
        # codex exec starts [mcp_servers.*], and an MCP server creates and holds working files
        # (such as .cocoindex_code/) under cwd, which pollutes the caller cwd
        It "Then: [Normal] T-LIB-ABC-13: codex keeps --ignore-user-config"
          _cmd=()
          When call _build_ai_command "codex" "gpt-4o" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "--ignore-user-config"
        End
      End
    End

    Describe "Given: the claude CLI and every model branch"
      Describe "When: _build_ai_command is called"
        Parameters
          "default"
          "sonnet"
          "sonnet-1m"
          "opusplan"
          "claude-3-opus"
        End

        It "Then: [Normal] T-LIB-ABC-07: $1 does not include --permission-mode"
          _cmd=()
          When call _build_ai_command "claude" "$1" _cmd
          The status should equal 0
          The variable '_cmd[*]' should not include "--permission-mode"
          The variable '_cmd[*]' should not include "acceptEdits"
        End

        It "Then: [Normal] T-LIB-ABC-08: $1 keeps --strict-mcp-config and the MCP block setting"
          _cmd=()
          When call _build_ai_command "claude" "$1" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "--strict-mcp-config"
          The variable '_cmd[*]' should include "--mcp-config"
          The variable '_cmd[*]' should include '{"mcpServers":{}}'
        End

        It "Then: [Normal] T-LIB-ABC-09: $1 keeps -p for non-interactive execution"
          _cmd=()
          When call _build_ai_command "claude" "$1" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "-p"
        End
      End
    End
  End
End
