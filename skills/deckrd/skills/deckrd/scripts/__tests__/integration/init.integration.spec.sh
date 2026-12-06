#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/__tests__/integration/init.integration.spec.sh
# @(#) : Integration tests for init.sh - main() full execution (no mocks)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# cspell:words MAINI

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP" "--no-finalize"
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_SCRIPTS_DIR}/init.sh"

# session_query - Print the raw jq result of a filter applied to session.json
# @arg $1 string jq filter
session_query() { jq -r "$1" "${DECKRD_LOCAL_DATA}/session.json"; }

# project_query - Print the raw jq result of a filter applied to .project.json
# @arg $1 string jq filter
project_query() { jq -r "$1" "${DECKRD_LOCAL_DATA}/.project.json"; }

# write_session_fixture - Write a JSON fixture to session.json before running init.sh
# @arg $1 string JSON text
write_session_fixture() { printf '%s\n' "$1" >"${DECKRD_LOCAL_DATA}/session.json"; }

# _run_init_unset_docs - Run init.sh with neither DECKRD_DOCS nor DECKRD_DOCS_DIR set
_run_init_unset_docs() { env -u DECKRD_DOCS -u DECKRD_DOCS_DIR bash "$SCRIPT" myapp webapp; }

# _files_under - Print every file under a directory, relative and byte-sorted
# @arg $1 string Directory
_files_under() { (cd "$1" && find . -type f | sed 's|^\./||' | LC_ALL=C sort); }

# _docs_asset_files - Expected deployed docs assets, relative to the docs directory
_docs_asset_files() {
  printf '%s
' .gitignore README.md rules/.gitignore     rules/deckrd-rule-{bdd-cycle,coding-guidelines,document-model,document-versioning}.md     rules/deckrd-rule-{runners,second-opinion,testing-guidelines,workflow}.md
}

# _rules_asset_files - Expected deployed rule assets, relative to the rules directory
_rules_asset_files() { _docs_asset_files | sed -n 's|^rules/||p'; }

# _link_rules_to_asset_copy - Copy the assets to the sandbox and link docs/.deckrd/rules to the copy's rules
# Only the copy can be damaged by a self-deploy. Fails when no symlink is created.
_link_rules_to_asset_copy() {
  setup_deckrd_tmpdir
  cp -R "${ASSETS_DIR}/inits" "${DECKRD_TMPDIR}/inits" &&
    export INITS_DIR="${DECKRD_TMPDIR}/inits" &&
    MSYS=winsymlinks:nativestrict ln -s "${INITS_DIR}/docs/rules" "${DECKRD_DOCS_DIR}/rules" &&
    [[ -L "${DECKRD_DOCS_DIR}/rules" ]]
}

# _remove_asset_copy - Undo _link_rules_to_asset_copy
_remove_asset_copy() {
  unset INITS_DIR
  teardown_deckrd_tmpdir
}

# _rules_symlink_unsupported - Return 0 when this host cannot create a symlink to a directory
_rules_symlink_unsupported() {
  local probe rc=1
  probe="$(mktemp -d)" || return 0
  { MSYS=winsymlinks:nativestrict ln -s "$probe" "${probe}/link" 2>/dev/null && [[ -L "${probe}/link" ]]; } || rc=0
  rm -rf "$probe"
  return "$rc"
}

# _setup_external_docs - Sandbox project plus a docs directory outside it
_setup_external_docs() {
  setup_deckrd_tmpdir
  EXTERNAL_DOCS_DIR="$(mktemp -d)"
}

# _teardown_external_docs - Undo _setup_external_docs
_teardown_external_docs() {
  rm -rf "$EXTERNAL_DOCS_DIR"
  teardown_deckrd_tmpdir
}

# _copied_docs_lines - Print the sorted paths reported as copied by the docs targets of an init run
_copied_docs_lines() { _run_init_unset_docs 2>&1 | sed -n 's|^  \[init/docs\] copied: ||p' | LC_ALL=C sort; }

# ============================================================================
# init.sh: main() integration
# ============================================================================

