#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/ai-runner-patterns.unit.spec.sh
# @(#) : ShellSpec tests for the AI provider model pattern definitions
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

Describe "T-LIB-AINK: ai-runner.lib.sh _ai_name_kind"
  Describe "Given: a bare claude model name"
    Describe "When: _ai_name_kind is called"
      Describe "Then: [T-01-01] - anthropic is printed"
        It "Then: [Normal] T-LIB-AINK-01: claude-sonnet-4-5 is anthropic"
          When call _ai_name_kind "claude-sonnet-4-5"
          The status should equal 0
          The output should equal "anthropic"
        End
      End
    End
  End

  Describe "Given: a claude alias"
    Describe "When: _ai_name_kind is called"
      Parameters
        "default"
        "sonnet"
        "opus"
        "haiku"
        "sonnet-1m"
        "opusplan"
      End

      Describe "Then: [T-01-01] - anthropic-alias is printed"
        It "Then: [Normal] T-LIB-AINK-02: $1 is anthropic-alias"
          When call _ai_name_kind "$1"
          The status should equal 0
          The output should equal "anthropic-alias"
        End
      End
    End
  End

  Describe "Given: a bare openai model name"
    Describe "When: _ai_name_kind is called"
      Parameters
        "gpt-4o"
        "o1-mini"
        "o3-mini"
      End

      Describe "Then: [T-01-01] - openai is printed"
        It "Then: [Normal] T-LIB-AINK-03: $1 is openai"
          When call _ai_name_kind "$1"
          The status should equal 0
          The output should equal "openai"
        End
      End
    End
  End

  Describe "Given: a bare gemini model name"
    Describe "When: _ai_name_kind is called"
      Describe "Then: [T-01-01] - google is printed"
        It "Then: [Normal] T-LIB-AINK-04: gemini-2.5-pro is google"
          When call _ai_name_kind "gemini-2.5-pro"
          The status should equal 0
          The output should equal "google"
        End
      End
    End
  End
End

Describe "T-LIB-AIPP: ai-runner.lib.sh _ai_prefix_provider"
  Describe "Given: a model name with a known provider prefix"
    Describe "When: _ai_prefix_provider is called"
      Parameters
        "anthropic/x" "anthropic"
        "openai/x" "openai"
        "googleai/x" "google"
        "google/x" "google"
        "github/x" "copilot"
        "github-copilot/x" "copilot"
        "copilot/x" "copilot"
        "opencode/x" "opencode"
      End

      Describe "Then: [T-02-01] - the provider name is printed"
        It "Then: [Normal] T-LIB-AIPP-01: $1 is $2"
          When call _ai_prefix_provider "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End
  End
End

Describe "T-LIB-AICM: ai-runner.lib.sh _ai_is_copilot_model"
  Describe "Given: a model name of each copilot family"
    Describe "When: _ai_is_copilot_model is called"
      Parameters
        "claude-sonnet-4-5"
        "gpt-4o"
        "gemini-2.5-pro"
        "grok-3"
      End

      Describe "Then: [T-03-01] - the name is accepted"
        It "Then: [Normal] T-LIB-AICM-01: $1 returns exit 0"
          When call _ai_is_copilot_model "$1"
          The status should equal 0
        End
      End
    End
  End

  Describe "Given: a name that only the openai set holds"
    Describe "When: _ai_is_copilot_model is called"
      Describe "Then: [T-03-02] - the name is rejected"
        It "Then: [Edge] T-LIB-AICM-02: o3-mini returns exit 1"
          When call _ai_is_copilot_model "o3-mini"
          The status should equal 1
        End
      End
    End
  End
End

Describe "T-LIB-AIFN: ai-runner.lib.sh consumers of the pattern definitions"
  Describe "Given: _ai_name_kind redefined to print openai for zz-1"
    # shellcheck disable=SC2329
    _ai_name_kind() { [[ ${1:-} == zz-1 ]] && echo "openai"; }

    Describe "When: a consumer is called"
      Parameters
        "01" "resolve_ai_cli" "zz-1" "codex"
        "02" "resolve_ai_model" "zz-1" "zz-1"
        "03" "resolve_ai_model" "openai/zz-1" "zz-1"
      End

      Describe "Then: [T-04-01] - the consumer follows the definition"
        It "Then: [Normal] T-LIB-AIFN-01-$1: $2 $3 returns $4"
          When call "$2" "$3"
          The status should equal 0
          The output should equal "$4"
        End
      End
    End
  End

  Describe "Given: _ai_prefix_provider redefined to print openai for oa/gpt-4o"
    # shellcheck disable=SC2329
    _ai_prefix_provider() { [[ ${1:-} == oa/gpt-4o ]] && echo "openai"; }
    # codex - stand-in that makes the CLI installed
    # shellcheck disable=SC2329
    codex() { :; }

    Describe "When: a consumer is called"
      Parameters
        "01" "resolve_ai_cli" "codex"
        "02" "resolve_ai_model" "gpt-4o"
      End

      Describe "Then: [T-04-01] - the consumer follows the definition"
        It "Then: [Normal] T-LIB-AIFN-02-$1: $2 oa/gpt-4o returns $3"
          When call "$2" "oa/gpt-4o"
          The status should equal 0
          The output should equal "$3"
        End
      End
    End

    Describe "When: _prepare_ai_command is called"
      Describe "Then: [T-04-01] - the argv holds the bare model"
        It "Then: [Normal] T-LIB-AIFN-03: --model gpt-4o"
          cmd=()
          When call _prepare_ai_command "oa/gpt-4o" cmd
          The status should equal 0
          The variable "cmd[*]" should include "--model gpt-4o "
        End
      End
    End
  End

  Describe "Given: _ai_is_copilot_model redefined to accept zz-1"
    # shellcheck disable=SC2329
    _ai_is_copilot_model() { [[ ${1:-} == zz-1 ]]; }

    Describe "When: resolve_ai_model is called"
      Describe "Then: [T-04-01] - the consumer follows the definition"
        It "Then: [Normal] T-LIB-AIFN-04: copilot/zz-1 returns zz-1"
          When call resolve_ai_model "copilot/zz-1"
          The status should equal 0
          The output should equal "zz-1"
        End
      End
    End

    Describe "When: _build_ai_command is called"
      Describe "Then: [T-04-01] - the argv holds the accepted model"
        It "Then: [Normal] T-LIB-AIFN-05: copilot/zz-1 builds copilot --model zz-1"
          cmd=()
          When call _build_ai_command "copilot" "copilot/zz-1" cmd
          The status should equal 0
          The variable "cmd[*]" should equal "copilot --model zz-1"
        End
      End
    End
  End
End
