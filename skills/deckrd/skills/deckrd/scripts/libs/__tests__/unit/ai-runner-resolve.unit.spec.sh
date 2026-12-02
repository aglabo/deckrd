#!/usr/bin/env bash
# ai-runner-resolve.spec.sh - ShellSpec tests for resolve_ai_cli
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090
# shellcheck disable=SC2287

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/ai-runner.lib.sh"
. "$SCRIPT"

Describe "ai-runner.sh"
  Describe "T-LIB-ARLD: ai-runner.sh loading"
    Describe "When: the script is loaded"
      It "Then: [Normal] T-LIB-ARLD-01: the resolve_ai_cli function exists"
        When call type resolve_ai_cli
        The status should equal 0
        The output should include "resolve_ai_cli"
      End

      It "Then: [Normal] T-LIB-ARLD-02: the run_ai function exists"
        When call type run_ai
        The status should equal 0
        The output should include "run_ai"
      End
    End
  End

  Describe "T-LIB-ARRC: resolve_ai_cli"
    Describe "Given: a model name with a provider prefix"
      Describe "When: resolve_ai_cli is called"
        Parameters
          "anthropic/claude-3-5" "claude"
          "claude-3-opus" "claude"
          "openai/gpt-4o" "codex"
          "gpt-4-turbo" "codex"
          "o1-preview" "codex"
          "o3-mini" "codex"
          "google/gemini-2.0" "gemini"
          "gemini-1.5-pro" "gemini"
          "googleai/gemini-3" "gemini"
          "googleai/gemini-2.5" "gemini"
          "github/gpt-4.1" "copilot"
          "github-copilot/gpt-5-mini" "copilot"
          "github-copilot/claude-sonnet-4.6" "copilot"
          "github-copilot/grok-code-fast-1" "copilot"
          "copilot/gpt-4.1" "copilot"
          "opencode/gpt-5" "opencode"
          "opencode/claude-sonnet-4-6" "opencode"
          "opencode/big-pickle" "opencode"
        End

        It "Then: [Normal] T-LIB-ARRC-01: returns $2 for $1"
          When call resolve_ai_cli "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: an alias model name"
      Describe "When: resolve_ai_cli is called"
        Parameters
          "default" "claude"
          "sonnet" "claude"
          "opus" "claude"
          "haiku" "claude"
          "sonnet-1m" "claude"
          "opusplan" "claude"
        End

        It "Then: [Normal] T-LIB-ARRC-02: returns $2 for $1"
          When call resolve_ai_cli "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: an invalid model name"
      Describe "When: resolve_ai_cli is called"
        It "Then: [Error] T-LIB-ARRC-03: an unknown model returns exit 1"
          When call resolve_ai_cli "unknown/model"
          The status should equal 1
        End

        It "Then: [Error] T-LIB-ARRC-04: no argument returns exit 1"
          When call resolve_ai_cli
          The status should equal 1
        End

        It "Then: [Error] T-LIB-ARRC-05: an empty string returns exit 1"
          When call resolve_ai_cli ""
          The status should equal 1
        End
      End
    End

    Describe "Given: edge case input (glob match boundary)"
      Describe "When: resolve_ai_cli is called"
        Describe "Cases that succeed"
          Parameters
            "anthropic/" "claude"
            "openai/" "codex"
            "opencode/" "opencode"
            "copilot/" "copilot"
            "claude-" "claude"
            "o1-" "codex"
            "claude-3 5" "claude"
            "gpt-4;echo hacked" "codex"
          End

          It "Then: [Edge] T-LIB-ARRC-06: returns $2 for $1"
            When call resolve_ai_cli "$1"
            The status should equal 0
            The output should equal "$2"
          End
        End

        Describe "Cases that fail"
          Parameters
            "anthropic"
            "anthropic-fake"
            "opencode-something"
            "github-something/model"
            "o3"
            "copilot"
            "gpt"
            "gemini"
            "12345"
          End

          It "Then: [Edge] T-LIB-ARRC-07: $1 returns exit 1"
            When call resolve_ai_cli "$1"
            The status should equal 1
          End
        End
      End
    End
  End

  Describe "T-LIB-ARVM: validate_ai_model"
    Describe "ai-runner.sh loading"
      It "Then: [Normal] T-LIB-ARVM-01: the validate_ai_model function exists"
        When call type validate_ai_model
        The status should equal 0
        The output should include "validate_ai_model"
      End
    End

    Describe "Given: a valid model identifier"
      Describe "When: validate_ai_model is called"
        Parameters
          "sonnet" "sonnet"
          "opus" "opus"
          "haiku" "haiku"
          "default" "default"
          "sonnet-1m" "sonnet-1m"
          "opusplan" "opusplan"
          "claude-3-opus" "claude-3-opus"
          "anthropic/claude-3-5" "anthropic/claude-3-5"
          "openai/gpt-4o" "openai/gpt-4o"
          "gpt-4-turbo" "gpt-4-turbo"
          "o1-preview" "o1-preview"
          "o3-mini" "o3-mini"
          "gemini-1.5-pro" "gemini-1.5-pro"
          "googleai/gemini-3" "googleai/gemini-3"
          "google/gemini-2.0" "google/gemini-2.0"
          "github/gpt-4.1" "github/gpt-4.1"
          "github-copilot/gpt-5-mini" "github-copilot/gpt-5-mini"
          "copilot/gpt-4.1" "copilot/gpt-4.1"
          "opencode/big-pickle" "opencode/big-pickle"
        End

        It "Then: [Normal] T-LIB-ARVM-02: returns $2 for $1"
          When call validate_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: an invalid model identifier"
      Describe "When: validate_ai_model is called"
        Parameters
          "unknown/model"
          "anthropic"
          "gpt"
          "gemini"
          "12345"
          "anthropic/"
          "openai/"
          "googleai/"
          "google/"
          "github/"
          "github-copilot/"
          "copilot/"
          "opencode/"
        End

        It "Then: [Error] T-LIB-ARVM-03: $1 returns exit 1"
          When call validate_ai_model "$1"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: empty arguments"
      Describe "When: validate_ai_model is called"
        It "Then: [Error] T-LIB-ARVM-04: no argument returns exit 1"
          When call validate_ai_model
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-ARVM-05: an empty string returns exit 1"
          When call validate_ai_model ""
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End
  End
End