Describe "T-CLI-MAINI: init.sh: main() integration"

  Describe "Given: no arguments provided"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Error] T-CLI-MAINI-01: Should: exit 1, stderr includes Usage and 'required', stdout is blank"
      When run bash "$SCRIPT"
      The status should equal 1
      The output should be blank
      The stderr should include "Usage:"
      The stderr should include "required"
    End
  End

  Describe "Given: project name only"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Error] T-CLI-MAINI-02: Should: exit 1, stderr includes Usage and 'required', stdout is blank"
      When run bash "$SCRIPT" myapp
      The status should equal 1
      The output should be blank
      The stderr should include "Usage:"
      The stderr should include "required"
    End
  End

  # PROJECT_ROOT is sandboxed too: if DECKRD_DOCS were ignored, the default must not hit the repository
  Describe "Given: only DECKRD_DOCS points at the docs directory"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-90: Should: create the docs directories under DECKRD_DOCS"
      When run env -u DECKRD_DOCS_DIR PROJECT_ROOT="$DECKRD_TMPDIR" DECKRD_DOCS="${DECKRD_TMPDIR}/custom-docs" bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete"
      The path "${DECKRD_TMPDIR}/custom-docs/notes" should be directory
      The path "${DECKRD_TMPDIR}/custom-docs/temp" should be directory
      The path "${DECKRD_TMPDIR}/docs/.deckrd/notes" should not be exist
    End
  End

  Describe "Given: --help option"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-03: Should: exit 0, stderr includes Usage, stdout is blank"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should be blank
      The stderr should include "Usage:"
    End

    It "[Normal] T-CLI-MAINI-66: Should: describe --force in the usage"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should be blank
      The stderr should match pattern "*--force*Overwrite all assets*"
    End

    It "[Normal] T-CLI-MAINI-84: Should: describe --prog as the programming language option"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should be blank
      The stderr should match pattern "*--prog <lang>, --language*Programming language (default: typescript)*"
    End

    It "[Normal] T-CLI-MAINI-85: Should: describe --lang as the document language option"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should be blank
      The stderr should match pattern "*--lang <lang>*Document language (default: system)*"
    End

    It "[Normal] T-CLI-MAINI-86: Should: use --prog in the usage examples"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should be blank
      The stderr should include "init.sh myapp lib --prog go"
      The stderr should not include "--language go"
    End

    It "[Error] T-CLI-MAINI-87: Should: not list --lang as an alias of the programming language option"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should be blank
      The stderr should not include "--language <lang>, --lang"
    End

    It "[Edge] T-CLI-MAINI-88: Should: keep the supported language list and the bash alias note"
      When run bash "$SCRIPT" --help
      The status should equal 0
      The output should be blank
      The stderr should include "Supported: typescript go python rust shell"
      The stderr should include "Alias: bash → shell"
    End
  End

  Describe "Given: unknown option"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Error] T-CLI-MAINI-04: Should: exit 1, stderr includes Usage and 'Unknown option', stdout is blank"
      When run bash "$SCRIPT" myapp webapp --unknown
      The status should equal 1
      The output should be blank
      The stderr should include "Usage:"
      The stderr should include "Unknown option"
    End
  End

  Describe "Given: valid 'myapp webapp'"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-05: stderr includes project name/type/Init complete/Session, stdout is blank"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The output should be blank
      The stderr should include "myapp"
      The stderr should include "webapp"
      The stderr should include "Init complete"
      The stderr should include "Session"
    End

    It "[Normal] T-CLI-MAINI-06: Should: create DECKRD_DOCS, notes/, temp/ directories"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete"
      The path "${DECKRD_DOCS_DIR}" should be directory
      The path "${DECKRD_DOCS_DIR}/notes" should be directory
      The path "${DECKRD_DOCS_DIR}/temp" should be directory
    End

    It "[Normal] T-CLI-MAINI-07: Should: create DECKRD_LOCAL_DATA directory"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete"
      The path "${DECKRD_LOCAL_DATA}" should be directory
    End

    It "[Normal] T-CLI-MAINI-46: Should: create the temporary working directory under DECKRD_LOCAL_DATA"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete"
      The path "${DECKRD_LOCAL_DATA}/temp" should be directory
    End

    It "[Normal] T-CLI-MAINI-47: Should: create the shared workspaces directory under DECKRD_LOCAL_DATA"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete"
      The path "${DECKRD_LOCAL_DATA}/workspaces" should be directory
    End

    It "[Normal] T-CLI-MAINI-55: Should: create every ASSET_TARGETS destination directory"
      # Runs init.sh, then checks each dest of the shared asset target list.
      # Prints the first missing dest so a failure names it.
      _init_and_check_asset_destinations() {
        bash "$SCRIPT" myapp webapp 2>/dev/null || return 1
        # shellcheck disable=SC1091
        . "${DECKRD_LIB_DIR}/asset-diff.lib.sh"
        init_asset_dirs
        local entry dest
        for entry in "${ASSET_TARGETS[@]}"; do
          IFS='|' read -r _ _ dest _ <<<"$entry"
          [[ -d "$dest" ]] || {
            echo "missing: ${dest}"
            return 1
          }
        done
      }
      When call _init_and_check_asset_destinations
      The status should be success
      The output should be blank
    End

    It "[Normal] T-CLI-MAINI-48: Should: install README.md into the workspaces directory"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "[init/local-deckrd] copied: workspaces/README.md"
      The path "${DECKRD_LOCAL_DATA}/workspaces/README.md" should be file
    End

    It "[Normal] T-CLI-MAINI-08: Should: create .project.json with project, project-type, prog"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Project written"
      The path "${DECKRD_LOCAL_DATA}/.project.json" should be exist
      The value "$(project_query '.project')" should equal "myapp"
      The value "$(project_query '.project_type')" should equal "webapp"
      The value "$(project_query '.prog')" should equal "typescript"
      The value "$(project_query 'has("language")')" should equal "false"
    End

    It "[Normal] T-CLI-MAINI-09: Should: create session.json with prog set to the language and no lang key"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Session created"
      The path "${DECKRD_LOCAL_DATA}/session.json" should be exist
      The value "$(session_query '.prog')" should equal "typescript"
      The value "$(session_query 'has("lang")')" should equal "false"
      The value "$(session_query 'has("active") and has("modules")')" should equal "true"
    End

    It "[Normal] T-CLI-MAINI-10: Should: create .gitignore in DECKRD_LOCAL_DATA allowing only workspaces Markdown"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "[init/local-deckrd] copied: .gitignore"
      The path "${DECKRD_LOCAL_DATA}/.gitignore" should be exist
      The contents of file "${DECKRD_LOCAL_DATA}/.gitignore" should include '!/workspaces/**/*.md'
    End

    It "[Normal] T-CLI-MAINI-11: .gitignore matches the fixture"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete"
      The contents of file "${DECKRD_LOCAL_DATA}/.gitignore" \
        should equal "$(load_asset "inits/local-deckrd/.gitignore.org")"
    End
  End

  Describe "Given: deckrd-rules assets are installed"
    After "teardown_deckrd_tmpdir"

    Describe "When: both rules directories are empty"
      Before "setup_deckrd_tmpdir"

      It "[Normal] T-CLI-MAINI-12: Should: install rule bodies into DECKRD_DOCS_DIR/rules, renaming .gitignore.org"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The stderr should include "[init/docs] copied: rules/.gitignore"
        The path "${DECKRD_DOCS_DIR}/rules/deckrd-rule-bdd-cycle.md" should be exist
        The path "${DECKRD_DOCS_DIR}/rules/.gitignore" should be exist
        The path "${DECKRD_DOCS_DIR}/rules/.gitignore.org" should not be exist
      End

      It "[Normal] T-CLI-MAINI-13: Should: install injected rules into CLAUDE_RULES_DIR"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The stderr should include "[init/claude-rules] copied: claude-rule-command-execute.md"
        The path "${CLAUDE_RULES_DIR}/claude-rule-command-execute.md" should be exist
        The path "${CLAUDE_RULES_DIR}/deckrd-rule-bdd-cycle.md" should not be exist
      End

      It "[Normal] T-CLI-MAINI-14: Should: install only the index into CLAUDE_RULES_INDEX_DIR, not the rule bodies"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The stderr should include "[init/deckrd-rules-index] copied: deckrd-rules-index.md"
        The stderr should include "[init/deckrd-rules-index] done: 1 copied"
        The stderr should not include "[init/deckrd-rules-index] done: 1 copied, "
        The stderr should not include "skipped"
        The path "${CLAUDE_RULES_INDEX_DIR}/deckrd-rules-index.md" should be exist
        The path "${CLAUDE_RULES_INDEX_DIR}/deckrd-rule-bdd-cycle.md" should not be exist
      End

      It "[Edge] T-CLI-MAINI-39: Should: first run does not notify rules updates"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The stderr should include "Session created"
        The stderr should not include "Rules update available"
      End
    End

    Describe "When: DECKRD_DOCS_DIR/rules/.gitignore already exists"
      setup_with_existing_rules_gitignore() {
        setup_deckrd_tmpdir
        mkdir -p "${DECKRD_DOCS_DIR}/rules"
        touch "${DECKRD_DOCS_DIR}/rules/.gitignore"
      }
      Before "setup_with_existing_rules_gitignore"

      It "[Edge] T-CLI-MAINI-15: Should: keep the existing rules/.gitignore and not report it"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The stderr should not include "rules/.gitignore"
        The contents of file "${DECKRD_DOCS_DIR}/rules/.gitignore" should equal ""
      End

      It "[Edge] T-CLI-MAINI-40: Should: not notify a differing file when session.json does not exist"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The stderr should not include "skip (exists)"
        The stderr should not include "Rules update available"
      End
    End
  End

  Describe "Given: session.json already exists"
    After "teardown_deckrd_tmpdir"

    setup_session() {
      setup_deckrd_tmpdir
      bash "$SCRIPT" myapp webapp >/dev/null 2>&1
    }
    Before "setup_session"

    It "[Normal] T-CLI-MAINI-16: Should: exit 0 and stderr includes 'Session preserved'"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Session preserved"
    End

    It "[Normal] T-CLI-MAINI-37: Should: not notify rules updates when no installed asset differs"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Session preserved"
      The stderr should not include "Rules update available"
    End
  End

  Describe "Given: an old-format session.json already exists"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-67: Should: move lang to prog and keep the other keys when lang is a programming language"
      printf '%s\n' '{"active":"core/auth","lang":"typescript","ai_model":"sonnet","modules":{"core/auth":{}},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}' \
        >"${DECKRD_LOCAL_DATA}/session.json"
      # --language go differs from the stored lang, so prog proves it came from lang, not the option
      When run bash "$SCRIPT" myapp webapp --language go
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(session_query '.prog')" should equal "typescript"
      The value "$(session_query 'has("lang")')" should equal "false"
      The value "$(session_query '.active')" should equal "core/auth"
      The value "$(session_query '.ai_model')" should equal "sonnet"
      The value "$(session_query '.modules | has("core/auth")')" should equal "true"
      The value "$(session_query '.created_at')" should equal "2026-01-01T00:00:00Z"
    End

    It "[Edge] T-CLI-MAINI-68: Should: leave session.json unchanged when lang is not a programming language"
      fixture='{"active":null,"lang":"ja","ai_model":"sonnet","modules":{},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'
      printf '%s\n' "$fixture" >"${DECKRD_LOCAL_DATA}/session.json"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Session preserved"
      The contents of file "${DECKRD_LOCAL_DATA}/session.json" should equal "$fixture"
    End
  End

  Describe "Given: session.json already exists and --lang is given"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    # New-format session (prog + document lang) with an active module
    SESSION_PROG_LANG_EN='{"active":"core/auth","prog":"go","lang":"en","ai_model":"sonnet","modules":{"core/auth":{}},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'
    # Old-format session: the programming language is still stored in lang
    SESSION_OLD_LANG_TS='{"active":"core/auth","lang":"typescript","ai_model":"sonnet","modules":{"core/auth":{}},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'
    # New-format session without a lang key
    SESSION_PROG_NO_LANG='{"active":null,"prog":"go","ai_model":"sonnet","modules":{},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

    It "[Normal] T-CLI-MAINI-77: Should: overwrite lang, keep the other keys, and leave no temporary file"
      write_session_fixture "$SESSION_PROG_LANG_EN"
      When run bash "$SCRIPT" myapp webapp --lang ja
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(session_query '.lang')" should equal "ja"
      The value "$(session_query '.prog')" should equal "go"
      The value "$(session_query '.active')" should equal "core/auth"
      The value "$(session_query '.modules | has("core/auth")')" should equal "true"
      The value "$(session_query '.created_at')" should equal "2026-01-01T00:00:00Z"
      The value "$(find "${DECKRD_LOCAL_DATA}" -maxdepth 1 -name 'session.json.tmp*')" should be blank
    End

    It "[Normal] T-CLI-MAINI-78: Should: migrate an old lang to prog first, then set lang from --lang"
      write_session_fixture "$SESSION_OLD_LANG_TS"
      When run bash "$SCRIPT" myapp webapp --lang ja
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(session_query '.prog')" should equal "typescript"
      The value "$(session_query '.lang')" should equal "ja"
      The value "$(session_query '.active')" should equal "core/auth"
      The value "$(session_query '.created_at')" should equal "2026-01-01T00:00:00Z"
    End

    It "[Normal] T-CLI-MAINI-79: Should: add lang to a session.json that has no lang key"
      write_session_fixture "$SESSION_PROG_NO_LANG"
      When run bash "$SCRIPT" myapp webapp --lang en
      The status should equal 0
      The stderr should include "Session preserved"
      The value "$(session_query '.lang')" should equal "en"
      The value "$(session_query '.prog')" should equal "go"
      The value "$(session_query '.ai_model')" should equal "sonnet"
      The value "$(session_query '.created_at')" should equal "2026-01-01T00:00:00Z"
    End
  End

  Describe "Given: session.json already exists and --lang is omitted"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    SESSION_PROG_LANG_JA='{"active":null,"prog":"go","lang":"ja","ai_model":"sonnet","modules":{},"created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

    It "[Edge] T-CLI-MAINI-80: Should: leave session.json unchanged even when --prog is given"
      write_session_fixture "$SESSION_PROG_LANG_JA"
      When run bash "$SCRIPT" myapp webapp --prog rust
      The status should equal 0
      The stderr should include "Session preserved"
      The contents of file "${DECKRD_LOCAL_DATA}/session.json" should equal "$SESSION_PROG_LANG_JA"
    End
  End

  Describe "Given: an empty session.json already exists"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Error] T-CLI-MAINI-69: Should: exit non-zero and report an error when the migration fails"
      : >"${DECKRD_LOCAL_DATA}/session.json"
      When run bash "$SCRIPT" myapp webapp
      The status should be failure
      The stderr should include "Error:"
    End

    It "[Error] T-CLI-MAINI-81: Should: exit non-zero without writing lang when the migration fails"
      : >"${DECKRD_LOCAL_DATA}/session.json"
      When run bash "$SCRIPT" myapp webapp --lang ja
      The status should be failure
      The stderr should include "Error:"
      The file "${DECKRD_LOCAL_DATA}/session.json" should be empty file
    End
  End

  Describe "Given: .gitignore already exists"
    After "teardown_deckrd_tmpdir"

    setup_with_existing_gitignore() {
      setup_deckrd_tmpdir
      bash "$SCRIPT" myapp webapp >/dev/null 2>&1
    }
    Before "setup_with_existing_gitignore"

    It "[Normal] T-CLI-MAINI-17: Should: exit 0, keep the existing .gitignore and not report it"
      EXPECTED_LOCAL_GITIGNORE="$(cat "${DECKRD_LOCAL_DATA}/.gitignore")"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should not include "skip (exists)"
      The stderr should not include "[init/local-deckrd] copied: .gitignore"
      The contents of file "${DECKRD_LOCAL_DATA}/.gitignore" should equal "$EXPECTED_LOCAL_GITIGNORE"
    End
  End

  Describe "Given: --language option"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-18: --language go"
      When run bash "$SCRIPT" myapp webapp --language go
      The status should equal 0
      The stderr should include "  prog:         go"
    End

    It "[Normal] T-CLI-MAINI-19: --language python"
      When run bash "$SCRIPT" myapp webapp --language python
      The status should equal 0
      The stderr should include "  prog:         python"
    End

    It "[Normal] T-CLI-MAINI-20: --language rust"
      When run bash "$SCRIPT" myapp webapp --language rust
      The status should equal 0
      The stderr should include "  prog:         rust"
    End

    It "[Normal] T-CLI-MAINI-21: --language=python (= syntax)"
      When run bash "$SCRIPT" myapp webapp --language=python
      The status should equal 0
      The stderr should include "  prog:         python"
    End

    It "[Edge] T-CLI-MAINI-73: Should: write the normalized alias (--language bash) as prog shell"
      When run bash "$SCRIPT" myapp webapp --language bash
      The status should equal 0
      The stderr should include "Project written"
      The value "$(project_query '.prog')" should equal "shell"
    End

    It "[Error] T-CLI-MAINI-22: --language cobol (unsupported)"
      When run bash "$SCRIPT" myapp webapp --language cobol
      The status should equal 1
      The output should be blank
      The stderr should include "Unsupported language"
    End
  End

  Describe "Given: --prog option"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-70: Should: write the programming language to .project.json under the prog key"
      When run bash "$SCRIPT" myapp webapp --prog go
      The status should equal 0
      The stderr should include "Project written"
      The value "$(project_query '.prog')" should equal "go"
      The value "$(project_query 'has("language")')" should equal "false"
    End

    It "[Normal] T-CLI-MAINI-71: Should: show the programming language as prog: in the stderr summary"
      When run bash "$SCRIPT" myapp webapp --prog go
      The status should equal 0
      The stderr should include "  prog:         go"
      The stderr should not include "  language:"
    End

    It "[Error] T-CLI-MAINI-74: Should: exit 1 without writing .project.json for --prog cobol (unsupported)"
      When run bash "$SCRIPT" myapp webapp --prog cobol
      The status should equal 1
      The output should be blank
      The stderr should include "Unsupported language: cobol"
      The path "${DECKRD_LOCAL_DATA}/.project.json" should not be exist
    End
  End

  Describe "Given: --lang option (document language)"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-75: Should: write lang to a new session.json alongside prog"
      When run bash "$SCRIPT" myapp webapp --lang ja
      The status should equal 0
      The stderr should include "Session created"
      The value "$(session_query '.lang')" should equal "ja"
      The value "$(session_query '.prog')" should equal "typescript"
      The value "$(session_query '.active')" should equal "null"
      The value "$(session_query '.modules')" should equal "{}"
      The value "$(session_query '.ai_model')" should equal "sonnet"
    End

    It "[Normal] T-CLI-MAINI-76: Should: not write lang to a new session.json when --lang is omitted"
      When run bash "$SCRIPT" myapp webapp --prog go
      The status should equal 0
      The stderr should include "Session created"
      The value "$(session_query '.prog')" should equal "go"
      The value "$(session_query 'has("lang")')" should equal "false"
    End

    It "[Edge] T-CLI-MAINI-82: Should: write lang when --lang system is given explicitly (same as the default)"
      When run bash "$SCRIPT" myapp webapp --lang system
      The status should equal 0
      The stderr should include "Session created"
      The value "$(session_query '.lang')" should equal "system"
    End

    It "[Edge] T-CLI-MAINI-83: Should: write --lang bash as is, without programming language normalization"
      When run bash "$SCRIPT" myapp webapp --lang bash
      The status should equal 0
      The stderr should include "Session created"
      The value "$(session_query '.lang')" should equal "bash"
      The value "$(session_query '.prog')" should equal "typescript"
    End
  End

  Describe "Given: an old-format .project.json with a language key already exists"
    # Old .project.json written before the language -> prog rename
    OLD_PROJECT_JSON='{"project":"old","project_type":"lib","language":"go","ai_model":"sonnet","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'

    setup_old_project_json() {
      setup_deckrd_tmpdir
      printf '%s\n' "$OLD_PROJECT_JSON" >"${DECKRD_LOCAL_DATA}/.project.json"
    }
    Before "setup_old_project_json"
    After "teardown_deckrd_tmpdir"

    It "[Edge] T-CLI-MAINI-72: Should: replace the language key with prog and keep created_at"
      When run bash "$SCRIPT" myapp webapp --prog rust
      The status should equal 0
      The stderr should include "Project written"
      The value "$(project_query '.prog')" should equal "rust"
      The value "$(project_query 'has("language")')" should equal "false"
      The value "$(project_query '.created_at')" should equal "2026-01-01T00:00:00Z"
      The value "$(project_query '.project')" should equal "myapp"
    End
  End

  Describe "Given: --ai-model option"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-23: --ai-model claude-sonnet-4-5"
      When run bash "$SCRIPT" myapp webapp --ai-model claude-sonnet-4-5
      The status should equal 0
      The stderr should include "claude-sonnet-4-5"
    End

    It "[Error] T-CLI-MAINI-24: --ai-model org/model-name (unknown provider)"
      When run bash "$SCRIPT" myapp webapp --ai-model org/model-name
      The status should equal 1
      The output should be blank
      The stderr should include "unknown AI model"
    End

    It "[Error] T-CLI-MAINI-25: --ai-model 'bad model!' (invalid characters)"
      When run bash "$SCRIPT" myapp webapp --ai-model "bad model!"
      The status should equal 1
      The output should be blank
      The stderr should include "AI model"
    End
  End

  Describe "Given: default variable values"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-26: default prog is typescript"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete"
      The value "$(project_query '.prog')" should equal "typescript"
    End

    It "[Normal] T-CLI-MAINI-27: default ai_model is sonnet"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete"
      The contents of file "${DECKRD_LOCAL_DATA}/.project.json" should include "sonnet"
    End
  End

  Describe "Given: .project.json already exists"
    After "teardown_deckrd_tmpdir"

    setup_with_initial_run() {
      setup_deckrd_tmpdir
      bash "$SCRIPT" myapp webapp >/dev/null 2>&1
      CREATED_AT_BEFORE=$(jq -r '.created_at' "${DECKRD_LOCAL_DATA}/.project.json")
      export CREATED_AT_BEFORE
    }
    Before "setup_with_initial_run"

    It "[Edge] T-CLI-MAINI-28: Should: preserve created_at on re-run"
      When run bash "$SCRIPT" myapp lib
      The status should equal 0
      The stderr should include "Project written"
      The contents of file "${DECKRD_LOCAL_DATA}/.project.json" should include "$CREATED_AT_BEFORE"
    End
  End

  Describe "Given: stdout/stderr separation"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-29: successful run: stdout is blank"
      When run bash "$SCRIPT" myapp webapp
      The status should equal 0
      The output should be blank
      The stderr should include "Init complete"
    End

    It "[Error] T-CLI-MAINI-30: no arguments: stdout is blank"
      When run bash "$SCRIPT"
      The status should equal 1
      The output should be blank
      The stderr should include "Error:"
    End

    It "[Error] T-CLI-MAINI-31: invalid language: stdout is blank"
      When run bash "$SCRIPT" myapp webapp --language cobol
      The status should equal 1
      The output should be blank
      The stderr should include "Error:"
    End

    It "[Error] T-CLI-MAINI-32: invalid ai-model: stdout is blank"
      When run bash "$SCRIPT" myapp webapp --ai-model "bad model!"
      The status should equal 1
      The output should be blank
      The stderr should include "Error:"
    End

    Describe "When: validate_env fails"
      mock_validate_env_failure() {
        # shellcheck disable=SC2329
        validate_env() { echo "Error: jq or jaq is required but not installed." >&2; return 1; }
        export -f validate_env
      }
      unmock_validate_env_failure() {
        unset -f validate_env
      }
      Before "mock_validate_env_failure"
      After "unmock_validate_env_failure"

      It "[Error] T-CLI-MAINI-33: validate_env failure: stderr is the library message only"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 1
        The lines of entire stderr should eq 1
        The stderr should include "jq or jaq is required"
      End
    End
  End

  Describe "Given: project is already initialized"
    After "teardown_deckrd_tmpdir"

    setup_initialized() {
      setup_deckrd_tmpdir
      bash "$SCRIPT" myapp webapp >/dev/null 2>&1
    }
    Before "setup_initialized"

    # Simulate an outdated install: upstream source updated after installation
    # (installed content differs and is older than the source).
    # A normal re-run keeps such a file; only --force (or update --update) refreshes it.
    make_outdated_install() {
      local file
      for file in "$@"; do
        printf '\n# local change\n' >>"$file"
        touch -d '2000-01-01 00:00:00' "$file"
      done
    }

    # Simulate a user edit: installed content differs and is newer than the source
    make_user_edited() {
      local file
      for file in "$@"; do
        printf '\n# user edit\n' >>"$file"
        touch -d '2099-01-01 00:00:00' "$file"
      done
    }

    Describe "When: an installed asset is outdated"
      It "[Normal] T-CLI-MAINI-57: Should: keep an outdated installed file and not report it as copied"
        make_outdated_install "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md"
        EXPECTED_WORKFLOW="$(cat "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md")"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The output should be blank
        The stderr should not include "copied: rules/deckrd-rule-workflow.md"
        The stderr should include "[init/docs] done: 0 copied"
        The stderr should not include "updated:"
        The stderr should not include "[init/docs] done: 0 copied, "
        The stderr should not include "skipped"
        The stderr should not include "Rules update available"
        The contents of file "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md" should equal "$EXPECTED_WORKFLOW"
      End
    End

    Describe "When: an installed nested .gitignore is outdated on re-run"
      It "[Edge] T-CLI-MAINI-61: Should: keep an outdated .gitignore at any depth and not report it"
        make_outdated_install "${DECKRD_DOCS_DIR}/rules/.gitignore"
        EXPECTED_GITIGNORE="$(cat "${DECKRD_DOCS_DIR}/rules/.gitignore")"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The contents of file "${DECKRD_DOCS_DIR}/rules/.gitignore" should equal "$EXPECTED_GITIGNORE"
        The stderr should not include "rules/.gitignore"
      End
    End

    Describe "When: an installed asset was edited by the user"
      It "[Edge] T-CLI-MAINI-44: Should: exit 0 without notifying rules updates and keep the edited file"
        printf '\n# user edit\n' >>"${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md"
        EXPECTED_WORKFLOW="$(cat "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md")"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The stderr should not include "Rules update available"
        The contents of file "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md" should equal "$EXPECTED_WORKFLOW"
      End

      It "[Edge] T-CLI-MAINI-58: Should: keep a user-edited file newer than the source and not report it"
        make_user_edited "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md"
        EXPECTED_WORKFLOW="$(cat "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md")"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The contents of file "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md" should equal "$EXPECTED_WORKFLOW"
        The stderr should not include "copied: rules/deckrd-rule-workflow.md"
        The stderr should include "[init/docs] done: 0 copied"
        The stderr should not include "[init/docs] done: 0 copied, "
        The stderr should not include "skipped"
      End
    End

    Describe "When: re-run with --force"
      It "[Normal] T-CLI-MAINI-62: Should: overwrite a user-edited asset with the source content on --force"
        make_user_edited "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md"
        When run bash "$SCRIPT" myapp webapp --force
        The status should equal 0
        The stderr should include "[init/docs] copied: rules/deckrd-rule-workflow.md"
        The contents of file "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md" \
          should equal "$(load_asset "inits/docs/rules/deckrd-rule-workflow.md")"
      End

      It "[Edge] T-CLI-MAINI-63: Should: overwrite a protected .gitignore with the source content on --force"
        printf '# user gitignore\n' >"${DECKRD_DOCS_DIR}/rules/.gitignore"
        touch -d '2099-01-01 00:00:00' "${DECKRD_DOCS_DIR}/rules/.gitignore"
        When run bash "$SCRIPT" myapp webapp --force
        The status should equal 0
        The stderr should include "[init/docs] copied: rules/.gitignore"
        The contents of file "${DECKRD_DOCS_DIR}/rules/.gitignore" \
          should equal "$(load_asset "inits/docs/rules/.gitignore.org")"
      End

      It "[Edge] T-CLI-MAINI-64: Should: keep an existing session.json on --force"
        printf '%s\n' '{"active":"keep-me"}' >"${DECKRD_LOCAL_DATA}/session.json"
        When run bash "$SCRIPT" myapp webapp --force
        The status should equal 0
        The stderr should include "Session preserved"
        The contents of file "${DECKRD_LOCAL_DATA}/session.json" should equal '{"active":"keep-me"}'
      End
    End

    Describe "When: an installed asset was deleted"
      It "[Edge] T-CLI-MAINI-42: Should: copy the missing file again without notifying rules updates"
        rm "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The stderr should include "[init/docs] copied: rules/deckrd-rule-workflow.md"
        The stderr should not include "Rules update available"
      End
    End

    Describe "When: arguments are invalid"
      It "[Error] T-CLI-MAINI-38: Should: exit 1 without notifying rules updates for --language cobol"
        make_outdated_install "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md"
        When run bash "$SCRIPT" myapp webapp --language cobol
        The status should equal 1
        The output should be blank
        The stderr should include "Unsupported language"
        The stderr should not include "Rules update available"
      End

      It "[Error] T-CLI-MAINI-65: Should: exit 1 and keep a user-edited asset when --force is given with an invalid language"
        printf '\n# user edit\n' >>"${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md"
        EXPECTED_WORKFLOW="$(cat "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md")"
        When run bash "$SCRIPT" myapp webapp --force --language cobol
        The status should equal 1
        The output should be blank
        The stderr should include "Unsupported language: cobol"
        The contents of file "${DECKRD_DOCS_DIR}/rules/deckrd-rule-workflow.md" should equal "$EXPECTED_WORKFLOW"
      End
    End
  End

  Describe "Given: a local directory path is overridden"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    Describe "When: the path can be created"
      It "[Normal] T-CLI-MAINI-49: Should: exit 0 and create the overridden DECKRD_LOCAL_TEMP directory"
        export DECKRD_LOCAL_TEMP="${DECKRD_TMPDIR}/custom/temp"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The output should be blank
        The stderr should include "Init complete."
        The stderr should not include "Error:"
        The path "${DECKRD_TMPDIR}/custom/temp" should be directory
      End

      It "[Normal] T-CLI-MAINI-56: Should: exit 0, ignore the DECKRD_LOCAL_WORKSPACES override, and install README.md under DECKRD_LOCAL_DATA/workspaces"
        export DECKRD_LOCAL_WORKSPACES="${DECKRD_TMPDIR}/custom/workspaces"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The output should be blank
        The stderr should include "Init complete."
        The stderr should not include "Error:"
        The path "${DECKRD_LOCAL_DATA}/workspaces" should be directory
        The path "${DECKRD_LOCAL_DATA}/workspaces/README.md" should be file
        The path "${DECKRD_TMPDIR}/custom/workspaces" should not be exist
      End
    End

    Describe "When: an asset source directory is missing"
      It "[Edge] T-CLI-MAINI-59: Should: report a missing source directory, create the destination, and continue"
        export CLAUDE_RULES_SRC_DIR="${DECKRD_TMPDIR}/no-such-src"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 0
        The output should be blank
        The stderr should include "[init/claude-rules] source not found, skipping: ${DECKRD_TMPDIR}/no-such-src"
        The stderr should not include "[init/claude-rules] done:"
        The stderr should include "[init/deckrd-rules-index] copied: deckrd-rules-index.md"
        The stderr should include "Init complete."
        The path "${CLAUDE_RULES_DIR}" should be directory
      End
    End

    Describe "When: the path is under a regular file"
      _create_blocker() { : >"${DECKRD_TMPDIR}/blocker"; }
      Before "_create_blocker"

      It "[Error] T-CLI-MAINI-50: Should: exit 1 and report DECKRD_LOCAL_TEMP when it cannot be created"
        export DECKRD_LOCAL_TEMP="${DECKRD_TMPDIR}/blocker/temp"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 1
        The output should be blank
        The stderr should include "Error:"
        The stderr should include "${DECKRD_TMPDIR}/blocker/temp"
        The stderr should not include "Init complete"
      End

      It "[Error] T-CLI-MAINI-51: Should: exit 1 and report DECKRD_LOCAL_DATA/workspaces when it cannot be created"
        mkdir -p "$DECKRD_LOCAL_DATA"
        : >"${DECKRD_LOCAL_DATA}/workspaces"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 1
        The output should be blank
        The stderr should include "Error:"
        The stderr should include "${DECKRD_LOCAL_DATA}/workspaces"
        The stderr should not include "Init complete"
      End

      It "[Error] T-CLI-MAINI-54: Should: not create workspaces, .project.json, or session.json after DECKRD_LOCAL_TEMP fails"
        export DECKRD_LOCAL_TEMP="${DECKRD_TMPDIR}/blocker/temp"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 1
        The output should be blank
        The stderr should include "Error:"
        The path "${DECKRD_LOCAL_WORKSPACES}" should not be exist
        The path "${DECKRD_LOCAL_DATA}/.project.json" should not be exist
        The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
      End

      It "[Error] T-CLI-MAINI-60: Should: exit 1 and report the destination when the source is missing and the destination cannot be created"
        export CLAUDE_RULES_SRC_DIR="${DECKRD_TMPDIR}/no-such-src"
        export CLAUDE_RULES_DIR="${DECKRD_TMPDIR}/blocker/claude-rules"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 1
        The output should be blank
        The stderr should include "Error: failed to create directory: ${DECKRD_TMPDIR}/blocker/claude-rules"
        The stderr should not include "source not found"
        The stderr should not include "Init complete"
        The path "${DECKRD_LOCAL_DATA}/.project.json" should not be exist
      End

      It "[Error] T-CLI-MAINI-89: Should: exit 1 and not create session.json when .project.json cannot be written"
        export PROJECT_FILE="${DECKRD_TMPDIR}/blocker/.project.json"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 1
        The output should be blank
        The stderr should include "Init complete."
        The stderr should include "Error: write_project: failed to write: ${PROJECT_FILE}"
        The stderr should not include "Session created"
        The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
      End
    End

    Describe "When: the path itself is an existing regular file"
      It "[Edge] T-CLI-MAINI-53: Should: exit 1 and report DECKRD_LOCAL_TEMP when it is a regular file"
        : >"${DECKRD_TMPDIR}/tempfile"
        export DECKRD_LOCAL_TEMP="${DECKRD_TMPDIR}/tempfile"
        When run bash "$SCRIPT" myapp webapp
        The status should equal 1
        The output should be blank
        The stderr should include "Error:"
        The stderr should include "${DECKRD_TMPDIR}/tempfile"
        The stderr should not include "Init complete"
      End
    End

    Describe "When: copying an asset into the path fails"
      # Fake cp: fails only for workspaces/README.md, delegates everything else to the real cp
      _create_fake_cp() {
        local real_cp
        real_cp="$(command -v cp)"
        mkdir -p "${DECKRD_TMPDIR}/fakebin"
        cat >"${DECKRD_TMPDIR}/fakebin/cp" <<EOF
#!/usr/bin/env bash
case "\${!#}" in
*/workspaces/README.md) exit 1 ;;
esac
exec "${real_cp}" "\$@"
EOF
        chmod +x "${DECKRD_TMPDIR}/fakebin/cp"
      }
      Before "_create_fake_cp"

      It "[Error] T-CLI-MAINI-52: Should: exit 1 and report the destination file when cp fails"
        When run env PATH="${DECKRD_TMPDIR}/fakebin:${PATH}" bash "$SCRIPT" myapp webapp
        The status should equal 1
        The output should be blank
        The stderr should include "Error:"
        The stderr should include "${DECKRD_LOCAL_DATA}/workspaces/README.md"
        The stderr should not include "[init/local-deckrd] copied: workspaces/README.md"
        The stderr should not include "Init complete"
      End
    End
  End

  Describe "Given: neither DECKRD_DOCS nor DECKRD_DOCS_DIR is set"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-92: Should: report each docs asset once and deploy them under docs/.deckrd"
      When call _copied_docs_lines
      The output should equal "$(_docs_asset_files)"
      The value "$(_files_under "${DECKRD_TMPDIR}/docs/.deckrd")" should equal "$(_docs_asset_files)"
    End
  End

  Describe "Given: DECKRD_DOCS points at another directory inside the project"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Normal] T-CLI-MAINI-93: Should: deploy README.md and .gitignore there and rules under docs/.deckrd/rules"
      When run env DECKRD_DOCS=documents/deckrd bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete."
      The value "$(_files_under "${DECKRD_TMPDIR}/documents/deckrd")" should equal "$(printf '%s
