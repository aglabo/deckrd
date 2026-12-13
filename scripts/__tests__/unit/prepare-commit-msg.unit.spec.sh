#!/usr/bin/env bash
# src: scripts/__tests__/unit/prepare-commit-msg.unit.spec.sh
# @(#) : BDD unit tests for prepare-commit-msg.sh - _parse_args
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# ============================================================================
# Target
# ============================================================================

# Sourcing skips the main block (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/prepare-commit-msg.sh"

# ============================================================================
# Test body
# ============================================================================

_setup_msg() {
  _DIR="$(mktemp -d)"
  _MSG="${_DIR}/msg"
}

_teardown_msg() {
  rm -rf "$_DIR"
}

# Runs has_existing_message against a file holding $1 (printf format)
_has_message() {
  # shellcheck disable=SC2059
  printf "$1" >"$_MSG"
  has_existing_message "$_MSG"
}

Describe "T-PCM-HM: has_existing_message"
  BeforeEach '_setup_msg'
  AfterEach '_teardown_msg'

  Describe "Given: a message file"
    Describe "When: it holds no message"
      Describe "Then: [T-03-01] - returns 1"
        Parameters
          "01" "empty file" ''
          "02" "blank lines" '\n\n'
          "03" "spaces and tabs" '  \t \n'
          "04" "CRLF blank lines" '\r\n\r\n'
          "05" "comments" '# a\n  # b\n'
        End

        It "[Edge] T-PCM-HM-01-$1: $2"
          When call _has_message "$3"
          The status should be failure
        End
      End
    End

    Describe "When: it holds a message"
      Describe "Then: [T-03-02] - returns 0"
        Parameters
          "01" "one line" 'fix: a\n'
          "02" "no trailing newline" 'fix: a'
          "03" "leading spaces" '   fix: a\n'
          "04" "after comments" '# c\nfix: a\n'
        End

        It "[Normal] T-PCM-HM-02-$1: $2"
          When call _has_message "$3"
          The status should be success
        End
      End
    End

    Describe "When: the file does not exist"
      Describe "Then: [T-03-03] - returns 1"
        It "[Error] T-PCM-HM-03: a missing file"
          When call has_existing_message "${_DIR}/none"
          The status should be failure
        End
      End
    End
  End
End

Describe "T-PCM-MC: get_model_command"
  # "|" after each element keeps the element boundaries visible
  _command_of() { get_model_command "$@" && printf '%s|' "${AI_COMMAND[@]}"; }

  _CODEX='codex|exec|-s|read-only|--color|never|--model|'
  _CLAUDE='claude|-p|--tools|Read,Grep,Glob|--strict-mcp-config|--mcp-config|{"mcpServers":{}}|--model|'

  Describe "Given: a supported model name"
    Describe "When: get_model_command is called"
      Describe "Then: [T-04-01] - builds the whole provider command"
        Parameters
          "01" "gpt-5" "${_CODEX}gpt-5|"
          "02" "o1-mini" "${_CODEX}o1-mini|"
          "03" "claude-x" "${_CLAUDE}claude-x|"
          "04" "haiku" "${_CLAUDE}haiku|"
          "05" "sonnet" "${_CLAUDE}sonnet|"
          "06" "opus" "${_CLAUDE}opus|"
          "07" "fable" "${_CLAUDE}fable|"
          "08" "copilot/gpt-5" "copilot|--model|gpt-5|"
          "09" "openai/gpt-5" "opencode|run|--model|openai/gpt-5|"
          "10" "" "${_CLAUDE}opus|"
        End

        It "[Normal] T-PCM-MC-01-$1: model '$2'"
          When call _command_of "$2"
          The status should be success
          The output should eq "$3"
        End
      End
    End
  End

  Describe "Given: an unsupported model name"
    Describe "When: get_model_command is called"
      Describe "Then: [T-04-02] - returns 1"
        Parameters
          "01" "unknown"
          "02" " opus"
          "03" "opus "
          "04" "OPUS"
        End

        It "[Error] T-PCM-MC-02-$1: rejects '$2'"
          When call get_model_command "$2"
          The status should be failure
          The stderr should eq "Error: Unsupported model: $2"
        End
      End
    End
  End
End

