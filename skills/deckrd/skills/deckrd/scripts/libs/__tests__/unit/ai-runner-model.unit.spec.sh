#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-model.unit.spec.sh
# @(#) : ShellSpec tests for resolve_ai_model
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
  Describe "T-LIB-AMRM: resolve_ai_model"
    Describe "Given: a model name with the anthropic prefix"
      Describe "When: resolve_ai_model is called"
        Parameters
          "anthropic/claude-3-5" "claude-3-5"
        End

        It "Then: [Normal] T-LIB-AMRM-01: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a model name with the claude prefix"
      Describe "When: resolve_ai_model is called"
        Parameters
          "claude-3-opus" "claude-3-opus"
        End

        It "Then: [Normal] T-LIB-AMRM-02: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a claude alias model name"
      Describe "When: resolve_ai_model is called"
        Parameters
          "sonnet" "sonnet"
          "opus" "opus"
          "haiku" "haiku"
          "default" "default"
          "sonnet-1m" "sonnet-1m"
          "opusplan" "opusplan"
        End

        It "Then: [Normal] T-LIB-AMRM-03: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a model name with the openai prefix"
      Describe "When: resolve_ai_model is called"
        Parameters
          "openai/gpt-4o" "gpt-4o"
          "openai/o1-preview" "o1-preview"
          "openai/o3-mini" "o3-mini"
        End

        It "Then: [Normal] T-LIB-AMRM-04: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a model name with a gpt/o1/o3 prefix"
      Describe "When: resolve_ai_model is called"
        Parameters
          "gpt-4-turbo" "gpt-4-turbo"
          "o1-preview" "o1-preview"
          "o3-mini" "o3-mini"
        End

        It "Then: [Normal] T-LIB-AMRM-05: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a model name with the googleai/google prefix"
      Describe "When: resolve_ai_model is called"
        Parameters
          "googleai/gemini-3" "gemini-3"
          "google/gemini-2.0" "gemini-2.0"
        End

        It "Then: [Normal] T-LIB-AMRM-06: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a model name with the gemini prefix"
      Describe "When: resolve_ai_model is called"
        Parameters
          "gemini-1.5-pro" "gemini-1.5-pro"
        End

        It "Then: [Normal] T-LIB-AMRM-07: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a model name with a copilot prefix"
      Describe "When: resolve_ai_model is called"
        Parameters
          "github/gpt-4.1" "gpt-4.1"
          "github-copilot/gpt-5-mini" "gpt-5-mini"
          "copilot/claude-sonnet-4.6" "claude-sonnet-4.6"
          "github-copilot/grok-code-fast-1" "grok-code-fast-1"
        End

        It "Then: [Normal] T-LIB-AMRM-08: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a model name with the opencode prefix (any format)"
      Describe "When: resolve_ai_model is called"
        Parameters
          "opencode/big-pickle" "big-pickle"
          "opencode/gpt-5" "gpt-5"
          "opencode/a/b" "a/b"
        End

        It "Then: [Normal] T-LIB-AMRM-09: returns $2 for $1"
          When call resolve_ai_model "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: a prefix with an empty model part"
      Describe "When: resolve_ai_model is called"
        Parameters
          "anthropic/"
          "openai/"
          "copilot/"
          "opencode/"
          "googleai/"
          "google/"
          "github/"
          "github-copilot/"
        End

        It "Then: [Error] T-LIB-AMRM-10: $1 returns exit 1"
          When call resolve_ai_model "$1"
          The status should equal 1
          The stderr should include "model name is required after provider: ${1%/}"
        End
      End
    End

    Describe "Given: a model format that does not match the provider"
      Describe "When: resolve_ai_model is called"
        Parameters
          "anthropic/gpt-4o"
          "openai/claude-3"
          "google/gpt-4"
          "github/unknown-model"
          "googleai/gpt-4"
          "github-copilot/unknown-model"
          "copilot/unknown-model"
        End

        It "Then: [Error] T-LIB-AMRM-11: $1 returns exit 1"
          When call resolve_ai_model "$1"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: the anthropic prefix and a claude alias"
      Describe "When: resolve_ai_model is called"
        It "Then: [Error] T-LIB-AMRM-15: anthropic/sonnet returns exit 1"
          When call resolve_ai_model "anthropic/sonnet"
          The status should equal 1
          The stderr should include "invalid model for anthropic: sonnet"
        End
      End
    End

    Describe "Given: an unknown model"
      Describe "When: resolve_ai_model is called"
        Parameters
          "unknown/model"
          "12345"
          " "
          " sonnet"
          "sonnet "
        End

        It "Then: [Error] T-LIB-AMRM-12: $1 returns exit 1"
          When call resolve_ai_model "$1"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: empty arguments"
      Describe "When: resolve_ai_model is called"
        It "Then: [Error] T-LIB-AMRM-13: no argument returns exit 1"
          When call resolve_ai_model
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-AMRM-17: no argument writes only the exact message"
          When call resolve_ai_model
          The status should equal 1
          The entire output should equal ""
          The stderr should equal "Error: AI model is required"
        End
      End
    End

    Describe "Given: a rejected model"
      Describe "When: resolve_ai_model is called"
        Parameters
          '01' 'openai/claude-3' 'invalid model for openai: claude-3'
          '02' 'google/gpt-4' 'invalid model for google: gpt-4'
          '03' 'github/unknown-model' 'invalid model for copilot: unknown-model'
          '04' 'unknown/model' 'unknown AI model: unknown/model'
          '05' 'grok-x' 'unknown AI model: grok-x'
          '06' 'github/o3-mini' 'invalid model for copilot: o3-mini'
          '07' 'github/sonnet' 'invalid model for copilot: sonnet'
        End

        Describe "Then: [T-02-01] - only the exact message is written"
          It "Then: [Error] T-LIB-AMRM-16-$1: $2 returns 1 with '$3' and no stdout"
            When call resolve_ai_model "$2"
            The status should equal 1
            The entire output should equal ""
            The stderr should equal "Error: $3"
          End
        End
      End
    End
  End
End

Describe "T-LIB-RPM: ai-runner.lib.sh _resolve_prefixed_model"
  Describe "Given: a valid provider-prefixed model"
    It "[Normal] T-LIB-RPM-01: anthropic prefix -> claude-opus-4"
      When call _resolve_prefixed_model "anthropic/claude-opus-4"
      The status should equal 0
      The stdout should equal "claude-opus-4"
      The stderr should equal ""
    End

    It "[Normal] T-LIB-RPM-02: openai prefix -> o3-mini"
      When call _resolve_prefixed_model "openai/o3-mini"
      The status should equal 0
      The stdout should equal "o3-mini"
      The stderr should equal ""
    End

    It "[Normal] T-LIB-RPM-03: google prefix -> gemini-2.5-pro"
      When call _resolve_prefixed_model "google/gemini-2.5-pro"
      The status should equal 0
      The stdout should equal "gemini-2.5-pro"
      The stderr should equal ""
    End

    It "[Normal] T-LIB-RPM-04: copilot prefix -> grok-code-fast-1"
      When call _resolve_prefixed_model "github/grok-code-fast-1"
      The status should equal 0
      The stdout should equal "grok-code-fast-1"
      The stderr should equal ""
    End

    It "[Normal] T-LIB-RPM-05: opencode prefix -> openrouter/qwen3"
      When call _resolve_prefixed_model "opencode/openrouter/qwen3"
      The status should equal 0
      The stdout should equal "openrouter/qwen3"
      The stderr should equal ""
    End
  End
End
