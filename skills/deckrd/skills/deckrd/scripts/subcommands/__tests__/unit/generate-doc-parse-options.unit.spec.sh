#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc-parse-options.unit.spec.sh
# @(#) : ShellSpec tests for parse_options and show_usage
#
# Unit test design:
#   - generate-doc.sh is sourced. main sits inside the trailing
#     [[ "${BASH_SOURCE[0]}" == "$0" ]] guard, so it does not start.
#     parse_options can be called as is after sourcing.
#   - Checks how arguments reach the config store and ARGS_REST, the parse errors,
#     the help exit and the usage text.
#   - For --verbose only the wiring to the verbose key is checked. Whether the dump is actually suppressed needs a subprocess run, so the functional spec covers it.
#   - Each case resets the store with config_init before calling parse_options
#     (schema defaults, or a session file written under SHELLSPEC_TMPBASE).
#     Without the reset, verbose=1 set by a previous case leaks into the next one,
#     and the default-value case passes only by accident.
#   - The default-value case and the flag case share one helper
#     and differ only in the arguments they forward. Splitting the oracle in two
#     would let one side be updated alone and silently drift apart.
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# cspell:words shellspec subcommands

# shellcheck disable=SC1090,SC1091,SC2287

# ============================================================================
# Test infrastructure
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# ============================================================================
# Code under test
# ============================================================================

# shellcheck source=../generate-doc.sh
. "${SUBCOMMANDS_DIR}/generate-doc.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _VERBOSE_ON - value the config verbose key takes when --verbose is given
readonly _VERBOSE_ON='1'

# _VERBOSE_OFF - schema default when --verbose is not given
readonly _VERBOSE_OFF='0'

# Functions

# _parse_and_read - reset the store to defaults, call parse_options, and read one key
#
# @arg $1 string config key to read
# @arg $@ string arguments forwarded as is to parse_options (optional)
# @stdout value of the key in config
# @return exit status of config_get
_parse_and_read() {
  local key="$1"
  shift
  config_init
  parse_options "$@"
  config_get "$key"
}

# _dump_config - print the config keys parse_options can write, one key=value per line
#
# @stdout doc_type, prompt_mode, context_input, ai_model, lang, output_file, force, verbose
_dump_config() {
  local key
  for key in doc_type prompt_mode context_input ai_model lang output_file force verbose; do
    printf '%s=%s\n' "$key" "$(config_get "$key")"
  done
}

# _parse_and_dump - reset the store to defaults, call parse_options, and dump the config
#
# @arg $@ string arguments forwarded as is to parse_options (optional)
# @stdout see _dump_config
_parse_and_dump() {
  config_init
  parse_options "$@"
  _dump_config
}

# _parse_with_session - load a session (ai_model=haiku, lang=ja), call parse_options, and dump
#
# Side effect: writes the session file under SHELLSPEC_TMPBASE.
#
# @arg $@ string arguments forwarded as is to parse_options
# @stdout see _dump_config
_parse_with_session() {
  local session_file="${SHELLSPEC_TMPBASE}/generate-doc-parse-options.session.json"
  printf '{"ai_model":"haiku","lang":"ja"}\n' > "$session_file"
  config_init "$session_file"
  parse_options "$@"
  _dump_config
}

# _parse_and_dump_rest - reset the store, call parse_options, and print ARGS_REST and context_input
#
# @arg $@ string arguments forwarded as is to parse_options
# @stdout one rest=[..] line per ARGS_REST element, then context_input=..
_parse_and_dump_rest() {
  config_init
  parse_options "$@"
  printf 'rest=[%s]\n' "${ARGS_REST[@]}"
  printf 'context_input=%s\n' "$(config_get "context_input")"
}

# ============================================================================
# Tests
# ============================================================================

