#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/functional/generate-doc-main.functional.spec.sh
# @(#) : ShellSpec functional tests for main in generate-doc.sh
#
# Functional test design:
#   - main is called inside the [[ "${BASH_SOURCE[0]}" == "$0" ]] guard at the end of generate-doc.sh,
#     so it cannot be started by sourcing. Run it with bash as a subprocess.
#   - SESSION_FILE is passed to another process, so it goes into the environment through a command-prefix assignment.
#     That this works is itself under test and is not replaced by a static check.
#   - stdin comes from /dev/null. This keeps the `elif [[ ! -t 0 ]]` branch of main from
#     hanging on `config_set "context_input" "$(cat)"`.
#   - All write targets are confined to a tmpdir. DECKRD_DOCS also points at the tmpdir, so even if
#     session loading succeeds (when defective) and processing continues,
#     the repository's own docs/.deckrd is not polluted.
#   - The real AI CLI is never started. The fake CLIs of _install_ai_cli_stubs (../spec_helper.sh)
#     are put at the head of PATH and the real run_ai starts them. run_ai is overridden only for
#     an empty AI result (see _run_generate_doc_to_output).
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

# The code under test starts ${SUBCOMMANDS_DIR}/generate-doc.sh as a subprocess.
# main is inside the guard, so it is not loaded by source.

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _BROKEN_SESSION_JSON - broken session body that cannot be read as a JSON object (used by both cases)
readonly _BROKEN_SESSION_JSON='{ "active": "deckrd/subcommands"'

# _VALID_SESSION_JSON - valid session body that can be read as a JSON object.
# active is deckrd/subcommands, so deckrd_base points under DECKRD_DOCS_DIR (tmpdir)
readonly _VALID_SESSION_JSON='{ "active": "deckrd/subcommands", "ai_model": "sonnet", "lang": "en" }'

# _PROG_ONLY_SESSION_JSON - session body with prog only and no lang key (checks prog is not reused as LANG)

readonly _PROG_ONLY_SESSION_JSON='{ "active": "deckrd/subcommands", "ai_model": "sonnet", "prog": "typescript" }'

# _EMPTY_LANG_SESSION_JSON - session body with an empty lang (checks that an empty string falls back to the default as unset)
readonly _EMPTY_LANG_SESSION_JSON='{ "active": "deckrd/subcommands", "ai_model": "sonnet", "lang": "", "prog": "typescript" }'

# _CONFIG_DUMP_MARKER - mark showing that the settings dump ran.
# kv_init pushes every schema key, so config_all always prints this key
# regardless of bash hash order. Other stderr output (for example generate-doc.sh's
# `Output written to:`) does not contain this mark. Do not
# expect stderr to be empty. Only the presence of this mark is checked
readonly _CONFIG_DUMP_MARKER='prompt_mode='

# _OUTPUT_RELATIVE_PATH - DECKRD_BASE-relative path passed to --output (used by both cases)
readonly _OUTPUT_RELATIVE_PATH='requirements/requirements.md'

# _OUTPUT_FILE_NAME - file name searched for when counting outputs
readonly _OUTPUT_FILE_NAME='requirements.md'

# _TASKS_RELATIVE_PATH - DECKRD_BASE-relative --output path of the overwrite cases
readonly _TASKS_RELATIVE_PATH='tasks/tasks.md'

# _EXISTING_CONTENT - body of an output file that exists before the run
readonly _EXISTING_CONTENT='EXISTING CONTENT'

# _NEW_CONTENT - non-empty result returned by the fake AI CLI
readonly _NEW_CONTENT='NEW CONTENT'

# Functions

# _write_session - write session.json into the tmpdir and return its path
#
# The location is under DECKRD_LOCAL prepared by setup_deckrd_tmpdir.
# Both the broken and the valid session share this. Splitting the write into 2 places
# would let one be updated alone and silently drift apart.
#
# @arg $1 string file name (relative to DECKRD_LOCAL)
# @arg $2 string body of the session.json to write
# @return 0 always
# @stdout absolute path of the written session.json
_write_session() {
  local _name="$1"
  local _body="$2"

  local _path="${DECKRD_LOCAL}/${_name}"
  printf '%s
' "$_body" >"$_path"
  printf '%s' "$_path"
}

# _capture_file_path - return the path of the file where the fake AI CLI records the AI input
#
# The file exists only when the AI was run.
#
# @return 0 always
# @stdout absolute path of the capture file under DECKRD_TMPDIR
_capture_file_path() {
  printf '%s' "${DECKRD_TMPDIR}/ai-input.capture"
}

# _run_with_ai_stub - run a command with the fake AI CLIs at the head of PATH
#
# Precondition: setup_deckrd_tmpdir has run.
# Sets SESSION_FILE, DECKRD_DOCS (tmpdir) and AI_STUB_INPUT (_capture_file_path). stdin is inherited.
# The command is not run when the fake CLIs cannot be created.
#
# @arg $1 string absolute path of the session.json to inject
# @arg $@ string command and its arguments
# @return exit status of the command
_run_with_ai_stub() {
  local _session="$1" _stub_dir
  shift
  _stub_dir="$(_install_ai_cli_stubs)" || return

  SESSION_FILE="$_session" \
    DECKRD_DOCS="${DECKRD_DOCS_DIR}" \
    PATH="${_stub_dir}:${PATH}" \
    AI_STUB_INPUT="$(_capture_file_path)" \
    "$@"
}

# _run_generate_doc - start generate-doc.sh with the fake AI CLIs
#
# @arg $1 string absolute path of the session.json to inject
# @arg $@ string arguments passed to generate-doc.sh
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc() {
  local _session="$1"
  shift
  _run_with_ai_stub "$_session" bash "${SUBCOMMANDS_DIR}/generate-doc.sh" "$@"
}

# _run_generate_doc_with_session - inject the given session.json and start main
#
# Precondition: setup_deckrd_tmpdir has run (DECKRD_TMPDIR / DECKRD_LOCAL /
#       DECKRD_DOCS_DIR point at the tmpdir).
# Side effect: creates the fake AI CLIs in the tmpdir. A valid session also writes the generated result.
#
# The 2nd and later arguments are forwarded as is to generate-doc.sh. The broken-session case and the
# with / without --verbose cases share this one start path.
#
# @arg $1 string absolute path of the session.json to inject
# @arg $@ string extra arguments passed to generate-doc.sh (optional)
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_with_session() {
  local _session="$1"
  shift

  _run_generate_doc "$_session" @requirements "test" --output "$_OUTPUT_RELATIVE_PATH" "$@" </dev/null
}

# _run_generate_doc_with_broken_session - start main with a broken session.json
#
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_with_broken_session() {
  _run_generate_doc_with_session \
    "$(_write_session 'broken-session.json' "$_BROKEN_SESSION_JSON")"
}

# _run_generate_doc_with_valid_session - start main with a valid session.json
#
# @arg $@ string extra arguments passed to generate-doc.sh (optional)
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_with_valid_session() {
  _run_generate_doc_with_session \
    "$(_write_session 'valid-session.json' "$_VALID_SESSION_JSON")" "$@"
}

# _run_generate_doc_with_relative_root - start main with a relative PROJECT_ROOT in a sandbox project
#
# The project is ${DECKRD_TMPDIR}/proj. The directory variables set by the sandbox and the
# spec's bootstrap are removed so that every path is derived from PROJECT_ROOT.
# The AI CLIs are stubbed.
#
# @arg $1 string current directory, relative to DECKRD_TMPDIR
# @arg $2 string PROJECT_ROOT given to generate-doc.sh
# @return exit status of generate-doc.sh
# @stderr stderr of generate-doc.sh (names the written file)
_run_generate_doc_with_relative_root() {
  local _stub_dir _local="${DECKRD_TMPDIR}/proj/.local/deckrd"
  _stub_dir="$(_install_ai_cli_stubs)" || return
  mkdir -p "$_local"
  DECKRD_LOCAL="$_local" _write_session 'session.json' "$_VALID_SESSION_JSON" >/dev/null

  (cd "${DECKRD_TMPDIR}/$1" &&
    env -u DECKRD_DOCS -u DECKRD_DOCS_DIR -u DECKRD_LOCAL_DATA -u DECKRD_LOCAL_TEMP -u SESSION_FILE \
      PROJECT_ROOT="$2" PATH="${_stub_dir}:${PATH}" \
      bash "${SUBCOMMANDS_DIR}/generate-doc.sh" @requirements "test" \
      --output "$_OUTPUT_RELATIVE_PATH" </dev/null)
}

