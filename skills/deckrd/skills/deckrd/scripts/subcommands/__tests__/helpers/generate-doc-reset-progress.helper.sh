#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/helpers/generate-doc-reset-progress.helper.sh
# @(#) : helpers of the reset_tasks_progress specs
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# ============================================================================
# Internal helpers
# ============================================================================

# Constants

# _SESSION_JSON - session with an active module and no bdd_coder entry
readonly _SESSION_JSON='{ "active": "ns/mod", "ai_model": "sonnet", "lang": "en" }'

# Functions

# _temp_path - return an absolute path under the sandbox DECKRD_LOCAL_TEMP
#
# @arg $1 string path relative to DECKRD_LOCAL_TEMP
# @stdout absolute path
_temp_path() {
  printf '%s' "${DECKRD_LOCAL_TEMP}/$1"
}

# _seed_files - create files under the sandbox DECKRD_LOCAL_TEMP
#
# @arg $@ string paths relative to DECKRD_LOCAL_TEMP
_seed_files() {
  local _file
  for _file in "$@"; do
    mkdir -p "$(dirname "$(_temp_path "$_file")")"
    echo 'progress' > "$(_temp_path "$_file")"
  done
}

# _seed_session - write the session.json used by the next run
#
# @arg $1 string session body
_seed_session() {
  printf '%s\n' "$1" > "${DECKRD_LOCAL}/session.json"
}

# _seed_bdd_session - write a session.json with a bdd_coder entry
#
# Written with LF only (jq emits CRLF on Windows), so a test can compare the whole file content.
#
# @arg $1 string bdd_coder.tasklist (empty means null)
# @arg $2 string bdd_coder.checklist (empty means null)
_seed_bdd_session() {
  jq -n --arg tl "$1" --arg cl "$2" \
    "def nz: if . == \"\" then null else . end;
     $_SESSION_JSON + {bdd_coder: {tasklist: (\$tl | nz), checklist: (\$cl | nz), status: \"in-progress\"}}" \
    | tr -d "\r" > "${DECKRD_LOCAL}/session.json"
}

# _seed_recorded_tasklist - seed the T-01 task list of ns/mod and a session whose bdd_coder records it
_seed_recorded_tasklist() {
  _seed_files tasklist/ns/mod/T-01.tasklist.md
  _seed_bdd_session "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" ""
}

# _bdd_coder_session - return a session body of ns/mod with the given bdd_coder value
#
# @arg $1 string JSON text of bdd_coder (@T stands for DECKRD_LOCAL_TEMP)
# @stdout session body
_bdd_coder_session() {
  printf '{ "active": "ns/mod", "ai_model": "sonnet", "lang": "en", "bdd_coder": %s }' "${1//@T/$DECKRD_LOCAL_TEMP}"
}

# _seed_bdd_coder - seed the session of _bdd_coder_session and keep its body in _session
#
# @arg $1 string JSON text of bdd_coder (@T stands for DECKRD_LOCAL_TEMP)
# @set _session session body
_seed_bdd_coder() {
  _session="$(_bdd_coder_session "$1")"
  _seed_session "$_session"
}

# _session_keys - return the top-level keys of the session.json
#
# @stdout comma-separated sorted keys
_session_keys() {
  jq -r 'keys | join(",")' "${DECKRD_LOCAL}/session.json" | tr -d "\r"
}

# _session_custom - return the .custom value of the session.json
#
# @stdout compact JSON
_session_custom() {
  jq -c '.custom' "${DECKRD_LOCAL}/session.json" | tr -d "\r"
}

# _run_main_with - run main in a subprocess after evaluating code that replaces functions
#
# The fake AI CLIs are at the head of PATH, also when the code overrides run_ai.
# The AI answers "NEW CONTENT" unless AI_STUB_OUTPUT is set.
# Precondition: setup_deckrd_tmpdir and _seed_session have run.
#
# @arg $1 string bash code evaluated after sourcing (may be empty)
# @arg $@ string arguments of generate-doc.sh
# @return exit status of main
# @stderr stderr of main
_run_main_with() {
  local _overrides="$1" _stub_dir
  shift
  _stub_dir="$(_install_ai_cli_stubs)" || return

  # shellcheck disable=SC2016 # $1 / $2 are expanded on the subprocess side
  PROJECT_ROOT="$DECKRD_TMPDIR" \
    SESSION_FILE="${DECKRD_LOCAL}/session.json" \
    DECKRD_DOCS="$DECKRD_DOCS_DIR" \
    PATH="${_stub_dir}:${PATH}" \
    AI_STUB_OUTPUT="${AI_STUB_OUTPUT-NEW CONTENT}" \
    bash -c '. "$1"; eval "$2"; shift 2; main "$@"' \
    _ "${SUBCOMMANDS_DIR}/generate-doc.sh" "$_overrides" "$@" < /dev/null
}

# _run_main - run main in a subprocess with the real run_ai and the fake AI CLIs
#
# @arg $@ string arguments of generate-doc.sh
# @return exit status of main
# @stderr stderr of main
_run_main() {
  _run_main_with "" "$@"
}

# _run_function_with - call one function of generate-doc.sh in a subprocess after evaluating code
#
# The function is called as the left side of ||, so errexit is off inside it, as in main.
#
# @arg $1 string bash code evaluated after sourcing (may be empty)
# @arg $@ string function name and its arguments
# @return exit status of the function
# @stderr stderr of the function
_run_function_with() {
  # shellcheck disable=SC2016 # expanded on the subprocess side
  PROJECT_ROOT="$DECKRD_TMPDIR" \
    SESSION_FILE="${DECKRD_LOCAL}/session.json" \
    DECKRD_DOCS="$DECKRD_DOCS_DIR" \
    bash -c '. "$1"; eval "$2"; shift 2; "$@" || exit $?' \
    _ "${SUBCOMMANDS_DIR}/generate-doc.sh" "$@" < /dev/null
}

# _regenerate_tasks_with - regenerate tasks.md with --force after evaluating code that replaces functions
#
# @arg $1 string bash code evaluated after sourcing (may be empty)
# @return exit status of main
_regenerate_tasks_with() {
  _run_main_with "$1" @tasks "test" --output tasks/tasks.md --force
}

# _regenerate_tasks - regenerate tasks.md with --force through a successful AI run
#
# @return exit status of main
_regenerate_tasks() {
  _regenerate_tasks_with ""
}

# _regenerate_tasks_with_failing_ai - regenerate tasks.md with an AI that prints a partial result and fails
#
# @return exit status of main
_regenerate_tasks_with_failing_ai() {
  AI_STUB_OUTPUT=partial AI_STUB_STATUS=3 _regenerate_tasks
}

# _regenerate_tasks_with_empty_ai - regenerate tasks.md with a successful AI run that returns nothing
#
# The real run_ai turns an empty response into status 4, so this case overrides run_ai.
#
# @return exit status of main
_regenerate_tasks_with_empty_ai() {
  _regenerate_tasks_with 'run_ai() { cat >/dev/null; }'
}

# _regenerate_tasks_switching_session - regenerate tasks.md with an AI that replaces session.json
#
# config_init rejects an unusable .active before the run, so such a session reaches
# reset_tasks_progress only when it is written from inside the AI run.
#
# @arg $1 string session body seen by reset_tasks_progress
# @return exit status of main
_regenerate_tasks_switching_session() {
  # shellcheck disable=SC2016 # expanded on the subprocess side
  _NEXT_SESSION="$1" _regenerate_tasks_with \
    'run_ai() { cat >/dev/null; echo NEW; printf "%s\n" "$_NEXT_SESSION" >"$SESSION_FILE"; }'
}