# parse_options maps command-line options into the config store.
# The verbose flag only decides whether the settings dump is printed and touches no other key.
Describe "T-SUB-PO: generate-doc.sh parse_options"

  Describe "Given: a config store where parse_options is called without --verbose"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-PO-02: no arguments -> verbose stays at the schema default 0"
        When run _parse_and_read verbose
        The status should equal 0
        The output should equal "$_VERBOSE_OFF"
      End
    End
  End

  Describe "Given: a config store where parse_options is called with --verbose"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-PO-01: --verbose -> verbose becomes 1"
        When run _parse_and_read verbose --verbose
        The status should equal 0
        The output should equal "$_VERBOSE_ON"
      End
    End
  End

  # Positionals and options are mapped into the config store; only given options overwrite it.
  Describe "arguments of generate-doc.sh parse_options"

    Describe "Given: a config store at the schema defaults"
      Describe "When: every option and one context are given"
        It "Then: [Normal] T-SUB-PO-03: space and = forms are all reflected"
          When run _parse_and_dump @req ctx --ai-model opus --lang=ja --output a.md --force --verbose
          The status should equal 0
          The line 1 of output should equal 'doc_type=req'
          The line 2 of output should equal 'prompt_mode=1'
          The line 3 of output should equal 'context_input=ctx'
          The line 4 of output should equal 'ai_model=opus'
          The line 5 of output should equal 'lang=ja'
          The line 6 of output should equal 'output_file=a.md'
          The line 7 of output should equal 'force=1'
          The line 8 of output should equal 'verbose=1'
        End
      End
    End
  End

  Describe "session defaults in generate-doc.sh parse_options"

    Describe "Given: a config store loaded from a session with ai_model and lang"
      Describe "When: only the doc type is given"
        It "Then: [Normal] T-SUB-PO-04: session values survive and context stays empty"
          When run _parse_with_session @req
          The status should equal 0
          The line 3 of output should equal 'context_input='
          The line 4 of output should equal 'ai_model=haiku'
          The line 5 of output should equal 'lang=ja'
          The line 6 of output should equal 'output_file='
          The line 7 of output should equal 'force=0'
          The line 8 of output should equal 'verbose=0'
        End
      End
    End
  End

  Describe "doc type without @ in generate-doc.sh parse_options"

    Describe "When: edge case (no @ prefix)"
      It "Then: [Edge] T-SUB-PO-05: doc_type is kept and prompt_mode is 0"
        When run _parse_and_dump req
        The status should equal 0
        The line 1 of output should equal 'doc_type=req'
        The line 2 of output should equal 'prompt_mode=0'
      End
    End
  End

  Describe "multiple contexts of generate-doc.sh parse_options"

    Describe "When: normal case (two contexts)"
      It "Then: [Normal] T-SUB-PO-06: ARGS_REST keeps them in order and context_input is the first"
        When run _parse_and_dump_rest @req a 'b c'
        The status should equal 0
        The line 1 of output should equal 'rest=[a]'
        The line 2 of output should equal 'rest=[b c]'
        The line 3 of output should equal 'context_input=a'
      End
    End
  End

  # Parse errors and unknown models stop the script with exit 1.
  Describe "errors of generate-doc.sh parse_options"

    Describe "When: error case (value option without a value)"
      It "Then: [Error] T-SUB-PO-07: --ai-model without a value exits 1 with usage"
        When run _parse_and_dump @req --ai-model
        The status should equal 1
        The stderr should include 'Error: --ai-model requires a value'
        The output should include 'Usage: generate-doc.sh'
      End
    End

    Describe "When: error case (unknown option)"
      It "Then: [Error] T-SUB-PO-08: an unknown option exits 1 with usage"
        When run _parse_and_dump @req --bogus
        The status should equal 1
        The stderr should include 'Error: Unknown option: --bogus'
        The output should include 'Usage: generate-doc.sh'
      End
    End

    Describe "When: error case (unknown AI model)"
      It "Then: [Error] T-SUB-PO-09: validate_ai_model rejects the model and exits 1"
        When run _parse_and_dump @req --ai-model=foo
        The status should equal 1
        The stderr should include 'Error: unknown AI model: foo'
      End
    End
  End

  # An empty = value is an error, and help ends the script successfully.
  Describe "empty value and help of generate-doc.sh parse_options"

    Describe "When: edge case (empty = value)"
      It "Then: [Edge] T-SUB-PO-10: --lang= exits 1"
        When run _parse_and_dump @req --lang=
        The status should equal 1
        The stderr should include 'Error: --lang requires a value'
        The output should include 'Usage: generate-doc.sh'
      End
    End

    Describe "When: edge case (help)"
      It "Then: [Edge] T-SUB-PO-11: -h shows usage and exits 0"
        When run _parse_and_dump @req -h
        The status should equal 0
        The output should include 'Usage: generate-doc.sh'
        The output should not include 'doc_type='
      End
    End
  End
End

# The force flag decides whether an existing tasks output may be overwritten.
Describe "T-SUB-POF: force flag of generate-doc.sh parse_options"

  Describe "When: normal case"
    It "Then: [Normal] T-SUB-POF-01: no arguments -> force stays at the schema default 0"
      When run _parse_and_read force
      The status should equal 0
      The output should equal '0'
    End

    It "Then: [Normal] T-SUB-POF-02: --force -> force becomes 1"
      When run _parse_and_read force --force
      The status should equal 0
      The output should equal '1'
    End
  End
End

