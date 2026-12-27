#!/usr/bin/env bash
# ai-runner-model.spec.sh - ShellSpec tests for resolve_ai_model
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
      End
    End
  End
End
