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
bootstrap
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
          "claude" "opus" "--model" "opus"
          "claude" "haiku" "--model" "haiku"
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
        It "Then: [Normal] T-LIB-ABC-02: opusplan passes --model opusplan without --thinking"
          _cmd=()
          When call _build_ai_command "claude" "opusplan" _cmd
          The status should equal 0
          The variable '_cmd[1]' should equal "--model"
          The variable '_cmd[2]' should equal "opusplan"
          The variable '_cmd[*]' should not include "--thinking"
        End

        It "Then: [Normal] T-LIB-ABC-03: sonnet-1m passes --model sonnet[1m] without --context-window"
          _cmd=()
          When call _build_ai_command "claude" "sonnet-1m" _cmd
          The status should equal 0
          The variable '_cmd[1]' should equal "--model"
          The variable '_cmd[2]' should equal "sonnet[1m]"
          The variable '_cmd[*]' should not include "--context-window"
          The variable '_cmd[*]' should not include "1000000"
        End

        It "Then: [Normal] T-LIB-ABC-17: sonnet stays --model sonnet without [1m], --context-window or --thinking"
          _cmd=()
          When call _build_ai_command "claude" "sonnet" _cmd
          The status should equal 0
          The variable '_cmd[*]' should include "--model sonnet --strict-mcp-config"
          The variable '_cmd[*]' should not include "[1m]"
          The variable '_cmd[*]' should not include "--context-window"
          The variable '_cmd[*]' should not include "--thinking"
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

    Describe "Given: the copilot CLI and every supported model family"
      Parameters
        '01' 'github/claude-x' 'copilot --model claude-x'
        '02' 'copilot/gemini-2.0' 'copilot --model gemini-2.0'
        '03' 'github/grok-x' 'copilot --model grok-x'
      End

      It "Then: [Normal] T-LIB-ABC-19-$1: $2 builds '$3'"
        _cmd=()
        When call _build_ai_command "copilot" "$2" _cmd
        The status should equal 0
        The variable '_cmd[*]' should equal "$3"
      End
    End

    Describe "Given: the copilot CLI and a prefix with an empty model"
      It "Then: [Edge] T-LIB-ABC-20: github/ returns exit 1"
        _cmd=()
        When call _build_ai_command "copilot" "github/" _cmd
        The status should equal 1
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
        # The exact match, order included, guards every flag (a partial match on "-s" would also hit
        # --skip-git-repo-check). Without --skip-git-repo-check codex refuses to start outside a git
        # repository; without --ignore-user-config the user MCP servers start and pollute the cwd
        It "Then: [Normal] T-LIB-ABC-12: the codex argv matches exactly, including the isolation flags"
          _cmd=()
          When call _build_ai_command "codex" "gpt-4o" _cmd
          The status should equal 0
          The variable '_cmd[*]' should equal "codex exec --model gpt-4o --skip-git-repo-check --ignore-user-config -s read-only --color never"
        End
      End
    End

    Describe "Given: the claude CLI and every model branch"
      Describe "When: _build_ai_command is called"
        # The exact match covers every flag, and that no permission flag is added
        Parameters
          '01' 'default' ''
          '02' 'sonnet' ' --model sonnet'
          '03' 'sonnet-1m' ' --model sonnet[1m]'
          '04' 'opusplan' ' --model opusplan'
          '05' 'claude-3-opus' ' --model claude-3-opus'
        End

        It "Then: [Normal] T-LIB-ABC-18-$1: the $2 argv matches exactly"
          _cmd=()
          When call _build_ai_command "claude" "$2" _cmd
          The status should equal 0
          The variable '_cmd[*]' should equal "claude$3 --strict-mcp-config --mcp-config {\"mcpServers\":{}} -p"
        End
      End
    End


    Describe "Given: the gemini and opencode CLIs"
      It "Then: [Normal] T-LIB-ABC-14: the gemini argv matches exactly"
        _cmd=()
        When call _build_ai_command "gemini" "gemini-2.5-pro" _cmd
        The status should equal 0
        The variable '_cmd[*]' should equal "gemini --model gemini-2.5-pro"
      End

      It "Then: [Normal] T-LIB-ABC-15: the opencode argv matches exactly"
        _cmd=()
        When call _build_ai_command "opencode" "opencode/big-pickle" _cmd
        The status should equal 0
        The variable '_cmd[*]' should equal "opencode run --model opencode/big-pickle"
      End
    End

    Describe "Given: an empty or unknown CLI name"
      Parameters
        '01' ''
        '02' 'unknown-cli'
      End

      It "Then: [Error] T-LIB-ABC-16-$1: CLI '$2' returns exit 1"
        _cmd=()
        When call _build_ai_command "$2" "sonnet" _cmd
        The status should equal 1
      End
    End
  End
End