# Boundary values of positionals and option values.
Describe "T-SUB-POB: boundary values of generate-doc.sh parse_options"

  Describe "When: edge case (empty or bare @ doc type)"
    Parameters
      "01" ""  "0"
      "02" "@" "1"
    End

    It "Then: [Edge] T-SUB-POB-01-$1: '$2' -> doc_type is empty and prompt_mode is $3"
      When run _parse_and_dump "$2"
      The status should equal 0
      The line 1 of output should equal 'doc_type='
      The line 2 of output should equal "prompt_mode=$3"
    End
  End

  Describe "When: edge case (context with surrounding whitespace, or empty)"
    Parameters
      "01" "  padded  "
      "02" ""
    End

    It "Then: [Edge] T-SUB-POB-02-$1: context '$2' is kept unchanged"
      When run _parse_and_dump_rest @req "$2"
      The status should equal 0
      The line 1 of output should equal "rest=[$2]"
      The line 2 of output should equal "context_input=$2"
    End
  End

  Describe "When: error case (empty option value)"
    Parameters
      "01" "--ai-model" "--ai-model" ""
      "02" "--lang"     "--lang"     ""
      "03" "--output"   "--output="
    End

    It "Then: [Error] T-SUB-POB-03-$1: empty value of $2 -> exit 1 with usage"
      if [[ $# -eq 4 ]]; then
        When run _parse_and_dump @req "$3" "$4"
      else
        When run _parse_and_dump @req "$3"
      fi
      The status should equal 1
      The stderr should include "Error: $2 requires a value"
      The output should include 'Usage: generate-doc.sh'
    End
  End

  Describe "When: error case (AI model with surrounding whitespace)"
    Parameters
      "01" " opus"
      "02" "opus "
    End

    It "Then: [Error] T-SUB-POB-04-$1: --ai-model '$2' -> exit 1, unknown AI model"
      When run _parse_and_dump @req --ai-model "$2"
      The status should equal 1
      The stderr should include "Error: unknown AI model: $2"
    End
  End
End

# show_usage is the first help text a user reads.
# Examples are real working calls with @, and Document Types lists the canonical long names.
Describe "T-SUB-SU: generate-doc.sh show_usage"

  Describe "Given: the output of show_usage"
    Describe "When: normal case (example format)"
      It "Then: [Normal] T-SUB-SU-01: examples are written with @-prefixed doc types"
        When run show_usage
        The status should equal 0
        The output should include 'generate-doc.sh @requirements "user input" --lang ja'
        The output should include 'generate-doc.sh @specifications @docs/input.md --ai-model claude-sonnet-4-5 --lang en'
        The output should include 'echo "My requirements" | generate-doc.sh @requirements --lang ja'
      End
    End

    Describe "When: error case (removed option)"
      It "Then: [Error] T-SUB-SU-02: does not advertise the removed --model option"
        When run show_usage
        The output should not include '--model '
      End
    End

    Describe "When: edge case (Document Types coverage)"
      It "Then: [Edge] T-SUB-SU-03: Document Types lists rev"
        When run show_usage
        The output should match pattern '*
  rev *'
      End

      It "Then: [Edge] T-SUB-SU-04: Document Types lists decision-record"
        When run show_usage
        The output should match pattern '*
  decision-record *'
      End

      It "Then: [Edge] T-SUB-SU-05: states that the long names are canonical"
        When run show_usage
        The output should include 'canonical'
      End
    End

    Describe "When: normal case (universal-dictionary listing)"
      It "Then: [Normal] T-SUB-SU-06: Document Types lists universal-dictionary (alias: dict)"
        When run show_usage
        The status should equal 0
        The output should match pattern '*
  universal-dictionary *'
      End
    End

    Describe "When: error case (alias on its own line)"
      It "Then: [Error] T-SUB-SU-07: the alias dict is not a separate Document Types line"
        When run show_usage
        The output should not match pattern '*
  dict *'
      End
    End

    Describe "When: normal case (force option listing)"
      It "Then: [Normal] T-SUB-SU-08: Options lists --force"
        When run show_usage
        The status should equal 0
        The output should include '  --force '
      End
    End

    Describe "When: normal case (multiple contexts)"
      It "Then: [Normal] T-SUB-SU-09: Usage and Arguments announce [context...]"
        When run show_usage
        The status should equal 0
        The output should include 'Usage: generate-doc.sh @<type> [context...] [OPTIONS]'
        The output should match pattern '*
  [[]context...[]] *'
      End
    End

    Describe "When: normal case (glob contexts)"
      It "Then: [Normal] T-SUB-SU-10: Arguments explain the @ glob form with an example"
        When run show_usage
        The status should equal 0
        The output should include 'glob'
        The output should include '@specifications/specifications*.md'
      End

      It "Then: [Normal] T-SUB-SU-11: Arguments state that a glob skips .rev.md files"
        When run show_usage
        The status should equal 0
        The output should include '.rev.md'
      End
    End
  End
End
