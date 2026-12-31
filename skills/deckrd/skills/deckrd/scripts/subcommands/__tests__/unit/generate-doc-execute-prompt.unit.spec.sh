#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc-execute-prompt.unit.spec.sh
# @(#) : ShellSpec tests for ai-runner.lib.sh integration in generate-doc.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2287

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# shellcheck source=../generate-doc.sh
. "${SUBCOMMANDS_DIR}/generate-doc.sh"

Describe "generate-doc.sh ai-runner.sh integration"

  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "T-SUB-LD: ai-runner.sh loading"
    Describe "When: generate-doc.sh is sourced"
      It "Then: [Normal] T-SUB-LD-01: the run_ai function exists"
        When call type run_ai
        The status should equal 0
        The output should include "run_ai"
      End

      It "Then: [Normal] T-SUB-LD-02: validate_ai_model is the ai-runner.sh version (errors on empty argument)"
        When call validate_ai_model ""
        The status should equal 1
        The stderr should include "Error:"
      End
    End
  End

  Describe "T-SUB-EP: execute_prompt (run_ai call check)"

    setup_execute_prompt_tmpdir() {
      setup_deckrd_tmpdir
      SESSION_FILE="${DECKRD_TMPDIR}/session.json"
      mkdir -p "${DECKRD_TMPDIR}/assets/prompts"
      mkdir -p "${DECKRD_TMPDIR}/assets/templates"
      printf '%s\n' "test prompt" > "${DECKRD_TMPDIR}/assets/prompts/requirements.prompt.md"
      printf '%s\n' "test template" > "${DECKRD_TMPDIR}/assets/templates/requirements.template.md"
    }

    Before "setup_execute_prompt_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: execute_prompt is called with run_ai mocked"
      ##
      # @description Sets the ai_model that execute_prompt reads
      _setup_ai_model() {
        config_init ""
        config_set "ai_model" "sonnet"
      }

      Before "_setup_ai_model"

      ##
      # @description Run execute_prompt with the tmpdir assets, lang `ja` and an empty context
      _run_execute_prompt() {
        execute_prompt \
          "${DECKRD_TMPDIR}/assets/prompts/requirements.prompt.md" \
          "${DECKRD_TMPDIR}/assets/templates/requirements.template.md" \
          "ja" ""
      }

      ##
      # @description Mock of run_ai. Prints the received model name and argument count to stdout
      # @stdout MOCK_RUN_AI_CALLED:model=<model> and MOCK_RUN_AI_ARGC:<argument count>
      run_ai() {
        cat >/dev/null
        echo "MOCK_RUN_AI_CALLED:model=$1"
        echo "MOCK_RUN_AI_ARGC:$#"
        return 0
      }

      It "Then: [Normal] T-SUB-EP-01: run_ai is called with ai_model"
        When call _run_execute_prompt

        The status should equal 0
        The output should include "MOCK_RUN_AI_CALLED:model=sonnet"
      End

      It "Then: [Normal] T-SUB-EP-02: no positional timeout argument is passed to run_ai"
        When call _run_execute_prompt

        The status should equal 0
        # Match the whole line. A partial match would also pass for another count such as ARGC:10
        The line 2 of output should equal "MOCK_RUN_AI_ARGC:1"
      End
    End

  End

End