' .gitignore README.md)"
      The value "$(_files_under "${DECKRD_TMPDIR}/docs/.deckrd/rules")" should equal "$(_rules_asset_files)"
      The path "${DECKRD_TMPDIR}/documents/deckrd/rules" should not be exist
    End
  End

  Describe "Given: docs/.deckrd/rules is a symlink to a copy of its asset source"
    Skip if "symlinks are unsupported" _rules_symlink_unsupported
    Before "_link_rules_to_asset_copy"
    After "_remove_asset_copy"

    It "[Error] T-CLI-MAINI-94: Should: exit 0 and write no rule into the source with --force and another docs directory"
      When run env DECKRD_DOCS=documents/deckrd bash "$SCRIPT" myapp webapp --force
      The status should equal 0
      The stderr should include "Init complete."
      The stderr should not include "copied: rules/"
      The value "$(diff -r "${ASSETS_DIR}/inits/docs/rules" "${INITS_DIR}/docs/rules" 2>&1)" should be blank
      The path "${DECKRD_TMPDIR}/documents/deckrd/rules" should not be exist
    End
  End

  Describe "Given: DECKRD_DOCS_DIR is outside PROJECT_ROOT"
    Before "_setup_external_docs"
    After "_teardown_external_docs"

    It "[Edge] T-CLI-MAINI-95: Should: deploy README.md and .gitignore there and rules under docs/.deckrd/rules"
      When run env -u DECKRD_DOCS DECKRD_DOCS_DIR="$EXTERNAL_DOCS_DIR" bash "$SCRIPT" myapp webapp
      The status should equal 0
      The stderr should include "Init complete."
      The value "$(_files_under "$EXTERNAL_DOCS_DIR")" should equal "$(printf '%s
' .gitignore README.md)"
      The value "$(_files_under "${DECKRD_TMPDIR}/docs/.deckrd/rules")" should equal "$(_rules_asset_files)"
      The path "${EXTERNAL_DOCS_DIR}/rules" should not be exist
    End
  End

  Describe "Given: DECKRD_DOCS starts with an unexpanded ~"
    Before "setup_deckrd_tmpdir"
    After "teardown_deckrd_tmpdir"

    It "[Error] T-CLI-MAINI-91: Should: exit 1 with the error on stderr and create nothing"
      When run env -u DECKRD_DOCS_DIR PROJECT_ROOT="$DECKRD_TMPDIR" DECKRD_DOCS='~/notes' bash "$SCRIPT" myapp webapp
      The status should equal 1
      The output should be blank
      The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~/notes'
      The path "${DECKRD_TMPDIR}/~" should not be exist
      The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
    End
  End

End
