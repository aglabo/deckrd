#!/usr/bin/env bash
# ai-runner.spec.sh - ShellSpec integration tests for run_ai with Mock CLI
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
  Describe "T-LIB-RAI: run_ai"
    # Common mock helper
    setup_mock_cli() {
      local name="$1"
      MOCK_BIN=$(make_spec_tmpdir)
      printf '#!/usr/bin/env bash\necho "MOCK_%s:$*"\n' "${name^^}" >"$MOCK_BIN/$name"
      chmod +x "$MOCK_BIN/$name"
      PATH="$MOCK_BIN:$PATH"
    }

    cleanup_mock() {
      rm -rf "$MOCK_BIN"
    }

    setup_mock_cli_sleep() {
      local name="$1"
      local secs="${2:-10}"
      MOCK_BIN=$(make_spec_tmpdir)
      printf '#!/usr/bin/env bash\nsleep %s\n' "$secs" >"$MOCK_BIN/$name"
      chmod +x "$MOCK_BIN/$name"
      PATH="$MOCK_BIN:$PATH"
    }

    # setup_mock_cli_silent - place a CLI that exits 0 and writes nothing to stdout.
    # Reproduces how codex-cli 0.157 refuses to start: exit 0 with empty stdout
    setup_mock_cli_silent() {
      local name="$1"
      MOCK_BIN=$(make_spec_tmpdir)
      printf '#!/usr/bin/env bash\nexit 0\n' >"$MOCK_BIN/$name"
      chmod +x "$MOCK_BIN/$name"
      PATH="$MOCK_BIN:$PATH"
    }

    # run_ai_with_empty_stdin - call run_ai with stdin fixed to 0 bytes (/dev/null)
    #
    # ShellSpec inherits the stdin of `When call` from the environment. A case whose
    # premise is an empty stdin must fix it here, or the premise depends on the environment.
    #
    # @arg $@  arguments passed to run_ai as is
    run_ai_with_empty_stdin() {
      run_ai "$@" </dev/null
    }

    setup_claude_mock() { setup_mock_cli "claude"; }
    setup_codex_mock() { setup_mock_cli "codex"; }
    setup_gemini_mock() { setup_mock_cli "gemini"; }
    setup_copilot_mock() { setup_mock_cli "copilot"; }
    setup_opencode_mock() { setup_mock_cli "opencode"; }
    setup_silent_codex_mock() { setup_mock_cli_silent "codex"; }
    setup_timeout_mock() { setup_mock_cli_sleep "claude" 10; }

    Describe "Given: a model not supported by copilot"
      Before 'setup_copilot_mock'
      After 'cleanup_mock'

      Describe "When: run_ai is called"
        It "Then: [Error] T-LIB-RAI-01: a model not supported by copilot returns exit 1 and 'unsupported model'"
          When call run_ai "copilot/unknown-model"
          The status should equal 1
          The output should equal ""
          The error should include "unsupported model"
        End

        It "Then: [Error] T-LIB-RAI-03: github-copilot/unknown-model returns exit 1 and 'unsupported model'"
          When call run_ai "github-copilot/unknown-model"
          The status should equal 1
          The output should equal ""
          The error should include "unsupported model"
        End
      End
    End

    Describe "Given: a claude CLI mock and claude model names"
      Before 'setup_claude_mock'
      After 'cleanup_mock'

      Describe "When: run_ai is called"
        It "Then: [Normal] T-LIB-RAI-04: claude-3-opus passes --model claude-3-opus to the claude command"
          When call run_ai_piped "claude-3-opus"
          The status should equal 0
          The output should include "MOCK_CLAUDE:"
          The output should include "--model"
          The output should include "claude-3-opus"
        End

        It "Then: [Normal] T-LIB-RAI-05: the sonnet alias passes --model sonnet"
          When call run_ai_piped "sonnet"
          The status should equal 0
          The output should include "MOCK_CLAUDE:"
          The output should include "--model"
          The output should include "sonnet"
        End

        It "Then: [Normal] T-LIB-RAI-06: the opus alias passes --model opus"
          When call run_ai_piped "opus"
          The status should equal 0
          The output should include "MOCK_CLAUDE:"
          The output should include "--model"
          The output should include "opus"
        End

        It "Then: [Normal] T-LIB-RAI-07: the haiku alias passes --model haiku"
          When call run_ai_piped "haiku"
          The status should equal 0
          The output should include "MOCK_CLAUDE:"
          The output should include "--model"
          The output should include "haiku"
        End

        It "Then: [Normal] T-LIB-RAI-08: the opusplan alias passes --model opusplan without --thinking"
          When call run_ai_piped "opusplan"
          The status should equal 0
          The output should include "MOCK_CLAUDE:"
          The output should include "--model opusplan"
          The output should not include "--thinking"
        End

        It "Then: [Normal] T-LIB-RAI-09: sonnet-1m passes --model sonnet[1m] without --context-window"
          When call run_ai_piped "sonnet-1m"
          The status should equal 0
          The output should include "MOCK_CLAUDE:"
          The output should include "--model sonnet[1m]"
          The output should not include "--context-window"
          The output should not include "1000000"
        End

        It "Then: [Normal] T-LIB-RAI-10: the full model name claude-sonnet-4-6 is passed as is"
          When call run_ai_piped "claude-sonnet-4-6"
          The status should equal 0
          The output should include "MOCK_CLAUDE:"
          The output should include "--model"
          The output should include "claude-sonnet-4-6"
        End

        It "Then: [Normal] T-LIB-RAI-11: the default model passes only -p, without --model"
          When call run_ai_piped "default"
          The status should equal 0
          The output should include "MOCK_CLAUDE:"
          The output should include "-p"
          The output should not include "--model"
        End

        It "Then: [Normal] T-LIB-RAI-26: anthropic/claude-sonnet-4-6 passes the model without the prefix"
          When call run_ai_piped "anthropic/claude-sonnet-4-6"
          The status should equal 0
          The output should include "--model claude-sonnet-4-6"
          The output should not include "anthropic/"
        End
      End
    End

    Describe "Given: a codex CLI mock and openai model names"
      Before 'setup_codex_mock'
      After 'cleanup_mock'

      Describe "When: run_ai is called"
        It "Then: [Normal] T-LIB-RAI-12: openai/gpt-4o passes codex exec --model without the prefix"
          When call run_ai_piped "openai/gpt-4o"
          The status should equal 0
          The output should include "MOCK_CODEX:"
          The output should include "exec"
          The output should include "--model gpt-4o"
          The output should not include "openai/"
        End

        It "Then: [Normal] T-LIB-RAI-28: gpt-4o without a prefix is passed to codex --model as is"
          When call run_ai_piped "gpt-4o"
          The status should equal 0
          The output should include "MOCK_CODEX:"
          The output should include "--model gpt-4o"
        End

        # codex exec refuses to start in a non-trusted cwd outside a git repository. run_ai does not cd,
        # so if --skip-git-repo-check does not reach argv, every call from outside a repository fails.
        # There are 2 isolation flags. --ignore-user-config stops the user-configured MCP servers from starting
        # (without it an MCP server grabs the caller cwd). -s read-only gives the CLI no write permission.
        # "-s" also matches as a substring of "--skip-git-repo-check",
        # so flags that take a value are checked by their value (read-only / never)
        It "Then: [Normal] T-LIB-RAI-24: codex receives --skip-git-repo-check / --ignore-user-config / -s read-only / --color never"
          When call run_ai_piped "openai/gpt-4o"
          The status should equal 0
          The output should include "MOCK_CODEX:"
          The output should include "--skip-git-repo-check"
          The output should include "--ignore-user-config"
          The output should include "read-only"
          The output should include "--color"
          The output should include "never"
        End
      End
    End

    Describe "Given: a gemini CLI mock and google model names"
      Before 'setup_gemini_mock'
      After 'cleanup_mock'

      Describe "When: run_ai is called"
        It "Then: [Normal] T-LIB-RAI-13: google/gemini-2.0 passes gemini --model without the prefix"
          When call run_ai_piped "google/gemini-2.0"
          The status should equal 0
          The output should include "MOCK_GEMINI:"
          The output should include "--model gemini-2.0"
          The output should not include "google/"
        End

        It "Then: [Normal] T-LIB-RAI-14: googleai/gemini-3 passes gemini --model without the prefix"
          When call run_ai_piped "googleai/gemini-3"
          The status should equal 0
          The output should include "MOCK_GEMINI:"
          The output should include "--model gemini-3"
          The output should not include "googleai/"
        End

        It "Then: [Normal] T-LIB-RAI-15: gemini-2.5-pro passes gemini --model"
          When call run_ai_piped "gemini-2.5-pro"
          The status should equal 0
          The output should include "MOCK_GEMINI:"
          The output should include "--model"
          The output should include "gemini-2.5-pro"
        End
      End
    End

    Describe "Given: a copilot CLI mock and github model names"
      Before 'setup_copilot_mock'
      After 'cleanup_mock'

      Describe "When: run_ai is called"
        It "Then: [Normal] T-LIB-RAI-16: github/gpt-4.1 passes copilot --model gpt-4.1"
          When call run_ai_piped "github/gpt-4.1"
          The status should equal 0
          The output should include "MOCK_COPILOT:"
          The output should include "--model"
          The output should include "gpt-4.1"
        End

        It "Then: [Normal] T-LIB-RAI-17: github-copilot/gpt-4o strips the prefix and passes --model gpt-4o"
          When call run_ai_piped "github-copilot/gpt-4o"
          The status should equal 0
          The output should include "MOCK_COPILOT:"
          The output should include "--model"
          The output should include "gpt-4o"
          The output should not include "github-copilot"
        End

        It "Then: [Normal] T-LIB-RAI-18: github-copilot/gemini-2.0 strips the prefix and passes --model gemini-2.0"
          When call run_ai_piped "github-copilot/gemini-2.0"
          The status should equal 0
          The output should include "MOCK_COPILOT:"
          The output should include "--model"
          The output should include "gemini-2.0"
          The output should not include "github-copilot"
        End
      End
    End

    Describe "Given: an opencode CLI mock and opencode model names"
      Before 'setup_opencode_mock'
      After 'cleanup_mock'

      Describe "When: run_ai is called"
        It "Then: [Normal] T-LIB-RAI-19: opencode/gpt-5 passes opencode run --model"
          When call run_ai_piped "opencode/gpt-5"
          The status should equal 0
          The output should include "MOCK_OPENCODE:"
          The output should include "run"
          The output should include "--model"
          The output should include "opencode/gpt-5"
        End
      End
    End

    Describe "Given: a provider prefix that does not match the model"
      Before 'setup_claude_mock'
      After 'cleanup_mock'

      Describe "When: run_ai is called"
        It "Then: [Error] T-LIB-RAI-27: anthropic/gpt-4o returns exit 1 without starting the CLI"
          When call run_ai_piped "anthropic/gpt-4o"
          The status should equal 1
          The output should equal ""
          The error should include "invalid model for anthropic: gpt-4o"
        End
      End
    End

    Describe "Given: runtime error conditions"
      Describe "When: timeout condition"
        Before 'setup_timeout_mock'
        After 'cleanup_mock'

        Describe "When: run_ai is called"
          It "Then: [Error] T-LIB-RAI-21: a timeout returns exit 124 and 'timeout'"
            When call run_ai_piped 'sonnet' 1
            The status should equal 124
            The output should equal ""
            The error should include "timeout"
          End
        End
      End

      Describe "When: stdin is empty (claude mock)"
        Before 'setup_claude_mock'
        After 'cleanup_mock'

        # Confirms the same behavior as the unit stdin guard, under a real mock CLI and a real timeout(1).
        # This layer catches the one gap where the guard only works with the unit mock setup.
        Describe "When: error cases"
          It "Then: [Error] T-LIB-RAI-22: empty stdin does not start the CLI and returns exit 3"
            When call run_ai_with_empty_stdin 'sonnet'
            The status should equal 3
            The error should include "empty prompt on stdin"
            # MOCK_CLAUDE: appears on stdout if the mock CLI was started
            The output should equal ""
          End
        End
      End

      Describe "When: edge case (claude mock)"
        Before 'setup_claude_mock'
        After 'cleanup_mock'

        Describe "When: run_ai is called"
          # 'invalid time interval' is a diagnostic printed by timeout(1) itself to stderr.
          # run_ai does not fold the CLI stderr into stdout, so the expectation goes on stderr
          # (T-LIB-RAI-21 already uses the same form for the timeout diagnostic).
          # The seconds value also reaches the timeout(1) wrapping the stdin read, so that diagnostic comes first.
          # If the read ends with a non-zero status other than the timeout (124), the exit code is 3.
          It "Then: [Edge] T-LIB-RAI-23: a non-numeric timeout returns 'invalid time interval'"
            When call run_ai_piped 'sonnet' 'notanumber'
            The status should equal 3
            The error should include "invalid time interval"
            The output should be blank
          End
        End
      End

      Describe "When: the CLI exits 0 with no output (codex mock)"
        Before 'setup_silent_codex_mock'
        After 'cleanup_mock'

        # codex-cli 0.157 reports a refusal to start (`Not inside a trusted directory ...`) as
        # exit 0 + empty stdout. If the CLI exit code passes through, the caller sees only
        # "succeeded with an empty response". This fixes that run_ai itself fails
        Describe "When: error cases"
          It "Then: [Error] T-LIB-RAI-25: an empty response returns exit 4 even on exit 0"
            When call run_ai_piped 'gpt-4o'
            The status should equal 4
            The output should equal ""
            The error should include "without a response"
          End
        End
      End
    End
  End
End
