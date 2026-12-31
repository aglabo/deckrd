#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-resolve.unit.spec.sh
# @(#) : ShellSpec tests for resolve_ai_cli
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090
# shellcheck disable=SC2287

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/ai-runner.lib.sh"
. "$SCRIPT"

Describe "ai-runner.sh"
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
          "github/gpt-4.1" "copilot"
          "github-copilot/gpt-5-mini" "copilot"
          "copilot/gpt-4.1" "copilot"
          "opencode/gpt-5" "opencode"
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

        It "Then: [Error] T-LIB-ARRC-08: a bare grok name returns exit 1 and no output"
          When call resolve_ai_cli "grok-x"
          The status should equal 1
          The output should equal ""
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
            "googleai/" "gemini"
            "google/" "gemini"
            "github/" "copilot"
            "github-copilot/" "copilot"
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
            "o4-mini"
            "copilot"
            "gpt"
            "gemini"
            "12345"
            " "
            " sonnet"
            "sonnet "
            "Sonnet"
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

    Describe "Given: a claude alias behind the anthropic prefix"
      Describe "When: validate_ai_model is called"
        It "Then: [Edge] T-LIB-ARVM-06: anthropic/sonnet is accepted as given"
          When call validate_ai_model "anthropic/sonnet"
          The status should equal 0
          The output should equal "anthropic/sonnet"
          The stderr should equal ""
        End
      End
    End

    Describe "Given: an invalid model identifier"
      Describe "When: validate_ai_model is called"
        Parameters
          "unknown/model"
          "anthropic/"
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
      End
    End

    Describe "Given: an unknown provider"
      Describe "When: validate_ai_model is called"
        It "Then: [Error] T-LIB-ARVM-05: unknown/model writes only the exact message"
          When call validate_ai_model "unknown/model"
          The status should equal 1
          The entire output should equal ""
          The stderr should equal "Error: unknown AI model: unknown/model"
        End
      End
    End
  End
End