# _expect_written_message - build the stderr line naming the output written under the sandbox project
#
# @stdout expected "Output written to:" line
_expect_written_message() {
  printf '%s' "Output written to: ${DECKRD_TMPDIR}/proj/docs/.deckrd/deckrd/subcommands/${_OUTPUT_RELATIVE_PATH}"
}

# _count_files_named - count files with the given name under $DECKRD_DOCS_DIR
#
# Checking a fixed output path directly with -f would make the test pass
# "even though it is written" when the output location changes. Counting by name prevents that.
#
# @arg $1 string file name
# @return 0 always
# @stdout number of files found
_count_files_named() {
  local _name="$1"
  find "$DECKRD_DOCS_DIR" -type f -name "$_name" 2>/dev/null | wc -l | tr -d '[:space:]'
}

# _count_outputs_after_broken_session - number of outputs after starting main with a broken session.json
#
# The output and exit status of main are checked by T-SUB-MAINF-01, so they are discarded here.
#
# @return 0 always
# @stdout number of output files found under $DECKRD_DOCS_DIR
_count_outputs_after_broken_session() {
  _run_generate_doc_with_broken_session >/dev/null 2>&1 || true
  _count_files_named "$_OUTPUT_FILE_NAME"
}

# _run_generate_doc_with_type - start main with --verbose for the given doc type (with @)
#
# prompt_path appears in the settings dump (stderr), so which prompt was resolved can be seen.
#
# @arg $1 string doc type with @
# @arg $2 string context (default: test)
# @return exit status of generate-doc.sh
_run_generate_doc_with_type() {
  _run_generate_doc "$(_write_session 'type-session.json' "$_VALID_SESSION_JSON")" \
    "$1" "${2:-test}" --verbose </dev/null
}

# _run_generate_doc_capturing_ai_input - start main with the "test" context and capture the AI input
#
# @arg $1 string body of the session.json to write
# @arg $@ string extra arguments passed to generate-doc.sh (optional)
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_capturing_ai_input() {
  local _session
  _session="$(_write_session 'capture-session.json' "$1")"
  shift

  _run_generate_doc "$_session" @requirements "test" "$@" </dev/null
}

# _captured_rev_input - start @rev with the given contexts and return the whole AI input
#
# rev puts the standard template chosen by the TARGET line into the AI input. The whole text is taken
# so the template can be told apart by each template's own heading.
#
# @arg $@ string contexts passed to @rev
# @return 0 always
# @stdout captured AI input (empty if the start failed)
_captured_rev_input() {
  _run_generate_doc "$(_write_session 'rev-session.json' "$_VALID_SESSION_JSON")" \
    @rev "$@" </dev/null >/dev/null 2>&1 || true
  cat "$(_capture_file_path)" 2>/dev/null || true
}

# _rev_exit_status_and_stderr - start @rev with the given arguments and return the exit status and stderr
#
# @arg $@ string contexts and options passed to @rev
# @return 0 always
# @stdout "<status>|<stderr>"
_rev_exit_status_and_stderr() {
  local _session _err _status=0
  _session="$(_write_session 'rev-err-session.json' "$_VALID_SESSION_JSON")"

  _err="$(_run_generate_doc "$_session" @rev "$@" </dev/null 2>&1 >/dev/null)" || _status=$?
  printf '%s|%s' "$_status" "$_err"
}

# _captured_lang_lines - capture the AI input and return only its LANG: lines
#
# Picks only lines that are entirely "LANG: <value>". A partial match would let LANG: en
# also accept LANG: english. The start output is discarded (the result is checked through the capture file).
#
# @arg $1 string body of the session.json to write
# @arg $@ string extra arguments passed to generate-doc.sh (optional)
# @return 0 always
# @stdout lines of the captured AI input that start with "LANG: " (empty if none)
_captured_lang_lines() {
  _run_generate_doc_capturing_ai_input "$@" >/dev/null 2>&1 || true
  grep -x 'LANG: .*' "$(_capture_file_path)" 2>/dev/null || true
}

# _base_path - absolute path of a file under DECKRD_BASE of _VALID_SESSION_JSON
#
# @arg $1 string path relative to DECKRD_BASE
# @stdout absolute path
_base_path() {
  printf '%s' "${DECKRD_DOCS_DIR}/deckrd/subcommands/$1"
}

# _tasks_output_path - return the absolute path --output tasks/tasks.md resolves to
#
# @stdout path under the active module directory of _VALID_SESSION_JSON
_tasks_output_path() {
  _base_path "$_TASKS_RELATIVE_PATH"
}

# _seed_tasks_output - put an existing file at the tasks output path
#
# @return 0 on success
_seed_tasks_output() {
  mkdir -p "$(dirname "$(_tasks_output_path)")"
  echo "$_EXISTING_CONTENT" >"$(_tasks_output_path)"
}

# _run_generate_doc_to_output - start main with --output and an AI that returns a given result
#
# A non-empty result comes from the fake AI CLI through the real run_ai.
# The real run_ai turns an empty response into status 4, so an empty result (a successful AI run
# with nothing in it) needs a run_ai override. main is inside the guard, so the override path
# sources generate-doc.sh and calls main. The fake CLIs stay at the head of PATH there too.
#
# @arg $1 string doc type with @
# @arg $2 string result returned by the AI
# @arg $@ string extra arguments passed to generate-doc.sh (optional)
# @return exit status of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_to_output() {
  local _session _type="$1" _result="$2"
  shift 2
  _session="$(_write_session 'output-session.json' "$_VALID_SESSION_JSON")"
  local _args=("$_type" "test" --output "$_TASKS_RELATIVE_PATH" "$@")

  if [[ -n $_result ]]; then
    AI_STUB_OUTPUT="$_result" _run_generate_doc "$_session" "${_args[@]}" </dev/null
    return
  fi

  # shellcheck disable=SC2016 # expanded on the subprocess side
  _run_with_ai_stub "$_session" \
    bash -c '. "$1"; shift; run_ai() { cat >"$AI_STUB_INPUT"; }; main "$@"' \
    _ "${SUBCOMMANDS_DIR}/generate-doc.sh" "${_args[@]}" </dev/null
}

# _seed_context_file - put a context file under DECKRD_BASE of _VALID_SESSION_JSON
#
# @arg $1 string path relative to DECKRD_BASE
# @arg $2 string body of the file
# @return 0 on success
_seed_context_file() {
  local _path
  _path="$(_base_path "$1")"
  mkdir -p "$(dirname "$_path")"
  printf '%s\n' "$2" >"$_path"
}

# _run_main_capturing_ai_input - start main with exactly the given arguments, capturing the AI input
#
# Unlike _run_generate_doc_capturing_ai_input, no "test" context is added and stdin is inherited,
# so the caller decides every context and what stdin holds.
#
# @arg $@ string arguments passed to generate-doc.sh
# @return exit status of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_main_capturing_ai_input() {
  _run_generate_doc "$(_write_session 'context-session.json' "$_VALID_SESSION_JSON")" "$@"
}

# _captured_user_input_of - start main and print the AI input from the first USER INPUT line on
#
# USER INPUT is the last block of the AI input, so a second block would show up in the output.
#
# @arg $@ string arguments passed to generate-doc.sh
# @return exit status of generate-doc.sh
# @stdout the captured AI input from "===== USER INPUT =====" to the end
# @stderr stderr of generate-doc.sh
_captured_user_input_of() {
  _run_main_capturing_ai_input "$@" </dev/null >/dev/null || return
  _captured_user_input_block
}

# _captured_user_input_block - print the captured AI input from the first USER INPUT line on
#
# @stdout the block to the end of the input (empty if there is no USER INPUT block)
_captured_user_input_block() {
  sed -n '/^===== USER INPUT =====$/,$p' "$(_capture_file_path)"
}

