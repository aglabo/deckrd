#!/usr/bin/env bash
# generate-doc-reset-progress.functional.spec.sh - ShellSpec functional tests for reset_tasks_progress
#
# Functional test design:
#   - reset_tasks_progress is observed through main, run in a subprocess that sources generate-doc.sh.
#   - The real AI CLI is never started. The fake CLIs of _install_ai_cli_stubs (../spec_helper.sh)
#     are put at the head of PATH and the real run_ai starts them. run_ai is overridden only for
#     an empty AI result (T-SUB-RTP-08).
#   - PROJECT_ROOT, SESSION_FILE, DECKRD_DOCS and every DECKRD_LOCAL_* point at the tmpdir,
#     so the real .local is never touched.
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
    echo 'progress' >"$(_temp_path "$_file")"
  done
}

# _seed_session - write the session.json used by the next run
#
# @arg $1 string session body
_seed_session() {
  printf '%s\n' "$1" >"${DECKRD_LOCAL}/session.json"
}

# _seed_bdd_session - write a session.json with a bdd_coder entry
#
# @arg $1 string bdd_coder.tasklist (empty means null)
# @arg $2 string bdd_coder.checklist (empty means null)
_seed_bdd_session() {
  jq -n --arg tl "$1" --arg cl "$2" \
    "def nz: if . == \"\" then null else . end;
     $_SESSION_JSON + {bdd_coder: {tasklist: (\$tl | nz), checklist: (\$cl | nz), status: \"in-progress\"}}" \
    >"${DECKRD_LOCAL}/session.json"
}

# _session_keys - return the top-level keys of the session.json
#
# @stdout comma-separated sorted keys
_session_keys() {
  jq -r "keys | join(\",\")" "${DECKRD_LOCAL}/session.json" | tr -d "\r"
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
    _ "${SUBCOMMANDS_DIR}/generate-doc.sh" "$_overrides" "$@" </dev/null
}

# _run_main - run main in a subprocess with the real run_ai and the fake AI CLIs
#
# @arg $@ string arguments of generate-doc.sh
# @return exit status of main
# @stderr stderr of main
_run_main() {
  _run_main_with "" "$@"
}

# _regenerate_tasks - regenerate tasks.md with --force through a successful AI run
#
# @return exit status of main
_regenerate_tasks() {
  _run_main @tasks "test" --output tasks/tasks.md --force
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
  _run_main_with 'run_ai() { cat >/dev/null; }' @tasks "test" --output tasks/tasks.md --force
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
  _NEXT_SESSION="$1" _run_main_with \
    'run_ai() { cat >/dev/null; echo NEW; printf "%s\n" "$_NEXT_SESSION" >"$SESSION_FILE"; }' \
    @tasks "test" --output tasks/tasks.md --force
}

# ============================================================================
# Tests
# ============================================================================

# reset_tasks_progress discards the bdd-coder progress derived from the previous tasks.md.
Describe "T-SUB-RTP: generate-doc.sh reset_tasks_progress"
  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "Given: progress files of the active module"
    Before '_seed_session "$_SESSION_JSON"'

    Describe "When: normal case"
      Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

      It "Then: [Normal] T-SUB-RTP-01: @tasks --force -> deletes the T- task list"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should not be exist
      End
    End
  End

  Describe "Given: checklists of the active module"
    Before '_seed_session "$_SESSION_JSON"'
    Before "_seed_files checklist/ns/mod/T-01-02.checklist.md checklist/ns/mod/T-01-02.T-01.checklist.md"

    Describe "When: normal case"
      It "Then: [Normal] T-SUB-RTP-02: @tasks --force -> deletes T- checklists including Target checklists"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The path "$(_temp_path checklist/ns/mod/T-01-02.checklist.md)" should not be exist
        The path "$(_temp_path checklist/ns/mod/T-01-02.T-01.checklist.md)" should not be exist
      End
    End
  End

  Describe "Given: a task list and a checklist of the active module"
    Before '_seed_session "$_SESSION_JSON"'
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md checklist/ns/mod/T-01-02.checklist.md"

    Describe "When: normal case (report)"
      It "Then: [Normal] T-SUB-RTP-03: @tasks --force -> names each deleted file on stderr"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should include "Removed: $(_temp_path tasklist/ns/mod/T-01.tasklist.md)"
        The stderr should include "Removed: $(_temp_path checklist/ns/mod/T-01-02.checklist.md)"
      End
    End
  End

  Describe "Given: progress of the active module and a run that must not discard it"
    Before '_seed_session "$_SESSION_JSON"'
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: normal case (alias)"
      It "Then: [Normal] T-SUB-RTP-07: @task --force -> deletes the task list"
        When run _run_main @task "test" --output tasks/tasks.md --force
        The status should equal 0
        The stderr should be present
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should not be exist
      End
    End

    Describe "When: error case (empty AI result)"
      It "Then: [Error] T-SUB-RTP-08: empty AI result -> keeps the task list"
        When run _regenerate_tasks_with_empty_ai
        The status should equal 1
        The stderr should include "empty result"
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End

    Describe "When: error case (AI failure)"
      It "Then: [Error] T-SUB-RTP-09: failing AI -> keeps the task list"
        When run _regenerate_tasks_with_failing_ai
        The status should not equal 0
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End

    Describe "When: error case (write failure)"
      It "Then: [Error] T-SUB-RTP-10: --output names a directory -> keeps the task list"
        When run _run_main @tasks "test" --output . --force
        The status should not equal 0
        The stderr should be present
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End

    Describe "When: edge case (no --output)"
      It "Then: [Edge] T-SUB-RTP-06: @tasks --force without --output -> keeps the task list"
        When run _run_main @tasks "test" --force
        The status should equal 0
        The output should equal "NEW CONTENT"
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End

    Describe "When: edge case (other doc type)"
      It "Then: [Edge] T-SUB-RTP-05: @requirements --force -> keeps the task list"
        When run _run_main @requirements "test" --output requirements/requirements.md --force
        The status should equal 0
        The stderr should be present
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End

    Describe "When: edge case (no --force)"
      It "Then: [Edge] T-SUB-RTP-04: @tasks without --force -> keeps the task list"
        When run _run_main @tasks "test" --output tasks/tasks.md
        The status should equal 0
        The stderr should be present
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End
  End

  Describe "Given: files that are not T- progress of the active module"
    Before '_seed_session "$_SESSION_JSON"'
    Before "_seed_files tasklist/ns/mod/N-007.tasklist.md checklist/ns/mod/N-007-01.checklist.md tasklist/ns/mod/T-01.notes.md checklist/ns/mod/memo.checklist.md tasklist/ns/other/T-01.tasklist.md checklist/ns/mod/sub/T-01-01.checklist.md"
    Before "_seed_files tasklist/T-01.tasklist.md checklist/T-01-02.checklist.md checklist/ns/other/T-01-02.checklist.md"

    Describe "When: edge case (kept files)"
      Parameters
        "01" tasklist/ns/mod/N-007.tasklist.md
        "02" checklist/ns/mod/N-007-01.checklist.md
        "03" tasklist/ns/mod/T-01.notes.md
        "04" checklist/ns/mod/memo.checklist.md
        "05" tasklist/ns/other/T-01.tasklist.md
        "06" checklist/ns/mod/sub/T-01-01.checklist.md
        "07" tasklist/T-01.tasklist.md
        "08" checklist/T-01-02.checklist.md
        "09" checklist/ns/other/T-01-02.checklist.md
      End

      It "Then: [Edge] T-SUB-RTP-11-$1: @tasks --force -> keeps $2"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The path "$(_temp_path "$2")" should be exist
      End
    End
  End

  Describe "Given: a session whose bdd_coder points at a T- task list of the active module"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"
    Before '_seed_bdd_session "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" ""'

    Describe "When: normal case (session)"
      It "Then: [Normal] T-SUB-RTP-12: @tasks --force -> removes only the bdd_coder key"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,lang"
      End
    End
  End

  Describe "Given: a session whose bdd_coder is not progress of this module"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: edge case (other module)"
      It "Then: [Edge] T-SUB-RTP-15: bdd_coder of another module -> session is unchanged"
        _seed_bdd_session "$(_temp_path tasklist/ns/other/T-01.tasklist.md)" "$(_temp_path checklist/ns/other/T-01-02.checklist.md)"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,bdd_coder,lang"
      End
    End

    Describe "When: edge case (no bdd_coder)"
      It "Then: [Edge] T-SUB-RTP-16: session without bdd_coder -> session file is not rewritten"
        _seed_session "$_SESSION_JSON"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_SESSION_JSON"
      End
    End

    Describe "When: edge case (kept session)"
      It "Then: [Edge] T-SUB-RTP-13: bdd_coder of an N- task list -> session is unchanged"
        _seed_bdd_session "$(_temp_path tasklist/ns/mod/N-007.tasklist.md)" "$(_temp_path checklist/ns/mod/N-007-01.checklist.md)"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,bdd_coder,lang"
      End
    End
  End

  Describe "Given: a session whose bdd_coder records only a T- checklist of this module"
    Before "_seed_files checklist/ns/mod/T-01-02.checklist.md"
    Before '_seed_bdd_session "" "$(_temp_path checklist/ns/mod/T-01-02.checklist.md)"'

    Describe "When: normal case (checklist only)"
      It "Then: [Normal] T-SUB-RTP-14: @tasks --force -> removes the bdd_coder key"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,lang"
      End
    End
  End

  Describe "Given: a session that records the task list in another path form"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: edge case (project-relative path)"
      It "Then: [Edge] T-SUB-RTP-17: path relative to PROJECT_ROOT -> removes the bdd_coder key"
        _seed_bdd_session ".local/deckrd/temp/tasklist/ns/mod/T-01.tasklist.md" ""
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,lang"
      End
    End
  End

  Describe "Given: a session that records the task list with backslashes"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: edge case (Windows separators)"
      It "Then: [Edge] T-SUB-RTP-18: path with backslashes -> removes the bdd_coder key"
        _recorded="$(_temp_path tasklist/ns/mod/T-01.tasklist.md)"
        _seed_bdd_session "$(printf '%s' "$_recorded" | sed 's#/#\\#g')" ""
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,lang"
      End
    End
  End

  Describe "Given: a session that records the task list as a drive-letter path"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: edge case (Windows drive form)"
      Skip if "cygpath is not available" command_missing cygpath

      It "Then: [Edge] T-SUB-RTP-19: C:/ form of the same directory -> removes the bdd_coder key"
        _seed_bdd_session "$(cygpath -m "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)")" ""
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,lang"
      End
    End
  End

  Describe "Given: a session without an active module"
    Before "_seed_files tasklist/T-01.tasklist.md checklist/T-01-02.checklist.md"
    Before "_seed_session '{ \"ai_model\": \"sonnet\" }'"

    Describe "When: error case (empty module)"
      It "Then: [Error] T-SUB-RTP-20: no .active -> deletes nothing and warns"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared"
        The path "$(_temp_path tasklist/T-01.tasklist.md)" should be exist
        The path "$(_temp_path checklist/T-01-02.checklist.md)" should be exist
      End
    End
  End

  Describe "Given: no session file"
    Before "_seed_files tasklist/T-01.tasklist.md checklist/T-01-02.checklist.md"

    Describe "When: edge case (missing session)"
      It "Then: [Edge] T-SUB-RTP-31: no session.json -> exit 0, deletes nothing and warns"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared: no session file"
        The contents of file "${DECKRD_DOCS_DIR}/tasks/tasks.md" should equal "NEW CONTENT"
        The path "$(_temp_path tasklist/T-01.tasklist.md)" should be exist
        The path "$(_temp_path checklist/T-01-02.checklist.md)" should be exist
      End
    End
  End

  Describe "Given: a session file that breaks while the AI runs"
    Before '_seed_session "$_SESSION_JSON"'
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: error case (unreadable session)"
      It "Then: [Error] T-SUB-RTP-32: broken session.json -> exit 1 and deletes nothing"
        # config_init rejects a session broken before the run, so break it from inside the AI run
        When run _run_main_with 'run_ai() { cat >/dev/null; echo NEW; echo "{" >"$SESSION_FILE"; }' \
          @tasks "test" --output tasks/tasks.md --force
        The status should equal 1
        The stderr should include "tasks.md was written"
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End
  End

  Describe "Given: a session whose active module is an absolute path"
    Before "_seed_files tasklist/abs/T-01.tasklist.md"

    Describe "When: error case (absolute module)"
      It "Then: [Error] T-SUB-RTP-21: absolute .active -> deletes nothing and warns"
        # DECKRD_LOCAL_TEMP/tasklist//abs names the seeded directory if the module is not rejected
        _seed_session "$_SESSION_JSON"
        When run _regenerate_tasks_switching_session '{ "active": "/abs" }'
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared"
        The path "$(_temp_path tasklist/abs/T-01.tasklist.md)" should be exist
      End
    End
  End

  Describe "Given: a session whose active module has a .. segment"
    Before "_seed_files tasklist/ns/T-01.tasklist.md tasklist/ns/mod/T-02.tasklist.md"

    Describe "When: error case (parent segment)"
      Parameters
        "01" 'ns/mod/..'
        "02" '../tasklist/ns'
        "03" 'ns\\mod\\..' # JSON escapes: the module is ns\mod\..
      End

      It "Then: [Error] T-SUB-RTP-22-$1: .active $2 -> deletes nothing and warns"
        _seed_session "$_SESSION_JSON"
        When run _regenerate_tasks_switching_session "{ \"active\": \"$2\" }"
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared"
        The path "$(_temp_path tasklist/ns/T-01.tasklist.md)" should be exist
      End
    End
  End

  Describe "Given: a session whose active module is \".\""
    Before "_seed_files tasklist/T-01.tasklist.md checklist/T-01-02.checklist.md"

    Describe "When: error case (current-directory segment)"
      It "Then: [Error] T-SUB-RTP-28: .active . -> deletes nothing, warns and keeps the session"
        # "tasklist/." is the tasklist directory itself if the module is not rejected
        _session="$(printf '{ "active": ".", "bdd_coder": { "tasklist": "%s", "checklist": "%s" } }' \
          "$(_temp_path tasklist/T-01.tasklist.md)" "$(_temp_path checklist/T-01-02.checklist.md)")"
        _seed_session "$_SESSION_JSON"
        When run _regenerate_tasks_switching_session "$_session"
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared: no usable active module: ."
        The path "$(_temp_path tasklist/T-01.tasklist.md)" should be exist
        The path "$(_temp_path checklist/T-01-02.checklist.md)" should be exist
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
      End
    End
  End

  Describe "Given: a session whose active module is not two non-empty segments"
    Describe "When: error case (segment count)"
      # $2: .active, $3: the directory it would name if it were not rejected
      Parameters
        "01" 'ns' 'ns'
        "02" 'ns/' 'ns'
        "03" 'ns//mod' 'ns/mod'
        "04" 'a/b/c' 'a/b/c'
      End

      It "Then: [Error] T-SUB-RTP-29-$1: .active $2 -> deletes nothing, warns and keeps the session"
        _list="tasklist/$3/T-01.tasklist.md"
        _check="checklist/$3/T-01-02.checklist.md"
        _seed_files "$_list" "$_check"
        _session="$(printf '{ "active": "%s", "bdd_coder": { "tasklist": "%s", "checklist": "%s" } }' \
          "$2" "$(_temp_path "$_list")" "$(_temp_path "$_check")")"
        _seed_session "$_SESSION_JSON"
        When run _regenerate_tasks_switching_session "$_session"
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared: no usable active module: $2"
        The path "$(_temp_path "$_list")" should be exist
        The path "$(_temp_path "$_check")" should be exist
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
      End
    End
  End

  Describe "Given: a session whose active module has a segment that is not a symbol"
    Before "_seed_files tasklist/T-01.tasklist.md checklist/T-01-02.checklist.md tasklist/ns/T-01.tasklist.md checklist/ns/T-01-02.checklist.md"

    Describe "When: error case (segment characters)"
      Parameters
        "01" 'ns/*'
        "02" 'ns/...'
      End

      It "Then: [Error] T-SUB-RTP-30-$1: .active $2 -> deletes nothing and warns"
        _seed_session "$_SESSION_JSON"
        When run _regenerate_tasks_switching_session "{ \"active\": \"$2\" }"
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared: no usable active module: $2"
        The path "$(_temp_path tasklist/T-01.tasklist.md)" should be exist
        The path "$(_temp_path checklist/T-01-02.checklist.md)" should be exist
        The path "$(_temp_path tasklist/ns/T-01.tasklist.md)" should be exist
        The path "$(_temp_path checklist/ns/T-01-02.checklist.md)" should be exist
      End
    End
  End

  Describe "Given: an active module without progress directories"
    Before '_seed_session "$_SESSION_JSON"'

    Describe "When: edge case (missing directory)"
      It "Then: [Edge] T-SUB-RTP-23: @tasks --force -> exits 0 without a removal or warning"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should not include "Removed:"
        The stderr should not include "Warning:"
      End
    End
  End

  Describe "Given: a temporary directory whose path has spaces"
    Before '_seed_session "$_SESSION_JSON"'

    Describe "When: edge case (spaces)"
      It "Then: [Edge] T-SUB-RTP-24: @tasks --force -> deletes the task list"
        export DECKRD_LOCAL_TEMP="${DECKRD_TMPDIR}/temp with space"
        _seed_files tasklist/ns/mod/T-01.tasklist.md
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should not be exist
      End
    End
  End

  Describe "Given: a deletion that fails"
    Before '_seed_session "$_SESSION_JSON"'
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: error case (rm failure)"
      It "Then: [Error] T-SUB-RTP-25: failing rm -> exit 1, says tasks.md was written"
        When run _run_main_with "rm() { return 1; }" @tasks "test" --output tasks/tasks.md --force
        The status should equal 1
        The stderr should include "Error: failed to delete: $(_temp_path tasklist/ns/mod/T-01.tasklist.md)"
        The stderr should include "tasks.md was written"
        The stderr should not include "Removed:"
      End
    End
  End

  Describe "Given: a session update that fails"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"
    Before '_seed_bdd_session "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" ""'

    Describe "When: error case (session write failure)"
      It "Then: [Error] T-SUB-RTP-26: failing write -> exit 1, names the session and says tasks.md was written"
        When run _run_main_with "write_json_file() { return 1; }" @tasks "test" --output tasks/tasks.md --force
        The status should equal 1
        The stderr should include "Error: failed to update the session: ${DECKRD_LOCAL}/session.json"
        The stderr should include "tasks.md was written"
      End
    End
  End

  Describe "Given: a relative DECKRD_LOCAL_TEMP and a current directory below the project root"
    Before '_seed_session "$_SESSION_JSON"'

    Describe "When: edge case (relative temp directory)"
      It "Then: [Edge] T-SUB-RTP-27: @tasks --force -> deletes under PROJECT_ROOT, as bdd-coder resolves it"
        mkdir -p "${DECKRD_TMPDIR}/cwd"
        export DECKRD_LOCAL_TEMP="${DECKRD_TMPDIR}/rel-temp"
        _seed_files tasklist/ns/mod/T-01.tasklist.md
        export DECKRD_LOCAL_TEMP="rel-temp"
        cd "${DECKRD_TMPDIR}/cwd"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The path "${DECKRD_TMPDIR}/rel-temp/tasklist/ns/mod/T-01.tasklist.md" should not be exist
      End
    End
  End
End