Describe "T-PCM-GC: generate_commit_message"
  make_context_block() { echo "context"; }
  # Stands in for the AI CLI: ignores the prompt and prints _REPLY
  claude() {
    cat >/dev/null
    printf '%s\n' "$_REPLY"
  }

  _generate_with() {
    _REPLY="$1"
    generate_commit_message
  }

  _NL=$'\n'

  Describe "Given: a reply in a supported format"
    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-01] - prints the message only"
        It "[Normal] T-PCM-GC-01: header and footer markers"
          When call _generate_with "note${_NL}=== commit header ===${_NL}fix: a${_NL}${_NL}body${_NL}=== commit footer ===${_NL}tail"
          The output should eq "fix: a${_NL}${_NL}body"
        End

        It "[Edge] T-PCM-GC-02: backtick-wrapped markers"
          When call _generate_with "\`=== commit header ===\`${_NL}fix: a${_NL}\`=== commit footer ===\`"
          The output should eq "fix: a"
        End

        It "[Normal] T-PCM-GC-03: a text code block"
          When call _generate_with "\`\`\`text${_NL}fix: a${_NL}\`\`\`"
          The output should eq "fix: a"
        End

        It "[Edge] T-PCM-GC-04: markers inside an echoed diff are skipped"
          When call _generate_with "=== commit header ===${_NL}old${_NL}=== commit footer ===${_NL}===== END DIFF =====${_NL}=== commit header ===${_NL}new${_NL}=== commit footer ==="
          The output should eq "new"
        End

        It "[Edge] T-PCM-GC-05: a test message argument is returned as it is"
          When call generate_commit_message "  fix: a  "
          The output should eq "  fix: a  "
        End

        It "[Normal] T-PCM-GC-11: a code block without a language tag"
          When call _generate_with "\`\`\`${_NL}fix: a${_NL}\`\`\`"
          The output should eq "fix: a"
        End

        It "[Edge] T-PCM-GC-12: text after the closing fence is ignored"
          When call _generate_with "\`\`\`text${_NL}fix: a${_NL}\`\`\`${_NL}tail"
          The output should eq "fix: a"
        End
      End
    End
  End

  Describe "Given: an AI command that records what it receives"
    BeforeEach '_setup_msg'
    AfterEach '_teardown_msg'

    claude() {
      cat >"${_DIR}/prompt"
      printf '%s\n' "$@" >"${_DIR}/args"
      printf '%s\n' "=== commit header ===" "fix: a" "=== commit footer ==="
    }

    # Generates a message with the model $1, then prints the recorded file $2
    _received() {
      AI_MODEL="$1"
      generate_commit_message >/dev/null && cat "${_DIR}/$2"
    }

    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-07] - passes the prompt and the model to the AI command"
        It "[Normal] T-PCM-GC-14: the prompt holds the agent template, then the context"
          When call _received sonnet prompt
          The line 1 of output should eq "$(head -n1 .claude/agents/commit-message-generator.md)"
          The output should end with "context"
        End

        It "[Normal] T-PCM-GC-15: the command ends with the selected model"
          When call _received sonnet args
          The output should end with "--model${_NL}sonnet"
        End
      End
    End
  End

  Describe "Given: a reply without a message"
    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-02] - returns 1"
        Parameters
          "01" "empty reply" ""
          "02" "no markers" "fix: a"
          "03" "nothing between markers" $'=== commit header ===\n=== commit footer ==='
        End

        It "[Error] T-PCM-GC-06-$1: $2"
          When call _generate_with "$3"
          The status should be failure
          The stderr should start with "Error: commit message not found"
        End
      End
    End
  End
  Describe "Given: a reply truncated before the footer"
    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-03] - returns 1 instead of a partial message"
        It "[Error] T-PCM-GC-07: a header without a footer"
          When call _generate_with "=== commit header ===${_NL}fix: a${_NL}${_NL}body"
          The status should be failure
          The stderr should start with "Error: commit message not found"
        End
      End
    End
  End

  Describe "Given: a reply truncated before the closing fence"
    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-05] - returns 1 instead of a partial message"
        It "[Error] T-PCM-GC-10: a code block without a closing fence"
          When call _generate_with "\`\`\`text${_NL}fix: a${_NL}${_NL}body"
          The status should be failure
          The stderr should start with "Error: commit message not found"
        End
      End
    End
  End

  Describe "Given: an AI command that fails after printing a message"
    claude() {
      cat >/dev/null
      printf '%s\n' "=== commit header ===" "fix: a" "=== commit footer ==="
      return 1
    }

    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-06] - returns 1 without a message"
        It "[Error] T-PCM-GC-13: a non-zero exit status"
          When call generate_commit_message
          The status should be failure
          The output should eq ""
        End
      End
    End
  End

  Describe "Given: a reply with CRLF line endings"
    # Git Bash grep/sed drop CR by default; keep it so the test can see it
    grep() { command grep -U "$@"; }
    sed() { command sed -b "$@"; }

    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-04] - prints the message without CR"
        It "[Edge] T-PCM-GC-08: CRLF header and footer markers"
          When call _generate_with $'=== commit header ===\r\nfix: a\r\n\r\nbody\r\n=== commit footer ===\r'
          The output should eq "fix: a${_NL}${_NL}body"
        End

        It "[Edge] T-PCM-GC-09: a CRLF text code block"
          When call _generate_with $'```text\r\nfix: a\r\n```\r'
          The output should eq "fix: a"
        End
      End
    End
  End
