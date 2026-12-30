#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/functional/generate-doc-reset-progress-gitbash.functional.spec.sh
# @(#) : reset_tasks_progress cases that need Git Bash
#
# The case needs `cygpath`, which WSL does not give, so it is skipped there.
# Run it with `pnpm run test:sh:gitbash`.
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

Describe "T-SUB-RTPG: generate-doc.sh reset_tasks_progress"
  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  Describe "Given: a session that records the task list as a drive-letter path"
    Before "_seed_files tasklist/ns/mod/T-01.tasklist.md"

    Describe "When: edge case (Windows drive form)"
      Skip if "cygpath is not available" command_missing cygpath

      It "Then: [Edge] T-SUB-RTPG-01: C:/ form of the same directory -> removes the bdd_coder key"
        _seed_bdd_session "$(cygpath -m "$(_temp_path tasklist/ns/mod/T-01.tasklist.md)")" ""
        When run _regenerate_tasks
        The status should equal 0
        The stderr should be present
        The result of function _session_keys should equal "active,ai_model,lang"
      End
    End
  End
End
