#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/functional/generate-doc-reset-progress.functional.spec.sh
# @(#) : ShellSpec functional tests for reset_tasks_progress
#
# Functional test design:
#   - reset_tasks_progress is observed through main, run in a subprocess that sources generate-doc.sh.
#     The status and messages of reset_tasks_progress and clear_bdd_session themselves are observed
#     by calling the function in such a subprocess (_run_function_with).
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
Include "${SHELLSPEC_SPECFILE%/*}/../helpers/generate-doc-reset-progress.helper.sh"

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
    Before "_seed_recorded_tasklist"

    Describe "When: normal case (session)"
      It "Then: [Normal] T-SUB-RTP-12: @tasks --force -> removes only the bdd_coder key"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,lang"
      End
    End

    Describe "When: error case (session write failure)"
      It "Then: [Error] T-SUB-RTP-26: failing write -> exit 1, names the session and says tasks.md was written"
        When run _regenerate_tasks_with "kv_delete() { return 1; }"
        The status should equal 1
        The stderr should include "Error: failed to update the session: ${DECKRD_LOCAL}/session.json"
        The stderr should include "tasks.md was written"
      End
    End

    Describe "When: error case (segment load failure)"
      It "Then: [Normal] T-SUB-RTP-33: the bdd_coder entry is loaded through session_load with a path segment"
        _before="$(cat "${DECKRD_LOCAL}/session.json")"
        When run _regenerate_tasks_with 'session_load() { [[ ${3:-} != bdd_coder ]] || return 1; kv_load "$2" "$1" "${@:3}"; }'
        The status should equal 1
        The stderr should include "tasks.md was written"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_before"
      End
    End

    Describe "When: clear_bdd_session is called"
      It "Then: [Error] T-SUB-RTP-42: failing mv -> status 1, names the session and keeps the file"
        _before="$(cat "${DECKRD_LOCAL}/session.json")"
        When run _run_function_with "mv() { return 1; }" clear_bdd_session "$DECKRD_LOCAL_TEMP" ns/mod
        The status should equal 1
        The stderr should include "Error: failed to update the session: ${DECKRD_LOCAL}/session.json"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_before"
      End
    End

    Describe "When: reset_tasks_progress is called"
      It "Then: [Error] T-SUB-RTP-44: failing mv -> status 1, names the session and keeps the file"
        _before="$(cat "${DECKRD_LOCAL}/session.json")"
        When run _run_function_with "mv() { return 1; }" reset_tasks_progress
        The status should equal 1
        The stderr should include "Error: failed to update the session: ${DECKRD_LOCAL}/session.json"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_before"
      End
    End
  End

  Describe "Given: a session whose bdd_coder is not progress of this module"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: edge case (other module)"
      It "Then: [Edge] T-SUB-RTP-15: bdd_coder of another module -> session is unchanged"
        _seed_bdd_session "$(_temp_path tasklist/ns/other/T-01.tasklist.md)" "$(_temp_path checklist/ns/other/T-01-02.checklist.md)"
        _before="$(cat "${DECKRD_LOCAL}/session.json")"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_before"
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
        _before="$(cat "${DECKRD_LOCAL}/session.json")"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_before"
      End
    End

    Describe "When: edge case (null bdd_coder)"
      It "Then: [Edge] T-SUB-RTP-36: bdd_coder is null -> exit 0 and the session is unchanged"
        _session='{ "active": "ns/mod", "ai_model": "sonnet", "lang": "en", "bdd_coder": null }'
        _seed_session "$_session"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The stderr should not include "Error"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
      End
    End

    Describe "When: edge case (null paths)"
      It "Then: [Edge] T-SUB-RTP-46: tasklist and checklist are null -> exit 0 and the session is unchanged"
        _session='{ "active": "ns/mod", "ai_model": "sonnet", "lang": "en", "bdd_coder": { "tasklist": null, "checklist": null, "status": "done" } }'
        _seed_session "$_session"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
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

  Describe "Given: a session without an active module"
    Before "_seed_files tasklist/T-01.tasklist.md checklist/T-01-02.checklist.md"

    Describe "When: error case (empty module)"
      It "Then: [Error] T-SUB-RTP-20: no .active -> deletes nothing and warns"
        _seed_session '{ "ai_model": "sonnet" }'
        When run _regenerate_tasks
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared"
        The path "$(_temp_path tasklist/T-01.tasklist.md)" should be exist
        The path "$(_temp_path checklist/T-01-02.checklist.md)" should be exist
      End
    End

    Describe "When: error case (null module)"
      It "Then: [Error] T-SUB-RTP-47: .active null -> deletes nothing and warns with an empty module"
        _session='{ "active": null, "ai_model": "sonnet" }'
        _seed_session "$_SESSION_JSON"
        When run _regenerate_tasks_switching_session "$_session"
        The status should equal 0
        # the warning is the last line, so the pattern pins that no module name follows it
        The stderr should match pattern "*Warning: bdd-coder progress not cleared: no usable active module: "
        The path "$(_temp_path tasklist/T-01.tasklist.md)" should be exist
        The path "$(_temp_path checklist/T-01-02.checklist.md)" should be exist
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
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

  Describe "Given: a session that cannot be used once the AI has run"
    Before '_seed_session "$_SESSION_JSON"'
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: error case (unreadable session)"
      It "Then: [Error] T-SUB-RTP-32: broken session.json -> exit 1 and deletes nothing"
        # config_init rejects a session broken before the run, so break it from inside the AI run
        When run _regenerate_tasks_with 'run_ai() { cat >/dev/null; echo NEW; echo "{" >"$SESSION_FILE"; }'
        The status should equal 1
        The stderr should include "tasks.md was written"
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End

    Describe "When: error case (stubbed load failure)"
      It "Then: [Error] T-SUB-RTP-38: session_load fails while reading active -> exit 1 and deletes nothing"
        When run _regenerate_tasks_with 'check_tasks_result() { session_load() { return 1; }; }'
        The status should equal 1
        The stderr should include "tasks.md was written"
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End

    Describe "When: edge case (empty session)"
      It "Then: [Edge] T-SUB-RTP-39: empty session.json -> exit 0, warns and deletes nothing"
        When run _regenerate_tasks_with 'run_ai() { cat >/dev/null; echo NEW; : >"$SESSION_FILE"; }'
        The status should equal 0
        The stderr should include "Warning: bdd-coder progress not cleared: no usable active module: "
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
        When run _regenerate_tasks_with "rm() { return 1; }"
        The status should equal 1
        The stderr should include "Error: failed to delete: $(_temp_path tasklist/ns/mod/T-01.tasklist.md)"
        The stderr should include "tasks.md was written"
        The stderr should not include "Removed:"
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

  Describe "Given: a session with a key of its own beside a bdd_coder entry of this module"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: normal case (other keys)"
      It "Then: [Normal] T-SUB-RTP-34: every other key survives the removal, nested ones included"
        _session="$(printf '{ "active": "ns/mod", "ai_model": "sonnet", "lang": "en", "custom": { "a": [1, 2] }, "bdd_coder": { "tasklist": "%s" } }' \
          "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)")"
        _seed_session "$_session"
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,custom,lang"
        The result of function _session_custom should equal '{"a":[1,2]}'
      End
    End
  End

  Describe "Given: a session whose bdd_coder is not an object"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: error case (non-object bdd_coder)"
      It "Then: [Error] T-SUB-RTP-35: bdd_coder is a string -> exit 1 and keeps the session"
        _session='{ "active": "ns/mod", "ai_model": "sonnet", "lang": "en", "bdd_coder": "x" }'
        _seed_session "$_session"
        When run _regenerate_tasks
        The status should equal 1
        The stderr should include "tasks.md was written"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
      End
    End
  End

  Describe "Given: a session_load that reports another active module"
    Before '_seed_session "$_SESSION_JSON"'
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md tasklist/ns/other/T-01.tasklist.md"

    Describe "When: normal case (stubbed active)"
      It "Then: [Normal] T-SUB-RTP-37: the module comes from what session_load put in the buffer"
        # defined after the AI run; a store without an active key falls through to kv_load
        When run _regenerate_tasks_with 'check_tasks_result() {
          session_load() {
            if (($# == 2)) && session_set "$2" active ns/other 2>/dev/null; then return 0; fi
            kv_load "$2" "$1" "${@:3}"
          }
        }'
        The status should equal 0
        The stderr should be present
        The path "$(_temp_path tasklist/ns/other/T-01.tasklist.md)" should not be exist
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
      End
    End
  End

  Describe "Given: a session.json that is not JSON"
    Before "_seed_session '{'"

    Describe "When: clear_bdd_session is called"
      It "Then: [Error] T-SUB-RTP-40: broken session.json -> status 1 and keeps the file"
        When run _run_function_with "" clear_bdd_session "$DECKRD_LOCAL_TEMP" ns/mod
        The status should equal 1
        The stderr should include "Error:"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "{"
      End
    End
  End

  Describe "Given: a session.json with no bdd_coder entry to remove"
    Describe "When: clear_bdd_session is called"
      Parameters
        "01" "absent" '{ "active": "ns/mod" }'
        "02" "null" '{ "active": "ns/mod", "bdd_coder": null }'
      End

      It "Then: [Edge] T-SUB-RTP-53-$1: $2 bdd_coder -> status 0, file unchanged, kv_delete not called"
        _seed_session "$3"
        cp "${DECKRD_LOCAL}/session.json" "${DECKRD_LOCAL}/session.orig"
        When run _run_function_with "kv_delete() { echo 'kv_delete called' >&2; }" clear_bdd_session "$DECKRD_LOCAL_TEMP" ns/mod
        The status should equal 0
        The stderr should equal ""
        The result of function _session_unchanged should be successful
      End
    End
  End

  Describe "Given: a session.json whose bdd_coder is a string"
    Before '_seed_session "{ \"active\": \"ns/mod\", \"bdd_coder\": \"x\" }"'

    Describe "When: clear_bdd_session is called"
      It "Then: [Error] T-SUB-RTP-41: non-object bdd_coder -> status 1 and keeps the file"
        When run _run_function_with "" clear_bdd_session "$DECKRD_LOCAL_TEMP" ns/mod
        The status should equal 1
        The stderr should include "Error:"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal '{ "active": "ns/mod", "bdd_coder": "x" }'
      End
    End
  End

  Describe "Given: a session.json whose bdd_coder is an array"
    Before "_seed_bdd_coder '[\"x\"]'"

    Describe "When: clear_bdd_session is called"
      It "Then: [Error] T-SUB-RTP-51: array bdd_coder -> status 1 and keeps the file"
        When run _run_function_with "" clear_bdd_session "$DECKRD_LOCAL_TEMP" ns/mod
        The status should equal 1
        The stderr should include "Error:"
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
      End
    End
  End

  Describe "Given: a session.json that is not JSON beside a task list of ns/mod"
    Before "_seed_session '{'"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: reset_tasks_progress is called"
      It "Then: [Error] T-SUB-RTP-43: broken session.json -> status 1 and deletes nothing"
        When run _run_function_with "" reset_tasks_progress
        The status should equal 1
        The stderr should include "Error:"
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "{"
      End
    End
  End

  Describe "Given: a session path that is a directory beside a task list of ns/mod"
    Before 'mkdir -p "${DECKRD_LOCAL}/session.json"'
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: reset_tasks_progress is called"
      It "Then: [Edge] T-SUB-RTP-45: session path is a directory -> status 1 and deletes nothing"
        When run _run_function_with "" reset_tasks_progress
        The status should equal 1
        The stderr should include "Error:"
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should be exist
        The path "${DECKRD_LOCAL}/session.json" should be directory
      End
    End
  End

  Describe "Given: a session whose bdd_coder holds an array or object value"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: @tasks --force runs"
      It "Then: [Normal] T-SUB-RTP-48: array tasklist -> deletes the task list and keeps the session"
        _seed_bdd_coder '{ "tasklist": ["@T/tasklist/ns/mod/T-01.tasklist.md"], "checklist": null }'
        When run _regenerate_tasks
        The status should equal 0
        The stderr should not include "Error"
        The path "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)" should not be exist
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
      End
    End

    Describe "When: clear_bdd_session is called and neither key records progress of this module"
      Parameters
        1 "object tasklist" '{ "tasklist": { "path": "@T/tasklist/ns/mod/T-01.tasklist.md" }, "checklist": null }'
        2 "array checklist" '{ "tasklist": null, "checklist": ["@T/checklist/ns/mod/T-01-01.checklist.md"] }'
        3 "object checklist" '{ "tasklist": null, "checklist": { "path": "@T/checklist/ns/mod/T-01-01.checklist.md" } }'
      End

      It "Then: [Normal] T-SUB-RTP-49-$1: $2 -> status 0 and keeps the session"
        _seed_bdd_coder "$3"
        When run _run_function_with "" clear_bdd_session "$DECKRD_LOCAL_TEMP" ns/mod
        The status should equal 0
        The stderr should be blank
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
      End
    End

    Describe "When: clear_bdd_session is called and the other key names a T- progress file of this module"
      Parameters
        1 "array tasklist" '{ "tasklist": ["x"], "checklist": "@T/checklist/ns/mod/T-01-01.checklist.md" }'
        2 "object checklist" '{ "tasklist": "@T/tasklist/ns/mod/T-01.tasklist.md", "checklist": { "a": 1 } }'
      End

      It "Then: [Normal] T-SUB-RTP-50-$1: $2 -> removes the bdd_coder key and keeps the others"
        _seed_bdd_coder "$3"
        When run _run_function_with "" clear_bdd_session "$DECKRD_LOCAL_TEMP" ns/mod
        The status should equal 0
        The stderr should be blank
        The result of function _session_keys should equal "active,ai_model,lang"
      End
    End

    Describe "When: clear_bdd_session is called and array or object values sit beside non-progress values"
      Parameters
        1 "both keys empty" '{ "tasklist": [], "checklist": {} }'
        2 "other key is an N- checklist" '{ "tasklist": [], "checklist": "@T/checklist/ns/mod/N-007-01.checklist.md" }'
        3 "path of the wrong kind" '{ "tasklist": "@T/checklist/ns/mod/T-01-01.checklist.md", "checklist": [] }'
      End

      It "Then: [Edge] T-SUB-RTP-52-$1: $2 -> status 0 and keeps the session"
        _seed_bdd_coder "$3"
        When run _run_function_with "" clear_bdd_session "$DECKRD_LOCAL_TEMP" ns/mod
        The status should equal 0
        The stderr should be blank
        The contents of file "${DECKRD_LOCAL}/session.json" should equal "$_session"
      End
    End
  End
End