# _captured_piped_input - pipe a text into main and print the USER INPUT block
#
# @arg $1 string text piped into stdin
# @arg $@ string arguments passed to generate-doc.sh
# @return exit status of generate-doc.sh
_captured_piped_input() {
  local _stdin_text="$1"
  shift
  printf '%s' "$_stdin_text" | _run_main_capturing_ai_input "$@" >/dev/null || return
  _captured_user_input_block
}

# _user_input_block - build the expected USER INPUT block
#
# @arg $@ string lines of the block body
# @stdout expected block
_user_input_block() {
  printf '%s\n' '===== USER INPUT =====' "$@" '===== END INPUT ====='
}

# _call_resolve_context_glob - call resolve_context_glob alone
#
# DECKRD_BASE is the directory _seed_context_file writes into.
# The call is followed by ||, as in the callers, so errexit is inactive inside the function.
#
# @arg $1 string glob relative to DECKRD_BASE
# @return exit status of resolve_context_glob
# @stdout stdout of resolve_context_glob
_call_resolve_context_glob() {
  # shellcheck disable=SC2016 # expanded on the subprocess side
  DECKRD_BASE="${DECKRD_DOCS_DIR}/deckrd/subcommands" \
    bash -c '. "$1"; resolve_context_glob "$2" || exit $?' \
    _ "${SUBCOMMANDS_DIR}/generate-doc.sh" "$1"
}

# _fail_cat_on - stub cat in subprocesses so that reading one file fails
#
# The exported function is inherited by the bash subprocesses. Every other call goes to the real cat,
# which main and the fake AI CLI also use.
#
# @arg $1 string path suffix of the file whose read fails
# @return 0 always
_fail_cat_on() {
  export FAIL_CAT_PATH="$1"
  cat() {
    [[ ${1:-} == */"$FAIL_CAT_PATH" ]] && return 1
    command cat "$@"
  }
  export -f cat
}

# _rev_context - build a rev context for one TARGET
#
# @arg $1 string TARGET value
# @stdout context text
_rev_context() {
  printf 'EXTRACTION CONTEXT: x\nTARGET: %s' "$1"
}

# _rev_blocked_result - expected "<status>|<stderr>" of a rev run rejected for an existing file
#
# @arg $1 string path of the existing file relative to DECKRD_BASE
# @stdout expected result of _rev_exit_status_and_stderr
_rev_blocked_result() {
  printf '1|Error: document already exists: %s (rev only creates missing documents)' "$(_base_path "$1")"
}

# _count_md_files - number of .md files under DECKRD_DOCS_DIR (nothing written keeps the seeded count)
#
# @stdout number of files
_count_md_files() {
  _count_files_named '*.md'
}

# _run_generate_doc_to_path - start @requirements with the given --output value
#
# @arg $1 string value of --output
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_to_path() {
  _run_generate_doc "$(_write_session 'path-session.json' "$_VALID_SESSION_JSON")" \
    @requirements "test" --output "$1" </dev/null
}

# _run_generate_doc_outside - start @requirements with DECKRD_BASE outside every default directory
#
# PROJECT_ROOT is a sibling of DECKRD_BASE, and the temp and config variables are unset,
# as the tmpdir may be under TEMP.
#
# @arg $1 string value of --output
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_outside() {
  (
    unset TEMP TMP XDG_CONFIG_HOME
    PROJECT_ROOT="${DECKRD_TMPDIR}/proj" _run_generate_doc_to_path "$1"
  )
}

# _run_generate_doc_with_environ - start @requirements with one environment variable naming a tmpdir path
#
# @arg $1 string name of the environment variable
# @arg $2 string its directory, relative to DECKRD_TMPDIR
# @return exit status of generate-doc.sh
# @stdout stdout of generate-doc.sh
# @stderr stderr of generate-doc.sh
_run_generate_doc_with_environ() {
  (
    export "$1=${DECKRD_TMPDIR}/$2"
    _run_generate_doc_to_path "$_OUTPUT_RELATIVE_PATH"
  )
}

# _run_with_docs_dir - run a command with DECKRD_DOCS_DIR naming a directory under DECKRD_TMPDIR
#
# DECKRD_BASE of the run is then <DECKRD_TMPDIR>/<dir>/deckrd/subcommands.
#
# @arg $1 string directory, relative to DECKRD_TMPDIR
# @arg $@ string command and its arguments
# @return exit status of the command
_run_with_docs_dir() {
  (
    DECKRD_DOCS_DIR="${DECKRD_TMPDIR}/$1"
    shift
    "$@"
  )
}

# _count_md_files_in_tmpdir - number of .md files anywhere under DECKRD_TMPDIR
#
# _count_md_files looks only under the default DECKRD_DOCS_DIR, so it misses an output
# of a _run_with_docs_dir run.
#
# @return 0 always
# @stdout number of files found
_count_md_files_in_tmpdir() {
  DECKRD_DOCS_DIR="$DECKRD_TMPDIR" _count_md_files
}

# ============================================================================
# Tests
# ============================================================================

