#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc-build-ai-input.unit.spec.sh
# @(#) : ShellSpec unit tests for build_ai_input in generate-doc.sh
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

Describe "T-SUB-BAI: generate-doc.sh build_ai_input"

  ##
  # @description Create the prompt and template files and point SESSION_FILE into the tmpdir
  setup_build_ai_input() {
    setup_deckrd_tmpdir
    printf '%s\n' "test prompt" > "${DECKRD_TMPDIR}/prompt.md"
    printf '%s\n' "test template" > "${DECKRD_TMPDIR}/template.md"
    SESSION_FILE="${DECKRD_TMPDIR}/session.json"
  }

  ##
  # @description Run build_ai_input with the tmpdir files, lang `en` and a context
  # @arg $1 string Context (default: ctx; an empty value is kept)
  run_build_ai_input() {
    build_ai_input "${DECKRD_TMPDIR}/prompt.md" "${DECKRD_TMPDIR}/template.md" en "${1-ctx}"
  }

  ##
  # @description Write the session file
  # @arg $1 string File content
  seed_session() {
    printf '%s\n' "$1" > "$SESSION_FILE"
  }

  Before "setup_build_ai_input"
  After "teardown_deckrd_tmpdir"

  Describe "Given: a session with an active module"
    Describe "When: build_ai_input is called"
      Before "seed_session '{\"active\":\"deckrd/args\"}'"

      It "Then: [Normal] T-SUB-BAI-01: a MODULE line follows the LANG line"
        When call run_build_ai_input
        The status should equal 0
        The output should include "$(printf 'LANG: en\nMODULE: deckrd/args')"
      End
    End
  End

  Describe "Given: no session file, or one that cannot be loaded"
    Describe "When: build_ai_input is called"
      Before "SESSION_FILE=\"\${DECKRD_TMPDIR}/missing.json\""

      It "Then: [Error] T-SUB-BAI-02: no MODULE line and nothing on stderr"
        When call run_build_ai_input
        The status should equal 0
        The stderr should equal ""
        The output should include "LANG: en"
        The output should not include "MODULE:"
      End
    End

    Describe "When: build_ai_input is called"
      Before "seed_session '{'"

      It "Then: [Error] T-SUB-BAI-07: no MODULE line and nothing on stderr"
        When run run_build_ai_input
        The status should equal 0
        The stderr should equal ""
        The output should include "LANG: en"
        The output should not include "MODULE:"
      End
    End

    Describe "When: build_ai_input is called"
      Before ": > \"\$SESSION_FILE\""

      It "Then: [Edge] T-SUB-BAI-08: empty session file gives no MODULE line and no message"
        When run run_build_ai_input
        The status should equal 0
        The stderr should equal ""
        The output should include "LANG: en"
        The output should not include "MODULE:"
      End
    End
  End

  Describe "Given: a session file without an active module"
    Describe "When: build_ai_input is called"
      Parameters
        "the .active key is missing"  '{"lang":"en"}'
        ".active is an empty string"  '{"active":""}'
        ".active is null"             '{"active":null}'
        "the file is a newline only"  ''
      End

      It "Then: [Edge] T-SUB-BAI-03: no MODULE line when $1"
        seed_session "$2"
        When call run_build_ai_input
        The status should equal 0
        The stderr should equal ""
        The output should include "LANG: en"
        The output should not include "MODULE:"
      End
    End
  End

  Describe "Given: an empty context"
    Describe "When: build_ai_input is called"
      It "Then: [Edge] T-SUB-BAI-04: no USER INPUT block"
        When call run_build_ai_input ""
        The status should equal 0
        The output should include "LANG: en"
        The output should not include "===== USER INPUT ====="
        The output should not include "===== END INPUT ====="
      End
    End
  End

  Describe "Given: a context with surrounding whitespace, or of whitespace only"
    Describe "When: build_ai_input is called"
      Parameters
        "01" "  padded  "
        "02" "   "
      End

      It "Then: [Edge] T-SUB-BAI-05-$1: the USER INPUT block holds '$2' unchanged"
        When call run_build_ai_input "$2"
        The status should equal 0
        The output should include "$(printf '===== USER INPUT =====\n%s\n===== END INPUT =====' "$2")"
      End
    End
  End

  Describe "Given: a session_load that puts another module in the buffer"
    Describe "When: build_ai_input is called"
      Before "seed_session '{\"active\":\"deckrd/args\"}'"

      It "Then: [Normal] T-SUB-BAI-06: MODULE comes from what session_load put in the buffer"
        session_load() { session_set "$2" active stub/mod; }
        When call run_build_ai_input
        The status should equal 0
        The output should include "$(printf 'LANG: en\nMODULE: stub/mod')"
      End
    End
  End
End