End

Describe "T-PCM-OC: output_commit_message"
  BeforeEach '_setup_msg'
  AfterEach '_teardown_msg'

  _write_and_cat() {
    OUTPUT_FILE="$_MSG"
    output_commit_message "$1" && cat "$_MSG"
  }

  Describe "Given: a message"
    Describe "When: output_commit_message is called"
      Describe "Then: [T-06-01] - writes it to the chosen destination"
        It "[Normal] T-PCM-OC-01: an empty OUTPUT_FILE prints to stdout"
          When call output_commit_message "fix: a"
          The output should eq "fix: a"
        End

        It "[Edge] T-PCM-OC-02: an existing file is replaced"
          echo "old" >"$_MSG"
          When call _write_and_cat "  fix: a"
          The output should eq "  fix: a"
          The stderr should eq "[OK] Commit message written to $_MSG"
        End
      End
    End
  End
End

Describe "T-PCM-DH: display_help"
  Describe "Given: the default settings"
    Describe "When: display_help is called"
      Describe "Then: [T-08-01] - names the model actually used by default"
        It "[Normal] T-PCM-DH-01: the --model line shows DEFAULT_AI_MODEL"
          When call display_help
          The output should include "AI model name (default: opus)"
        End
      End
    End
  End
End

Describe "T-PCM-MN: main block"
  BeforeEach '_setup_msg'
  AfterEach '_teardown_msg'

  _SCRIPT="${SHELLSPEC_PROJECT_ROOT}/scripts/prepare-commit-msg.sh"

  Describe "Given: the script is run as a command"
    Describe "When: no generation is needed"
      Describe "Then: [T-07-01] - exits 0 without calling the AI"
        It "[Normal] T-PCM-MN-01: -h shows the usage"
          When run command bash "$_SCRIPT" -h
          The status should be success
          The output should start with "Usage:"
        End

        It "[Normal] T-PCM-MN-02: an existing message is kept"
          echo "fix: a" >"$_MSG"
          When run command bash "$_SCRIPT" "$_MSG" message
          The status should be success
          The stderr should include "Skipping generation"
          The contents of file "$_MSG" should eq "fix: a"
        End
      End
    End
  End
End

# Sets OUTPUT_FILE / AI_MODEL from the command-line arguments
Describe "T-PCM-PA: _parse_args"
  Describe "Given: the script is sourced with default settings"
    Describe "When: _parse_args is called with arguments"
      Describe "Then: [T-01-01] - sets the configuration and returns 0"
        It "[Normal] T-PCM-PA-01: --output FILE sets OUTPUT_FILE"
          When call _parse_args --output msg.txt
          The status should be success
          The variable OUTPUT_FILE should eq "msg.txt"
        End

        It "[Normal] T-PCM-PA-02: -o FILE sets OUTPUT_FILE"
          When call _parse_args -o msg.txt
          The status should be success
          The variable OUTPUT_FILE should eq "msg.txt"
        End

        It "[Normal] T-PCM-PA-03: --model MODEL sets AI_MODEL"
          When call _parse_args --model claude-sonnet-4-5
          The status should be success
          The variable AI_MODEL should eq "claude-sonnet-4-5"
        End

        It "[Normal] T-PCM-PA-04: git hook message file argument sets OUTPUT_FILE"
          When call _parse_args .git/COMMIT_EDITMSG message
          The status should be success
          The variable OUTPUT_FILE should eq ".git/COMMIT_EDITMSG"
        End
      End

      Describe "Then: [T-01-02] - --output takes priority over the git hook argument"
        It "[Edge] T-PCM-PA-05: hook file and --output -> OUTPUT_FILE is the --output value"
          When call _parse_args .git/COMMIT_EDITMSG --output out.txt
          The status should be success
          The variable OUTPUT_FILE should eq "out.txt"
        End
      End

      Describe "Then: [T-02-01] - reports the parse error and returns 1"
        It "[Error] T-PCM-PA-06: unknown option -> Unknown option"
          When call _parse_args -x
          The status should be failure
          The stderr should eq "Error: Unknown option: -x"
        End
      End
    End
  End
End