Describe "T-SUB-MAINF: generate-doc.sh main"

  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "Given: a subprocess run with a broken session.json injected into SESSION_FILE"
    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-01: broken session.json -> non-zero exit, stderr has Error: config_init:"
        When run _run_generate_doc_with_broken_session
        The status should not equal 0
        The stderr should include 'Error: config_init:'
      End

      It "Then: [Error] T-SUB-MAINF-02: broken session.json -> writes no output under DECKRD_DOCS_DIR"
        When call _count_outputs_after_broken_session
        The output should equal "0"
      End
    End
  End

  Describe "Given: a subprocess run with a valid session.json injected into SESSION_FILE"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINF-03: without --verbose -> no settings dump on stderr"
        When run _run_generate_doc_with_valid_session
        The status should equal 0
        The stderr should not include "$_CONFIG_DUMP_MARKER"
      End

      It "Then: [Normal] T-SUB-MAINF-04: with --verbose -> settings dump on stderr"
        When run _run_generate_doc_with_valid_session --verbose
        The stderr should include "$_CONFIG_DUMP_MARKER"
      End
    End
  End

  Describe "Given: a subprocess run with no arguments"
    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-53: no doc type -> exit 1, required message on stderr and usage on stdout"
        When run _run_main_capturing_ai_input </dev/null
        The status should equal 1
        The stderr should equal 'Error: prompt or @keyword is required'
        The output should include 'Usage:'
      End
    End
  End

  Describe "Given: a subprocess run with an empty or bare @ doc type"
    Describe "When: edge case"
      Parameters
        "01" ""
        "02" "@"
      End

      It "Then: [Edge] T-SUB-MAINF-82-$1: '$2' -> exit 1, doc type is required and the AI is not run"
        When run _run_main_capturing_ai_input "$2" </dev/null
        The status should equal 1
        The stderr should equal 'Error: prompt or @keyword is required'
        The output should include 'Usage:'
        The path "$(_capture_file_path)" should not be exist
      End
    End
  End

  Describe "Given: a subprocess run with a doc type without @"
    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-54: requirements -> exit 1, no prompt file on stderr and the AI is not run"
        When run _run_main_capturing_ai_input requirements </dev/null
        The status should equal 1
        The stderr should equal 'Error: No prompt file resolved. Use @<type> to specify document type.'
        The path "$(_capture_file_path)" should not be exist
      End
    End
  End

  Describe "Given: a subprocess run with an @-prefixed doc type"
    Describe "When: normal case (alias / long name)"
      It "Then: [Normal] T-SUB-MAINF-05: @impl -> resolves implementation.prompt.md and exits 0"
        When run _run_generate_doc_with_type @impl
        The status should equal 0
        The output should equal 'STUB AI RESPONSE'
        The stderr should include 'implementation.prompt.md'
        The stderr should not include 'Prompt file not found'
      End

      It "Then: [Normal] T-SUB-MAINF-06: @rev -> resolves rev.prompt.md and exits 0"
        When run _run_generate_doc_with_type @rev 'TARGET: impl'
        The status should equal 0
        The output should equal 'STUB AI RESPONSE'
        The stderr should include 'rev.prompt.md'
      End
    End

    Describe "When: error case (unknown doc type)"
      It "Then: [Error] T-SUB-MAINF-07: @bogus -> exit 1, normalizer error on stderr and stdout is empty"
        When run _run_generate_doc_with_type @bogus
        The status should equal 1
        The stderr should include 'Error: unknown doc-type: bogus'
        The output should equal ''
      End
    End

    Describe "When: edge case (canonical long name)"
      It "Then: [Edge] T-SUB-MAINF-08: @decision-record -> resolves decision-record.prompt.md and exits 0"
        When run _run_generate_doc_with_type @decision-record
        The status should equal 0
        The output should equal 'STUB AI RESPONSE'
        The stderr should include 'decision-record.prompt.md'
      End
    End

    Describe "When: normal case (universal-dictionary)"
      It "Then: [Normal] T-SUB-MAINF-09: @universal-dictionary -> resolves universal-dictionary.prompt.md and exits 0"
        When run _run_generate_doc_with_type @universal-dictionary
        The status should equal 0
        The output should equal 'STUB AI RESPONSE'
        The stderr should include 'universal-dictionary.prompt.md'
      End
    End

    Describe "When: edge case (short alias)"
      It "Then: [Edge] T-SUB-MAINF-10: @dict -> resolves universal-dictionary.prompt.md and exits 0"
        When run _run_generate_doc_with_type @dict
        The status should equal 0
        The output should equal 'STUB AI RESPONSE'
        The stderr should include 'universal-dictionary.prompt.md'
      End
    End
  End

  Describe "Given: a subprocess run of @rev with context that has a TARGET line"
    Describe "When: normal case (standard template per TARGET)"
      It "Then: [Normal] T-SUB-MAINF-18: TARGET: req -> includes the requirements template (Functional Requirements)"
        When call _captured_rev_input $'EXTRACTION CONTEXT: x\nTARGET: req'
        The output should include '## 4. Functional Requirements'
        The output should not include '## 3. Behavioral Specification'
      End

      It "Then: [Normal] T-SUB-MAINF-19: TARGET: spec -> includes the specifications template (Behavioral Specification)"
        When call _captured_rev_input $'EXTRACTION CONTEXT: x\nTARGET: spec'
        The output should include '## 3. Behavioral Specification'
        The output should not include '## 4. Functional Requirements'
      End

      It "Then: [Normal] T-SUB-MAINF-20: TARGET: impl -> includes the implementation template (Implementation Plan)"
        When call _captured_rev_input $'EXTRACTION CONTEXT: x\nTARGET: impl'
        The output should include '## 2. Implementation Plan'
      End

      It "Then: [Normal] T-SUB-MAINF-21: TARGET: tasks -> includes the tasks template (Task Summary)"
        When call _captured_rev_input $'EXTRACTION CONTEXT: x\nTARGET: tasks'
        The output should include '## Task Summary'
        The output should not include '## 2. Implementation Plan'
      End

      It "Then: [Normal] T-SUB-MAINF-55: TARGET: requirements -> the long name includes the requirements template"
        When call _captured_rev_input $'EXTRACTION CONTEXT: x\nTARGET: requirements'
        The output should include '## 4. Functional Requirements'
      End
    End

    Describe "When: edge case (TARGET lines in later contexts)"
      It "Then: [Edge] T-SUB-MAINF-41: TARGET: req then TARGET: spec -> the first TARGET wins (requirements template)"
        When call _captured_rev_input 'EXTRACTION CONTEXT: x' 'TARGET: req' 'TARGET: spec'
        The output should include '## 4. Functional Requirements'
        The output should not include '## 3. Behavioral Specification'
      End
    End

    Describe "When: error case (no rev target)"
      It "Then: [Error] T-SUB-MAINF-22: no TARGET line -> exit 1, rev target is required and the AI is not run"
        When call _rev_exit_status_and_stderr 'EXTRACTION CONTEXT: x'
        The output should start with '1|'
        The output should include 'Error: rev target is required'
        The path "$(_capture_file_path)" should not be exist
      End

      It "Then: [Error] T-SUB-MAINF-56: empty TARGET value -> exit 1, rev target is required and the AI is not run"
        When call _rev_exit_status_and_stderr $'EXTRACTION CONTEXT: x\nTARGET:'
        The output should start with '1|'
        The output should include 'Error: rev target is required'
        The path "$(_capture_file_path)" should not be exist
      End

      It "Then: [Error] T-SUB-MAINF-57: no TARGET line with --output -> exit 1 and nothing is written"
        When call _rev_exit_status_and_stderr 'EXTRACTION CONTEXT: x' --output rev/out.md
        The output should start with '1|'
        The path "${DECKRD_DOCS_DIR}/deckrd/subcommands/rev/out.md" should not be exist
      End
    End

    Describe "When: edge case (blank TARGET value)"
      It "Then: [Edge] T-SUB-MAINF-58: whitespace-only TARGET value -> rev target is required, not unknown"
        When call _rev_exit_status_and_stderr $'EXTRACTION CONTEXT: x\nTARGET:   '
        The output should start with '1|'
        The output should include 'Error: rev target is required'
        The output should not include 'unknown rev target'
      End

      It "Then: [Edge] T-SUB-MAINF-59: empty first TARGET then TARGET: req -> the later TARGET is not used"
        When call _rev_exit_status_and_stderr 'EXTRACTION CONTEXT: x' 'TARGET:' 'TARGET: req'
        The output should start with '1|'
        The output should include 'Error: rev target is required'
        The path "$(_capture_file_path)" should not be exist
      End
    End

    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-23: TARGET: bogus -> exit 1 with Error: unknown rev target"
        When call _rev_exit_status_and_stderr $'EXTRACTION CONTEXT: x\nTARGET: bogus'
        The output should start with '1|'
        The output should include 'Error: unknown rev target: bogus'
      End
    End
  End

  Describe "Given: a subprocess run with a fake AI CLI that records the AI input"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINF-11: --lang omitted, session lang=en -> the LANG: line of the AI input is LANG: en"
        When call _captured_lang_lines "$_VALID_SESSION_JSON"
        The output should equal 'LANG: en'
      End

      It "Then: [Normal] T-SUB-MAINF-12: --lang ja, session lang=en -> LANG: ja overrides the session"
        When call _captured_lang_lines "$_VALID_SESSION_JSON" --lang ja
        The output should equal 'LANG: ja'
      End

      It "Then: [Normal] T-SUB-MAINF-13: --lang=ja, session lang=en -> LANG: ja overrides the session in the = form too"
        When call _captured_lang_lines "$_VALID_SESSION_JSON" --lang=ja
        The output should equal 'LANG: ja'
      End
    End

    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-14: --lang (no value) -> exit 1, error on stderr and the AI is not run"
        When run _run_generate_doc_capturing_ai_input "$_VALID_SESSION_JSON" --lang
        The status should equal 1
        The stderr should include 'Error: --lang requires a value'
        The output should include 'Usage: generate-doc.sh'
        The path "$(_capture_file_path)" should not be exist
      End
    End

    Describe "When: edge case"
      It "Then: [Edge] T-SUB-MAINF-15: no lang key in session (prog only) -> default LANG: system"
        When call _captured_lang_lines "$_PROG_ONLY_SESSION_JSON"
        The output should equal 'LANG: system'
      End

      It "Then: [Edge] T-SUB-MAINF-17: session lang is an empty string -> default LANG: system"
        When call _captured_lang_lines "$_EMPTY_LANG_SESSION_JSON"
        The output should equal 'LANG: system'
      End
    End
  End

  Describe "Given: a subprocess run with a relative PROJECT_ROOT"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINF-24: PROJECT_ROOT=proj from the parent directory -> writes under proj/docs/.deckrd once"
        When call _run_generate_doc_with_relative_root . proj
        The status should equal 0
        The stderr should equal "$(_expect_written_message)"
      End
    End

    Describe "When: edge case"
      It "Then: [Edge] T-SUB-MAINF-25: PROJECT_ROOT=. -> writes under the absolute project docs directory"
        When call _run_generate_doc_with_relative_root proj .
        The status should equal 0
        The stderr should equal "$(_expect_written_message)"
      End
    End
  End

  Describe "Given: a subprocess run with --output pointing at an existing file"
    Before "_seed_tasks_output"

    Describe "When: error case (tasks without --force)"
      It "Then: [Error] T-SUB-MAINF-26: @tasks -> exit 1, stderr names the file and --force"
        When run _run_generate_doc_to_output @tasks "$_NEW_CONTENT"
        The status should equal 1
        The stderr should include "$(_tasks_output_path)"
        The stderr should include 'use --force'
      End
    End

    Describe "When: error case (nothing is touched)"
      It "Then: [Error] T-SUB-MAINF-27: @tasks -> the AI is not run and the file is unchanged"
        When run _run_generate_doc_to_output @tasks "$_NEW_CONTENT"
        The status should equal 1
        The stderr should be present
        The path "$(_capture_file_path)" should not be exist
        The contents of file "$(_tasks_output_path)" should equal "$_EXISTING_CONTENT"
      End
    End

    Describe "When: normal case (other doc types)"
      It "Then: [Normal] T-SUB-MAINF-28: @requirements without --force -> overwrites the file"
        When run _run_generate_doc_to_output @requirements "$_NEW_CONTENT"
        The status should equal 0
        The stderr should include 'Output written to:'
        The contents of file "$(_tasks_output_path)" should equal "$_NEW_CONTENT"
      End
    End

    Describe "When: normal case (tasks with --force)"
      It "Then: [Normal] T-SUB-MAINF-29: @tasks --force -> overwrites the file"
        When run _run_generate_doc_to_output @tasks "$_NEW_CONTENT" --force
        The status should equal 0
        The stderr should include 'Output written to:'
        The contents of file "$(_tasks_output_path)" should equal "$_NEW_CONTENT"
      End
    End

    Describe "When: edge case (alias)"
      It "Then: [Edge] T-SUB-MAINF-30: @task without --force -> exit 1 and the file is unchanged"
        When run _run_generate_doc_to_output @task "$_NEW_CONTENT"
        The status should equal 1
        The stderr should include 'use --force'
        The contents of file "$(_tasks_output_path)" should equal "$_EXISTING_CONTENT"
      End
    End
  End

  Describe "Given: a subprocess run with --output pointing at a file that does not exist"
    Describe "When: normal case (with and without --force)"
      Parameters
        "01" "without --force" ""
        "02" "with --force" "--force"
      End

      It "Then: [Normal] T-SUB-MAINF-31-$1: @tasks $2 -> writes the file"
        When run _run_generate_doc_to_output @tasks "$_NEW_CONTENT" $3
        The status should equal 0
        The stderr should include 'Output written to:'
        The contents of file "$(_tasks_output_path)" should equal "$_NEW_CONTENT"
      End
    End

    Describe "When: error case (empty result)"
      It "Then: [Error] T-SUB-MAINF-32: @tasks, empty AI result -> exit 1 with a message and no file"
        When run _run_generate_doc_to_output @tasks ""
        The status should equal 1
        The stderr should include 'Error: AI returned an empty result'
        The path "$(_tasks_output_path)" should not be exist
      End
    End

    Describe "When: edge case (whitespace-only result)"
      It "Then: [Edge] T-SUB-MAINF-33: @tasks, whitespace-only AI result -> exit 1 with a message and no file"
        When run _run_generate_doc_to_output @tasks $' \t\n  \n'
        The status should equal 1
        The stderr should include 'Error: AI returned an empty result'
        The path "$(_tasks_output_path)" should not be exist
      End
    End

    Describe "When: edge case (empty result of other doc types)"
      It "Then: [Edge] T-SUB-MAINF-34: @requirements, empty AI result -> writes as before"
        When run _run_generate_doc_to_output @requirements ""
        The status should equal 0
        The stderr should include 'Output written to:'
        The path "$(_tasks_output_path)" should be exist
      End
    End
  End

  Describe "Given: a subprocess run with --force pointing at an existing file"
    Before "_seed_tasks_output"

    Describe "When: error case (empty result)"
      It "Then: [Error] T-SUB-MAINF-35: @tasks --force, empty AI result -> exit 1 and the file is unchanged"
        When run _run_generate_doc_to_output @tasks "" --force
        The status should equal 1
        The stderr should include 'Error: AI returned an empty result'
        The contents of file "$(_tasks_output_path)" should equal "$_EXISTING_CONTENT"
      End
    End
  End

  Describe "Given: a context file under DECKRD_BASE"
    Before "_seed_context_file notes/a.md 'FILE BODY'"

    Describe "When: normal case (several contexts)"
      It "Then: [Normal] T-SUB-MAINF-36: text + @file -> one USER INPUT block, only the file part labelled"
        When call _captured_user_input_of @requirements "test" "@notes/a.md"
        The status should equal 0
        The output should equal "$(_user_input_block 'test' '----- FILE: notes/a.md -----' 'FILE BODY')"
      End
    End

    Describe "When: normal case (a single @file)"
      It "Then: [Normal] T-SUB-MAINF-37: single @file -> file content only, no label"
        When call _captured_user_input_of @requirements "@notes/a.md"
        The status should equal 0
        The output should equal "$(_user_input_block 'FILE BODY')"
      End
    End
  End

  Describe "Given: a later @file context that does not exist"
    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-38: exit 1, stderr names the missing file and the AI is not run"
        When run _run_main_capturing_ai_input @requirements "test" "@notes/missing.md"
        The status should equal 1
        The stderr should include 'Context file not found'
        The path "$(_capture_file_path)" should not be exist
      End

      # _status_in_command_substitution - run main inside $(...) with errexit suppressed by ||
      _status_in_command_substitution() {
        # shellcheck disable=SC2016 # expanded on the subprocess side
        _run_with_ai_stub "$(_write_session 'subst-session.json' "$_VALID_SESSION_JSON")" \
          bash -c '. "$1"; shift; s=0; o=$(main "$@") || s=$?; echo "$s"' \
          _ "${SUBCOMMANDS_DIR}/generate-doc.sh" @requirements "@notes/missing.md" "test" </dev/null
      }

      It "Then: [Error] T-SUB-MAINF-39: main inside command substitution -> status 1 and the AI is not run"
        When run _status_in_command_substitution
        The output should equal '1'
        The stderr should include 'Context file not found'
        The path "$(_capture_file_path)" should not be exist
      End
    End
  End

  Describe "Given: no context argument and text on stdin"
    Describe "When: edge case"
      It "Then: [Edge] T-SUB-MAINF-40: stdin becomes the USER INPUT block"
        When call _captured_piped_input 'STDIN BODY' @requirements
        The status should equal 0
        The output should equal "$(_user_input_block 'STDIN BODY')"
      End

      It "Then: [Edge] T-SUB-MAINF-80: a single empty context -> stdin is read instead"
        When call _captured_piped_input 'STDIN BODY' @requirements ""
        The status should equal 0
        The output should equal "$(_user_input_block 'STDIN BODY')"
      End

      It "Then: [Edge] T-SUB-MAINF-81: empty stdin -> no USER INPUT block"
        When call _captured_piped_input '' @requirements
        The status should equal 0
        The output should equal ''
        The path "$(_capture_file_path)" should be exist
      End
    End
  End

  Describe "Given: a '-' context argument and text on stdin"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINF-76: '-' alone -> stdin becomes the USER INPUT block"
        When call _captured_piped_input 'STDIN BODY' @requirements -
        The status should equal 0
        The output should equal "$(_user_input_block 'STDIN BODY')"
      End
    End

    Describe "When: edge case (shell metacharacters in stdin)"
      # shellcheck disable=SC2016 # the text must stay literal
      _metachar_text='`echo EXPANDED` $(echo EXPANDED) $HOME'

      It "Then: [Edge] T-SUB-MAINF-77: backticks, \$(...) and \$VAR in stdin reach the AI input unexpanded"
        When call _captured_piped_input "$_metachar_text" @requirements -
        The status should equal 0
        The output should equal "$(_user_input_block "$_metachar_text")"
      End
    End

    Describe "When: normal case (with an @file context)"
      Before "_seed_context_file notes/a.md 'FILE BODY'"

      It "Then: [Normal] T-SUB-MAINF-78: @file then '-' -> argument order kept, only the file part labelled"
        When call _captured_piped_input 'STDIN BODY' @requirements "@notes/a.md" -
        The status should equal 0
        The output should equal "$(_user_input_block '----- FILE: notes/a.md -----' 'FILE BODY' 'STDIN BODY')"
      End
    End

    Describe "When: error case (two '-' arguments)"
      It "Then: [Error] T-SUB-MAINF-79: exit 1, stderr says stdin is given twice and the AI is not run"
        When run _run_main_capturing_ai_input @requirements - - </dev/null
        The status should equal 1
        The stderr should include "'-' (stdin) given twice"
        The path "$(_capture_file_path)" should not be exist
      End
    End
  End

  Describe "Given: two context files matching a glob under DECKRD_BASE"
    _seed_spec_files() {
      _seed_context_file specs/specifications-b.md 'BODY B'
      _seed_context_file specs/specifications-a.md 'BODY A'
    }
    Before "_seed_spec_files"

    # _spec_files_block - build the expected USER INPUT block of both spec files
    #
    # @arg $@ string lines that precede the files
    _spec_files_block() {
      _user_input_block "$@" \
        '----- FILE: specs/specifications-a.md -----' 'BODY A' \
        '----- FILE: specs/specifications-b.md -----' 'BODY B'
    }

    Describe "When: normal case (a glob as the only context)"
      It "Then: [Normal] T-SUB-MAINF-42: every match in sorted order, each after its FILE label"
        When call _captured_user_input_of @requirements "@specs/specifications*.md"
        The status should equal 0
        The output should equal "$(_spec_files_block)"
      End
    End

    Describe "When: normal case (text followed by a glob)"
      It "Then: [Normal] T-SUB-MAINF-43: text then each match, without a label for the pattern"
        When call _captured_user_input_of @requirements "test" "@specs/specifications*.md"
        The status should equal 0
        The output should equal "$(_spec_files_block 'test')"
      End
    End
  End

  Describe "Given: a glob that matches no file under DECKRD_BASE"
    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-44: exit 1, stderr says the context is not found and the AI is not run"
        When run _run_main_capturing_ai_input @requirements "@specs/missing*.md"
        The status should equal 1
        The stderr should include 'Context file not found'
        The path "$(_capture_file_path)" should not be exist
      End
    End
  End

  Describe "Given: a glob that matches a file and its .rev.md draft"
    _seed_spec_and_draft() {
      _seed_context_file specs/specifications.md 'BODY'
      _seed_context_file specs/specifications.rev.md 'DRAFT'
    }
    Before "_seed_spec_and_draft"

    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINF-47: the .rev.md match is skipped"
        When call _captured_user_input_of @requirements "@specs/specifications*.md"
        The status should equal 0
        The output should equal "$(_user_input_block '----- FILE: specs/specifications.md -----' 'BODY')"
      End
    End
  End

  Describe "Given: a glob that matches only .rev.md drafts"
    Before "_seed_context_file specs/specifications.rev.md 'DRAFT'"

    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-48: exit 1, stderr says the context is not found and the AI is not run"
        When run _run_main_capturing_ai_input @requirements "@specs/specifications*.md"
        The status should equal 1
        The stderr should include 'Context file not found'
        The path "$(_capture_file_path)" should not be exist
      End
    End
  End

  Describe "Given: a .rev.md file named without a glob"
    Before "_seed_context_file specs/specifications.rev.md 'DRAFT'"

    Describe "When: edge case"
      It "Then: [Edge] T-SUB-MAINF-49: the file content is read as is"
        When call _captured_user_input_of @requirements "@specs/specifications.rev.md"
        The status should equal 0
        The output should equal "$(_user_input_block 'DRAFT')"
      End
    End
  End

  Describe "Given: two readable glob matches with differing trailing newlines"
    _seed_uneven_spec_files() {
      local _dir="${DECKRD_DOCS_DIR}/deckrd/subcommands/specs"
      mkdir -p "$_dir"
      printf 'BODY A\n\n\n' >"${_dir}/specifications-a.md"
      printf 'BODY B' >"${_dir}/specifications-b.md"
    }
    Before "_seed_uneven_spec_files"

    Describe "When: normal case (resolve_context_glob called directly)"
      It "Then: [Normal] T-SUB-MAINF-50: each match after its FILE label, trailing newlines collapsed to one"
        When run _call_resolve_context_glob 'specs/specifications*.md'
        The status should equal 0
        The output should equal "$(printf '%s\n' \
          '----- FILE: specs/specifications-a.md -----' 'BODY A' \
          '----- FILE: specs/specifications-b.md -----' 'BODY B')"
      End
    End
  End

  Describe "Given: a glob whose only match cannot be read"
    Before "_seed_context_file specs/specifications.md 'BODY'"

    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-51: exit 1 and the AI is not run"
        BeforeRun "_fail_cat_on specs/specifications.md"
        When run _run_main_capturing_ai_input @requirements "@specs/specifications*.md"
        The status should equal 1
        The path "$(_capture_file_path)" should not be exist
      End
    End
  End

  Describe "Given: a glob whose first match cannot be read and a later one can"
    _seed_two_spec_files() {
      _seed_context_file specs/specifications-a.md 'BODY A'
      _seed_context_file specs/specifications-b.md 'BODY B'
    }
    Before "_seed_two_spec_files"

    Describe "When: edge case (resolve_context_glob called directly)"
      It "Then: [Edge] T-SUB-MAINF-52: status 1"
        BeforeRun "_fail_cat_on specs/specifications-a.md"
        When run _call_resolve_context_glob 'specs/specifications*.md'
        The status should equal 1
        The output should include '----- FILE: specs/specifications-a.md -----'
      End
    End
  End

  Describe "Given: a DECKRD_BASE with special characters in its path"
    # _captured_glob_input_under - seed one spec file under the given docs directory name and run a glob
    #
    # @arg $1 string docs directory name under DECKRD_TMPDIR
    _captured_glob_input_under() {
      DECKRD_DOCS_DIR="${DECKRD_TMPDIR}/$1"
      _seed_context_file specs/specifications-a.md 'BODY A'
      _captured_user_input_of @requirements "@specs/specifications*.md"
    }

    Describe "When: edge case (spaces)"
      It "Then: [Edge] T-SUB-MAINF-45: the glob still matches"
        When call _captured_glob_input_under 'docs with space'
        The status should equal 0
        The output should equal "$(_user_input_block '----- FILE: specs/specifications-a.md -----' 'BODY A')"
      End
    End

    Describe "When: edge case (glob metacharacters)"
      It "Then: [Edge] T-SUB-MAINF-46: the base is taken literally"
        When call _captured_glob_input_under 'docs[1]'
        The status should equal 0
        The output should equal "$(_user_input_block '----- FILE: specs/specifications-a.md -----' 'BODY A')"
      End
    End
  End

  Describe "Given: a DECKRD_BASE without the TARGET document of @rev"
    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINF-60: no document at all -> the AI is run and the output is written"
        When call _rev_exit_status_and_stderr "$(_rev_context impl)" --output implementation/implementation.md
        The output should start with '0|'
        The path "$(_capture_file_path)" should be exist
        The contents of file "${DECKRD_DOCS_DIR}/deckrd/subcommands/implementation/implementation.md" should equal 'STUB AI RESPONSE'
      End

      It "Then: [Normal] T-SUB-MAINF-61: only another TARGET's document exists -> the AI is run"
        _seed_context_file tasks/tasks.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context impl)"
        The output should start with '0|'
        The path "$(_capture_file_path)" should be exist
      End
    End
  End

  Describe "Given: an existing document of the @rev TARGET"
    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-62: TARGET: tasks without --output -> exit 1 naming tasks.md and the AI is not run"
        _seed_context_file tasks/tasks.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context tasks)"
        The output should equal "$(_rev_blocked_result tasks/tasks.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path tasks/tasks.md)" should equal 'OLD'
      End

      It "Then: [Error] T-SUB-MAINF-63: TARGET: impl -> exit 1 naming implementation.md and the AI is not run"
        _seed_context_file implementation/implementation.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context impl)"
        The output should equal "$(_rev_blocked_result implementation/implementation.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path implementation/implementation.md)" should equal 'OLD'
      End

      It "Then: [Error] T-SUB-MAINF-64: TARGET: spec with only a split file -> exit 1 naming it and the AI is not run"
        _seed_context_file specifications/specifications-auth.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context spec)"
        The output should equal "$(_rev_blocked_result specifications/specifications-auth.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path specifications/specifications-auth.md)" should equal 'OLD'
      End

      It "Then: [Error] T-SUB-MAINF-65: TARGET: req -> exit 1 naming requirements.md and the AI is not run"
        _seed_context_file requirements/requirements.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context req)"
        The output should equal "$(_rev_blocked_result requirements/requirements.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path requirements/requirements.md)" should equal 'OLD'
      End

      It "Then: [Error] T-SUB-MAINF-66: TARGET: implementation (long name) -> exit 1 naming implementation.md and the AI is not run"
        _seed_context_file implementation/implementation.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context implementation)"
        The output should equal "$(_rev_blocked_result implementation/implementation.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path implementation/implementation.md)" should equal 'OLD'
      End

      It "Then: [Error] T-SUB-MAINF-67: another new --output -> exit 1 naming the existing document and nothing is created"
        _seed_context_file specifications/specifications.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context spec)" --output specifications/specifications-new.md
        The output should equal "$(_rev_blocked_result specifications/specifications.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path specifications/specifications.md)" should equal 'OLD'
        The path "$(_base_path specifications/specifications-new.md)" should not be exist
      End

      It "Then: [Error] T-SUB-MAINF-68: --force does not overwrite -> exit 1 and the content stays"
        _seed_context_file tasks/tasks.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context tasks)" --output tasks/tasks.md --force
        The output should equal "$(_rev_blocked_result tasks/tasks.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path tasks/tasks.md)" should equal 'OLD'
      End

      # _rev_force_with_progress - forced @rev tasks while the active module has bdd-coder progress
      #
      # Prints the exit status, whether the task list remains, and whether session.json is unchanged.
      #
      # @stdout "<status>|<kept or deleted>|<unchanged or changed>"
      _rev_force_with_progress() {
        local _list="${DECKRD_LOCAL_TEMP}/tasklist/deckrd/subcommands/T-01.tasklist.md"
        local _session _before _status=0 _kept=deleted _same=changed
        mkdir -p "$(dirname "$_list")" && echo 'LIST' >"$_list"
        _session="$(_write_session 'progress-session.json' \
          "{ \"active\": \"deckrd/subcommands\", \"ai_model\": \"sonnet\", \"bdd_coder\": { \"tasklist\": \"${_list}\" } }")"
        _before="$(cat "$_session")"

        _run_generate_doc "$_session" @rev "$(_rev_context tasks)" --output tasks/tasks.md --force \
          </dev/null >/dev/null 2>&1 || _status=$?

        [[ ! -f $_list ]] || _kept=kept
        [[ "$(cat "$_session")" != "$_before" ]] || _same=unchanged
        printf '%s|%s|%s' "$_status" "$_kept" "$_same"
      }

      It "Then: [Error] T-SUB-MAINF-69: --force with bdd-coder progress -> exit 1, task list and session.json are untouched"
        _seed_context_file tasks/tasks.md 'OLD'
        When call _rev_force_with_progress
        The output should equal '1|kept|unchanged'
      End
    End
  End

  Describe "Given: an existing file at the --output path of @rev"
    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-70: --output outside the TARGET document exists -> exit 1 naming it and the content stays"
        _seed_context_file rev/out.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context impl)" --output rev/out.md
        The output should equal "$(_rev_blocked_result rev/out.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path rev/out.md)" should equal 'OLD'
      End

      It "Then: [Error] T-SUB-MAINF-71: --output names an existing .rev.md -> exit 1 naming it and the AI is not run"
        _seed_context_file implementation/implementation.rev.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context impl)" --output implementation/implementation.rev.md
        The output should equal "$(_rev_blocked_result implementation/implementation.rev.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path implementation/implementation.rev.md)" should equal 'OLD'
      End

      It "Then: [Error] T-SUB-MAINF-72: existing --output with --force -> exit 1 and the AI is not run"
        _seed_context_file rev/out.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context impl)" --output rev/out.md --force
        The output should equal "$(_rev_blocked_result rev/out.md)"
        The path "$(_capture_file_path)" should not be exist
        The result of function _count_md_files should equal 1
        The contents of file "$(_base_path rev/out.md)" should equal 'OLD'
      End
    End
  End

  Describe "Given: boundary conditions of the @rev existing-document check"
    Describe "When: edge case"
      It "Then: [Edge] T-SUB-MAINF-73: only a .rev.md draft exists -> the AI is run"
        _seed_context_file implementation/implementation.rev.md 'OLD'
        When call _rev_exit_status_and_stderr "$(_rev_context impl)"
        The output should start with '0|'
        The path "$(_capture_file_path)" should be exist
      End

      # _rev_status_with_spaced_docs - @rev impl with an existing document under a docs path with spaces
      #
      # @stdout result of _rev_exit_status_and_stderr
      _rev_status_with_spaced_docs() {
        DECKRD_DOCS_DIR="${DECKRD_TMPDIR}/my docs"
        _seed_context_file implementation/implementation.md 'OLD'
        _rev_exit_status_and_stderr "$(_rev_context impl)"
      }

      It "Then: [Edge] T-SUB-MAINF-74: DECKRD_BASE with spaces -> the existing document is still found"
        When call _rev_status_with_spaced_docs
        The output should start with '1|Error: document already exists: '
        The output should include 'my docs/deckrd/subcommands/implementation/implementation.md'
        The path "$(_capture_file_path)" should not be exist
        The contents of file "${DECKRD_TMPDIR}/my docs/deckrd/subcommands/implementation/implementation.md" should equal 'OLD'
      End
    End
  End

  Describe "Given: an existing document and a doc type other than rev"
    Before "_seed_context_file implementation/implementation.md 'OLD'"

    Describe "When: normal case"
      It "Then: [Normal] T-SUB-MAINF-75: @impl with --output on it -> overwrites the file"
        When run _run_main_capturing_ai_input @impl "test" --output implementation/implementation.md
        The status should equal 0
        The stderr should include 'Output written to:'
        The contents of file "${DECKRD_DOCS_DIR}/deckrd/subcommands/implementation/implementation.md" should equal 'STUB AI RESPONSE'
      End
    End
  End

  Describe "Given: an AI CLI that fails"
    # _run_with_failing_ai - start main with a fake AI CLI that answers and exits as given
    #
    # @arg $1 int exit status of the fake CLI
    # @arg $2 string response of the fake CLI
    # @return exit status of generate-doc.sh
    _run_with_failing_ai() {
      AI_STUB_STATUS="$1" AI_STUB_OUTPUT="$2" _run_generate_doc_with_valid_session
    }

    Describe "When: error case (run_ai status)"
      # $2: CLI status, $3: CLI response, $4: expected status of generate-doc.sh
      Parameters
        "01" 2 'partial' 2
        "02" 3 'partial' 3
        "03" 0 ''        4
      End

      It "Then: [Error] T-SUB-MAINF-83-$1: CLI status $2 -> exit $4 and nothing is written"
        When run _run_with_failing_ai "$2" "$3"
        The status should equal "$4"
        The stderr should not include 'Output written to:'
      End
    End

    Describe "When: edge case (timeout status)"
      It "Then: [Edge] T-SUB-MAINF-84: AI timeout -> exit 124 and nothing is written"
        When run _run_with_failing_ai 124 'partial'
        The status should equal 124
        The stderr should include 'timeout'
        The stderr should not include 'Output written to:'
      End
    End
  End

  Describe "Given: a subprocess run with --output resolved against DECKRD_BASE"
    Describe "When: normal case (under DECKRD_BASE)"
      Parameters
        "01" "relative path with .." "requirements/../requirements/requirements.md" "$_OUTPUT_RELATIVE_PATH"
        "02" "absolute path" "<base>/requirements/abs.md" "requirements/abs.md"
      End

      It "Then: [Normal] T-SUB-MAINF-85-$1: $2 -> writes and reports the resolved path"
        # <base> is replaced here: the sandbox does not exist yet when Parameters is read
        When run _run_generate_doc_to_path "${3/<base>/$(_base_path '')}"
        The status should equal 0
        The stderr should equal "Output written to: $(_base_path "$4")"
        The contents of file "$(_base_path "$4")" should equal 'STUB AI RESPONSE'
      End
    End

    Describe "When: normal case (inside the allowed range)"
      It "Then: [Normal] T-SUB-MAINF-94: a name of allow-listed characters -> writes under DECKRD_BASE"
        When run _run_generate_doc_to_path "my-docs/a_b(1).md"
        The status should equal 0
        The stderr should equal "Output written to: $(_base_path 'my-docs/a_b(1).md')"
        The contents of file "$(_base_path 'my-docs/a_b(1).md')" should equal 'STUB AI RESPONSE'
      End

      It "Then: [Normal] T-SUB-MAINF-96: DECKRD_BASE outside PROJECT_ROOT -> writes under DECKRD_BASE"
        When run _run_generate_doc_outside "$_OUTPUT_RELATIVE_PATH"
        The status should equal 0
        The stderr should equal "Output written to: $(_base_path "$_OUTPUT_RELATIVE_PATH")"
        The contents of file "$(_base_path "$_OUTPUT_RELATIVE_PATH")" should equal 'STUB AI RESPONSE'
      End

      It "Then: [Normal] T-SUB-MAINF-97: .. leaving DECKRD_BASE inside PROJECT_ROOT -> writes there"
        When run _run_generate_doc_to_path ../outside.md
        The status should equal 0
        The stderr should equal "Output written to: ${DECKRD_DOCS_DIR}/deckrd/outside.md"
        The contents of file "${DECKRD_DOCS_DIR}/deckrd/outside.md" should equal 'STUB AI RESPONSE'
      End
    End

    Describe "When: normal case (no --output)"
      It "Then: [Normal] T-SUB-MAINF-87: no --output -> stdout only and no file is written"
        When run _run_generate_doc_capturing_ai_input "$_VALID_SESSION_JSON"
        The status should equal 0
        The output should equal 'STUB AI RESPONSE'
        The stderr should equal ''
        The result of "_count_md_files()" should equal 0
      End
    End

    Describe "When: error case (outside the allowed range)"
      It "Then: [Error] T-SUB-MAINF-88: .. leaving the allowed range -> exit 1, names the path, writes nothing"
        When run _run_generate_doc_outside ../outside.md
        The status should equal 1
        The stderr should equal "Error: path not accessible: $(_base_path ../outside.md)"
        The path "$(_capture_file_path)" should not be exist
        The path "${DECKRD_DOCS_DIR}/deckrd/outside.md" should not be exist
      End

      It "Then: [Error] T-SUB-MAINF-89: absolute path outside the allowed range -> exit 1, names the path, writes nothing"
        When run _run_generate_doc_outside "${DECKRD_TMPDIR}/elsewhere/out.md"
        The status should equal 1
        The stderr should equal "Error: path not accessible: ${DECKRD_TMPDIR}/elsewhere/out.md"
        The path "$(_capture_file_path)" should not be exist
        The path "${DECKRD_TMPDIR}/elsewhere" should not be exist
        The result of "_count_md_files()" should equal 0
      End

      It "Then: [Error] T-SUB-MAINF-93: .. above the root -> exit 1, path not accessible and the AI is not run"
        When run _run_generate_doc_outside /../x.md
        The status should equal 1
        The stderr should equal 'Error: path not accessible: /../x.md'
        The path "$(_capture_file_path)" should not be exist
        The result of "_count_md_files()" should equal 0
      End

      Describe "Then: a name outside the allow-list is rejected"
        Parameters
          "01" "a Japanese name" "要件/定義.md"
          "02" "a name with spaces" "my docs/a b.md"
        End

        It "Then: [Error] T-SUB-MAINF-95-$1: $2 -> exit 1, path not accessible and nothing is written"
          When run _run_generate_doc_to_path "$3"
          The status should equal 1
          The stderr should equal "Error: path not accessible: $(_base_path "$3")"
          The path "$(_capture_file_path)" should not be exist
          The result of "_count_md_files()" should equal 0
        End
      End
    End

    Describe "When: error case (a space in an environment directory)"
      Parameters
        "01" HOME "ho me" HOME
        "02" PROJECT_ROOT "pro j" ProjectRoot
      End

      It "Then: [Error] T-SUB-MAINF-86-$1: $2 with a space -> exit 1, invalid environ: $4 and nothing is written"
        When run _run_generate_doc_with_environ "$2" "$3"
        The status should equal 1
        The stderr should equal "Error: invalid environ: $4"
        The path "$(_capture_file_path)" should not be exist
        The result of "_count_md_files()" should equal 0
      End
    End

    Describe "When: error case (DECKRD_BASE that cannot be converted)"
      Parameters
        "01" "a Japanese name" "日本語" _run_generate_doc_to_path "$_OUTPUT_RELATIVE_PATH"
        "02" "a name with spaces" "docs with space" _run_generate_doc_to_path "$_OUTPUT_RELATIVE_PATH"
        "03" "a name with unsupported symbols" "docs[1]" _run_generate_doc_to_path "$_OUTPUT_RELATIVE_PATH"
        "04" "outside every default directory" "日本語 docs" _run_generate_doc_outside "$_OUTPUT_RELATIVE_PATH"
        "05" "a Japanese name and an absolute --output in PROJECT_ROOT" "日本語" _run_generate_doc_outside "<tmp>/proj/out.md"
      End

      It "Then: [Error] T-SUB-MAINF-99-$1: $2 -> exit 1, invalid path: DECKRD_BASE and nothing is written"
        # <tmp> is replaced here: the sandbox does not exist yet when Parameters is read
        When run _run_with_docs_dir "$3" "$4" "${5/<tmp>/$DECKRD_TMPDIR}"
        The status should equal 1
        The stderr should equal "Error: invalid path: ${DECKRD_TMPDIR}/$3/deckrd/subcommands"
        The path "$(_capture_file_path)" should not be exist
        The result of "_count_md_files_in_tmpdir()" should equal 0
      End
    End

    Describe "When: edge case (DECKRD_BASE itself)"
      It "Then: [Edge] T-SUB-MAINF-90: . -> exit 1, DECKRD_BASE itself is rejected and the AI is not run"
        When run _run_generate_doc_to_path .
        The status should equal 1
        The stderr should equal 'Error: path not accessible: .'
        The path "$(_capture_file_path)" should not be exist
        The result of "_count_md_files()" should equal 0
      End
    End

    Describe "When: edge case (existing directory)"
      Before 'mkdir -p "$(_base_path requirements)"'

      It "Then: [Edge] T-SUB-MAINF-98: an existing directory -> exit 1, it is rejected and the AI is not run"
        When run _run_generate_doc_to_path requirements
        The status should equal 1
        The stderr should equal 'Error: path not accessible: requirements'
        The path "$(_capture_file_path)" should not be exist
        The result of "_count_md_files()" should equal 0
      End
    End
  End

  Describe "Given: an existing tasks.md named by its absolute path"
    Before "_seed_tasks_output"

    Describe "When: error case (tasks without --force)"
      It "Then: [Error] T-SUB-MAINF-91: @tasks -> exit 1, the file is unchanged and the AI is not run"
        When run _run_main_capturing_ai_input @tasks test --output "$(_tasks_output_path)" </dev/null
        The status should equal 1
        The stderr should equal "Error: output file already exists: $(_tasks_output_path) (use --force to overwrite)"
        The path "$(_capture_file_path)" should not be exist
        The contents of file "$(_tasks_output_path)" should equal "$_EXISTING_CONTENT"
      End
    End
  End

  Describe "Given: an existing rev output named by its absolute path"
    Before "_seed_context_file rev/out.md \"\$_EXISTING_CONTENT\""

    Describe "When: error case"
      It "Then: [Error] T-SUB-MAINF-92: @rev -> exit 1, the file is unchanged and the AI is not run"
        When call _rev_exit_status_and_stderr "$(_rev_context impl)" --output "$(_base_path rev/out.md)"
        The output should equal "$(_rev_blocked_result rev/out.md)"
        The path "$(_capture_file_path)" should not be exist
        The contents of file "$(_base_path rev/out.md)" should equal "$_EXISTING_CONTENT"
      End
    End
  End
End
