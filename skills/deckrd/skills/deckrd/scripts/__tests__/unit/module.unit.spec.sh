#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/unit/module.unit.spec.sh
# @(#) : BDD unit tests for module.sh (module directory management)
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_SCRIPTS_DIR}/module.sh"

# Helper: setup tmpdir and create .project.json with project name "my-project"
setup_deckrd_tmpdir_with_project() {
  setup_deckrd_tmpdir
  write_project_fixture '{"project":"my-project","project_type":"feature","language":"shell","ai_model":"sonnet","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}'
}

# Helpers: make the frontmatter reader fail to run (fm_read_scalar honors $AWK).
# Works on every platform, unlike removing read permission
# shellcheck disable=SC2329
break_frontmatter_reader() { export AWK="${DECKRD_TMPDIR}/no-such-awk"; }
# shellcheck disable=SC2329
restore_frontmatter_reader() { unset AWK; }

# Helper: succeed when chmod cannot block reading (root, or Windows file systems)
# shellcheck disable=SC2329
chmod_cannot_block_read() {
  local dir status=1
  dir="$(make_spec_tmpdir)"
  : >"${dir}/probe"
  chmod 000 "${dir}/probe"
  if { : <"${dir}/probe"; } 2>/dev/null; then status=0; fi
  rm -rf "$dir"
  return "$status"
}

# Helper: succeed when chmod cannot block writing (root, or Windows file systems)
# shellcheck disable=SC2329
chmod_cannot_block_write() {
  local dir status=1
  dir="$(make_spec_tmpdir)"
  : >"${dir}/probe"
  chmod 444 "${dir}/probe"
  if { : >>"${dir}/probe"; } 2>/dev/null; then status=0; fi
  rm -rf "$dir"
  return "$status"
}

# Helper: succeed when chmod does not change the reported mode (Windows file systems)
# shellcheck disable=SC2329
chmod_has_no_effect() {
  local dir status=1
  dir="$(make_spec_tmpdir)"
  : >"${dir}/probe"
  chmod 600 "${dir}/probe"
  [[ $(stat -c %a "${dir}/probe") == 600 ]] || status=0
  rm -rf "$dir"
  return "$status"
}

# Helper: make only the awk call that builds the new content of module.md fail
# shellcheck disable=SC2329
stub_failing_rewrite() {
  awk() {
    [[ $* != *'ENVIRON["SCOPE"]'* ]] || return 1
    command awk "$@"
  }
}

# Helper: source module.sh to test its functions
source_module_script() { . "$SCRIPT"; }

# Helper: source module.sh with validate_env stubbed out
load_module_functions() {
  # shellcheck disable=SC2329
  validate_env() { return 0; }
  export -f validate_env

  source_module_script
}

# Helper: succeed when session.json still matches the pristine copy
# shellcheck disable=SC2329
session_unchanged() { cmp -s "${DECKRD_TMPDIR}/session.orig.json" "${DECKRD_LOCAL_DATA}/session.json"; }

# ============================================================================
# module.sh
# ============================================================================

Describe "module.sh"

  Describe "T-CLI-MOD: argument handling and directory creation in module.sh"

    # --------------------------------------------------------------------------
    # Given: no arguments provided
    # --------------------------------------------------------------------------

    # --------------------------------------------------------------------------
    # Given: --help option provided
    # --------------------------------------------------------------------------

    # --------------------------------------------------------------------------
    # Given: unknown option provided
    # --------------------------------------------------------------------------

    # --------------------------------------------------------------------------
    # Given: more than one module path provided
    # --------------------------------------------------------------------------

    # --------------------------------------------------------------------------
    # Given: a value attached to a flag option
    # --------------------------------------------------------------------------

    # --------------------------------------------------------------------------
    # Given: valid legacy format argument (<namespace>/<module>)
    # --------------------------------------------------------------------------

    Describe "Given: valid legacy format argument (<namespace>/<module>)"
      Before "setup_deckrd_tmpdir"
      After "teardown_deckrd_tmpdir"

      Describe "When: run with 'my-ns/my-mod'"
        It "[Normal] T-CLI-MOD-04: Should: exit with status 0, create all module directories, skip .project.json, and output 'Session updated'"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should equal 0
          The output should include "my-ns/my-mod"
          The output should include "requirements"
          The output should include "specifications"
          The output should include "implementation"
          The output should include "tasks"
          The output should include "workspaces"
          The output should include "Session updated"
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/specifications" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/implementation" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/tasks" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/.project.json" should not be exist
        End
      End

      Describe "When: run with uppercase 'MyNS/MyMod'"
        It "[Edge] T-CLI-MOD-05: Should: exit with status 1 and output 'invalid characters' error"
          When run bash "$SCRIPT" MyNS/MyMod
          The status should eq 1
          The stderr should include "invalid characters"
        End
      End
    End

  # --------------------------------------------------------------------------
  # Given: invalid legacy format argument
  # --------------------------------------------------------------------------

    # --------------------------------------------------------------------------
    # Given: create subcommand with <namespace>/<module> format
    # --------------------------------------------------------------------------

    Describe "Given: create subcommand with <namespace>/<module> format"
      Before "setup_deckrd_tmpdir"
      After "teardown_deckrd_tmpdir"

      Describe "When: run 'create my-ns/my-mod'"
        It "[Normal] T-CLI-MOD-11: Should: exit with status 0, create module dirs, and output 'Session updated'"
          When run bash "$SCRIPT" create my-ns/my-mod
          The status should equal 0
          The output should include "my-ns/my-mod"
          The output should include "Session updated"
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/specifications" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/.project.json" should not be exist
        End
      End
    End

    # --------------------------------------------------------------------------
    # Given: create subcommand with <module> format (namespace from .project.json or the git root directory name)
    # --------------------------------------------------------------------------

    Describe "Given: create subcommand with <module> format"
      Before "setup_deckrd_tmpdir"
      After "teardown_deckrd_tmpdir"

      Describe "When: run 'create my-feature'"
        It "[Normal] T-CLI-MOD-13: Should: exit with status 0 and output 'my-feature'"
          When run bash "$SCRIPT" create my-feature
          The status should equal 0
          The output should include "my-feature"
        End
      End
    End

    # --------------------------------------------------------------------------
    # Given: only DECKRD_DOCS points at the docs directory
    # --------------------------------------------------------------------------

    # PROJECT_ROOT is sandboxed too: if DECKRD_DOCS were ignored, the default must not hit the repository
    Describe "Given: only DECKRD_DOCS points at the docs directory"
      Before "setup_deckrd_tmpdir"
      After "teardown_deckrd_tmpdir"

      Describe "When: run with 'my-ns/my-mod'"
        It "[Normal] T-CLI-MOD-17: Should: create the module under DECKRD_DOCS"
          When run env -u DECKRD_DOCS_DIR PROJECT_ROOT="$DECKRD_TMPDIR" DECKRD_DOCS="${DECKRD_TMPDIR}/custom-docs" bash "$SCRIPT" my-ns/my-mod
          The status should equal 0
          The output should include "Session updated"
          The path "${DECKRD_TMPDIR}/custom-docs/my-ns/my-mod/requirements" should be directory
          The path "${DECKRD_TMPDIR}/docs/.deckrd/my-ns" should not be exist
        End
      End
    End

    # --------------------------------------------------------------------------
    # Given: session.json registers a module whose directory is absent under DECKRD_DOCS_DIR
    # --------------------------------------------------------------------------

    Describe "Given: a session.json entry for a module without a directory under the docs directory"
      # Helpers: session.json with workflow progress for my-ns/my-mod, plus a pristine copy to compare
      # shellcheck disable=SC2329
      setup_registered_without_dir() {
        setup_deckrd_tmpdir
        printf '%s\n' '{"active":"other/mod","modules":{"my-ns/my-mod":{"current_step":"spec","completed":["module","req"],"documents":{"req":"r.md"},"test_scope":"MM"}}}' \
          >"${DECKRD_LOCAL_DATA}/session.json"
        cp "${DECKRD_LOCAL_DATA}/session.json" "${DECKRD_TMPDIR}/session.orig.json"
      }
      Before "setup_registered_without_dir"
      After "teardown_deckrd_tmpdir"

      # Helper: overwrite session.json and the pristine copy session_unchanged compares with
      # shellcheck disable=SC2329
      replace_registered_session() {
        write_session_fixture "$1"
        cp "${DECKRD_LOCAL_DATA}/session.json" "${DECKRD_TMPDIR}/session.orig.json"
      }

      Describe "When: run with the module path and no --force"
        It "[Error] T-CLI-MOD-18: Should: leave session.json byte-identical"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should be failure
          The output should be defined
          The stderr should be defined
          Assert session_unchanged
        End

        It "[Error] T-CLI-MOD-19: Should: name the searched directory in stderr"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should be failure
          The stderr should include "${DECKRD_DOCS_DIR}/my-ns/my-mod"
        End

        It "[Error] T-CLI-MOD-20: Should: say in stderr that --force re-initializes"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should be failure
          The stderr should include "--force to re-initialize"
        End

        It "[Error] T-CLI-MOD-21: Should: create no module directory when session.json cannot be parsed"
          replace_registered_session 'not json'
          When run bash "$SCRIPT" my-ns/my-mod
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: cannot read session: ${DECKRD_LOCAL_DATA}/session.json"
          The path "${DECKRD_DOCS_DIR}/my-ns" should not be exist
          Assert session_unchanged
        End

        It "[Edge] T-CLI-MOD-26: Should: treat a modules value that is not an object as unreadable"
          replace_registered_session '{"modules":[]}'
          When run bash "$SCRIPT" my-ns/my-mod
          The status should equal 1
          The stderr should include "Error: cannot read session: ${DECKRD_LOCAL_DATA}/session.json"
          The path "${DECKRD_DOCS_DIR}/my-ns" should not be exist
          Assert session_unchanged
        End

        It "[Error] T-CLI-MOD-22: Should: refuse the create subcommand too, leaving session.json byte-identical"
          When run bash "$SCRIPT" create my-ns/my-mod
          The status should be failure
          The stderr should include "--force to re-initialize"
          Assert session_unchanged
        End

        It "[Edge] T-CLI-MOD-23: Should: create neither the module directory nor module.md"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should be failure
          The stderr should be defined
          The path "${DECKRD_DOCS_DIR}/my-ns" should not be exist
        End
      End

      Describe "When: run with --force"
        It "[Normal] T-CLI-MOD-24: Should: create the directory and reset the entry"
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 0
          The output should include "Session updated"
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements" should be directory
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"current_step":"module"'
        End

        It "[Edge] T-CLI-MOD-27: Should: skip the registration check on an unreadable session and fail at the write"
          replace_registered_session 'not json'
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 1
          The stderr should include "Error: update_session: failed to write: ${DECKRD_LOCAL_DATA}/session.json"
          The stderr should not include "cannot read session"
          The output should not include "Session updated"
          Assert session_unchanged
        End
      End

      Describe "When: run with a module the session does not register"
        It "[Normal] T-CLI-MOD-25: Should: create the new module"
          When run bash "$SCRIPT" my-ns/new-mod
          The status should equal 0
          The output should include "Session updated"
          The path "${DECKRD_DOCS_DIR}/my-ns/new-mod/requirements" should be directory
        End
      End
    End

    # --------------------------------------------------------------------------
    # Given: module.sh is sourced instead of executed
    # --------------------------------------------------------------------------

    Describe "Given: module.sh is sourced instead of executed"
      # Mock: make validate_env fail loudly so that running it at source time is detected
      # shellcheck disable=SC2329
      mock_validate_env_must_not_run() {
        validate_env() { echo "validate_env must not run on source" >&2; return 1; }
        export -f validate_env
      }
      # shellcheck disable=SC2329
      unmock_validate_env_must_not_run() {
        unset -f validate_env
      }
      Before "setup_deckrd_tmpdir" "mock_validate_env_must_not_run"
      After "unmock_validate_env_must_not_run" "teardown_deckrd_tmpdir"

      Describe "When: source module.sh"
        It "[Normal] T-CLI-MOD-15: Should: return status 0 without running main or printing anything"
          When run source "$SCRIPT"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End
  End

  # --------------------------------------------------------------------------
  # derive_test_scope
  # --------------------------------------------------------------------------

  Describe "T-CLI-DTS: derive_test_scope"

    Before "load_module_functions"
    Before "init_vars"

    Describe "Given: module name containing a word separator"
      Parameters
        "is-collection" "IC"
        "chat-log-normalize" "CLN"
        "a-b-c-d-e-f" "ABCD"
        "foo_bar" "FB"
      End

      Describe "When: call derive_test_scope"
        It "[Normal] T-CLI-DTS-01: Should: exit with status 0 and output the uppercased word initials truncated to 4 characters"
          When call derive_test_scope "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: module name without a word separator"
      Parameters
        "libs" "LIB"
        "runners" "RUN"
        "subcommands" "SUB"
        "cli" "CLI"
        "normalize" "NOR"
      End

      Describe "When: call derive_test_scope"
        It "[Normal] T-CLI-DTS-02: Should: exit with status 0 and output the first 3 characters uppercased"
          When call derive_test_scope "$1"
          The status should equal 0
          The output should equal "$2"
        End
      End
    End

    Describe "Given: module name whose derived scope is shorter than 2 characters"
      Describe "When: call derive_test_scope with 'a'"
        It "[Error] T-CLI-DTS-03: Should: exit with status 1 and output an error to stderr"
          When call derive_test_scope "a"
          The status should equal 1
          The stderr should include "Error"
          The stderr should include "'a'"
          The output should equal ""
        End
      End
    End

    Describe "Given: single word module name with only 2 characters"
      Describe "When: call derive_test_scope with 'ab'"
        It "[Edge] T-CLI-DTS-04: Should: exit with status 0 and output the 2 available characters uppercased"
          When call derive_test_scope "ab"
          The status should equal 0
          The output should equal "AB"
        End
      End
    End
  End

  # --------------------------------------------------------------------------
  # derive_test_scope: separator and length boundaries
  # --------------------------------------------------------------------------

  Describe "T-CLI-DTB: derive_test_scope boundaries"
    Before "source_module_script"

    Describe "Given: separators at the edges, repeated, or at the word limit"
      Parameters
        "01" "a-b" "AB"
        "02" "a--b" "AB"
        "03" "-ab-cd" "AC"
        "04" "a_b-c" "ABC"
        "05" "a-b-c-d" "ABCD"
        "06" "abcd" "ABC"
      End

      It "[Edge] T-CLI-DTB-01-$1: '$2' -> $3"
        When call derive_test_scope "$2"
        The status should equal 0
        The output should equal "$3"
      End
    End

    Describe "Given: fewer than 2 derivable characters"
      Parameters
        "01" ""
        "02" "-"
        "03" "ab-"
      End

      It "[Error] T-CLI-DTB-02-$1: '$2' -> status 1, error on stderr"
        When call derive_test_scope "$2"
        The status should equal 1
        The stderr should include "cannot derive a test scope"
        The output should equal ""
      End
    End
  End

  # --------------------------------------------------------------------------
  # resolve_prog / require_unregistered: empty and unreadable inputs
  # --------------------------------------------------------------------------

  Describe "T-CLI-RPR: resolve_prog"
    Before "setup_deckrd_tmpdir" "source_module_script" "args_init"
    After "teardown_deckrd_tmpdir"

    Describe "Given: no --prog and a .project.json without a usable prog"
      Parameters
        "01" '{}'
        "02" '{"prog":""}'
        "03" 'not json'
        "04" ''
      End

      It "[Edge] T-CLI-RPR-01-$1: content '$2' -> status 0, prints nothing, no stderr"
        write_project_fixture "$2"
        When call resolve_prog
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "Given: a .project.json with prog go"
      It "[Normal] T-CLI-RPR-03: no --prog -> status 0, prints go"
        write_project_fixture '{"prog":"go"}'
        When call resolve_prog
        The status should equal 0
        The output should equal "go"
      End

      It "[Normal] T-CLI-RPR-04: --prog rust -> status 0, prints rust"
        write_project_fixture '{"prog":"go"}'
        OPTIONS[prog]="rust"
        When call resolve_prog
        The status should equal 0
        The output should equal "rust"
      End

      It "[Normal] T-CLI-RPR-05: reads through the session library, with no jq call of its own"
        When call declare -f resolve_prog
        The output should include "session_stored_prog"
        The output should not include "jq"
      End

      It "[Normal] T-CLI-RPR-06: leaves .project.json byte-identical"
        write_project_fixture '{"prog":"go","x":[1]}'
        cp "${DECKRD_LOCAL_DATA}/.project.json" "${DECKRD_TMPDIR}/project.orig.json"
        When call resolve_prog
        The status should equal 0
        The output should equal "go"
        Assert cmp -s "${DECKRD_TMPDIR}/project.orig.json" "${DECKRD_LOCAL_DATA}/.project.json"
      End
    End

    Describe "Given: no --prog and no .project.json"
      It "[Edge] T-CLI-RPR-07: status 0, prints nothing, no stderr"
        When call resolve_prog
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "Given: no --prog and a .project.json that is a directory"
      It "[Error] T-CLI-RPR-08: status 0, prints nothing, no stderr"
        mkdir -p "${DECKRD_LOCAL_DATA}/.project.json"
        When call resolve_prog
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End
    End

    Describe "Given: --prog padded with whitespace"
      It "[Error] T-CLI-RPR-02: ' go ' -> status 1, Unsupported language"
        OPTIONS[prog]=" go "
        When call resolve_prog
        The status should equal 1
        The stderr should include "Unsupported language"
        The output should equal ""
      End
    End
  End

  Describe "T-CLI-RQU: require_unregistered"
    Before "setup_deckrd_tmpdir" "source_module_script" "init_vars"
    After "teardown_deckrd_tmpdir"

    Describe "Given: a session.json with no module entries"
      Parameters
        "01" ''
        "02" '{}'
        "03" '{"modules":{}}'
      End

      It "[Edge] T-CLI-RQU-01-$1: content '$2' -> status 0, no stderr"
        printf '%s' "$2" >"$SESSION_FILE"
        When call require_unregistered "my-ns/my-mod" false
        The status should equal 0
        The stderr should equal ""
        The output should equal ""
        The contents of file "$SESSION_FILE" should equal "$2"
      End
    End

    Describe "Given: a session.json and a stubbed kv_has"
      It "[Normal] T-CLI-RQU-02: kv_has returns 1 -> status 0, no output, asked for the path under modules"
        write_session_fixture '{"modules":{"my-ns/my-mod":{}}}'
        stub_kv_has 1
        When call require_unregistered "my-ns/my-mod" false
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
        The variable _KV_HAS_ARGS should equal "${SESSION_FILE} my-ns/my-mod modules"
      End

      It "[Error] T-CLI-RQU-03: kv_has returns 0 -> status 1, stderr says the module is registered and names --force"
        write_session_fixture '{"modules":{}}'
        stub_kv_has 0
        When call require_unregistered "my-ns/my-mod" false
        The status should equal 1
        The stderr should include "Error: module my-ns/my-mod is registered in ${SESSION_FILE} but has no directory: ${DECKRD_DOCS_DIR}/my-ns/my-mod"
        The stderr should include "use --force to re-initialize (resets its progress)"
      End

      It "[Error] T-CLI-RQU-04: kv_has returns 2 -> status 1, stderr says the session cannot be read"
        write_session_fixture '{"modules":{}}'
        stub_kv_has 2
        When call require_unregistered "my-ns/my-mod" false
        The status should equal 1
        The stderr should include "Error: cannot read session: ${SESSION_FILE}"
      End

      It "[Edge] T-CLI-RQU-05: force true on a registered module -> status 0, no output"
        write_session_fixture '{"modules":{"my-ns/my-mod":{}}}'
        When call require_unregistered "my-ns/my-mod" true
        The status should equal 0
        The output should equal ""
        The stderr should equal ""
      End
    End
  End

  # --------------------------------------------------------------------------
  # validate_and_normalize
  # --------------------------------------------------------------------------

  Describe "T-CLI-VAN: validate_and_normalize"

    Before "load_module_functions"
    Before "init_vars"

    Describe "Given: a well-formed <namespace>/<module> path"
      Describe "When: call validate_and_normalize with 'my-ns/my-mod'"
        It "[Normal] T-CLI-VAN-01: Should: return status 0 and output the path unchanged"
          When call validate_and_normalize "my-ns/my-mod"
          The status should equal 0
          The output should equal "my-ns/my-mod"
        End
      End

      Describe "When: call validate_and_normalize with the shortest path 'a/b'"
        It "[Edge] T-CLI-VAN-07: Should: return status 0 and output 'a/b'"
          When call validate_and_normalize "a/b"
          The status should equal 0
          The output should equal "a/b"
        End
      End

      Describe "When: call validate_and_normalize with a digit in the module name 'deckrd/oauth2'"
        It "[Normal] T-CLI-VAN-10: Should: return status 0 and output 'deckrd/oauth2'"
          When call validate_and_normalize "deckrd/oauth2"
          The status should equal 0
          The output should equal "deckrd/oauth2"
        End
      End

      Describe "When: call validate_and_normalize with a digit in the namespace 'ns2/mod'"
        It "[Normal] T-CLI-VAN-11: Should: return status 0 and output 'ns2/mod'"
          When call validate_and_normalize "ns2/mod"
          The status should equal 0
          The output should equal "ns2/mod"
        End
      End

      Describe "When: call validate_and_normalize with the shortest module ending in a digit 'a/b1'"
        It "[Edge] T-CLI-VAN-13: Should: return status 0 and output 'a/b1'"
          When call validate_and_normalize "a/b1"
          The status should equal 0
          The output should equal "a/b1"
        End
      End
    End

    Describe "Given: a path without a slash"
      Describe "When: call validate_and_normalize with 'no-path'"
        It "[Error] T-CLI-VAN-02: Should: return status 1 and output a format error to stderr"
          When call validate_and_normalize "no-path"
          The status should equal 1
          The stderr should include "Path must be in format <namespace>/<module>"
          The output should equal ""
        End
      End

      Describe "When: call validate_and_normalize inside a caller that handles the failure"
        caller_continues() {
          validate_and_normalize "no-path" || echo "continued"
        }

        It "[Error] T-CLI-VAN-08: Should: return to the caller instead of exiting the shell"
          When call caller_continues
          The status should equal 0
          The output should include "continued"
          The stderr should include "Path must be in format"
        End
      End
    End

    Describe "Given: a path with an empty part"
      Describe "When: call validate_and_normalize with '/my-mod' (empty namespace)"
        It "[Error] T-CLI-VAN-03: Should: return status 1 and output an empty-part error to stderr"
          When call validate_and_normalize "/my-mod"
          The status should equal 1
          The stderr should include "namespace and module must not be empty"
          The output should equal ""
        End
      End

      Describe "When: call validate_and_normalize with 'my-ns/' (empty module)"
        It "[Edge] T-CLI-VAN-06: Should: return status 1 and output an empty-part error to stderr"
          When call validate_and_normalize "my-ns/"
          The status should equal 1
          The stderr should include "namespace and module must not be empty"
          The output should equal ""
        End
      End
    End

    Describe "Given: a path containing uppercase characters"
      Describe "When: call validate_and_normalize with 'MyNS/my-mod'"
        It "[Error] T-CLI-VAN-04: Should: return status 1 and report the invalid namespace"
          When call validate_and_normalize "MyNS/my-mod"
          The status should equal 1
          The stderr should include "namespace 'MyNS' contains invalid characters"
          The output should equal ""
        End
      End

      Describe "When: call validate_and_normalize with 'my-ns/MyMod'"
        It "[Error] T-CLI-VAN-05: Should: return status 1 and report the invalid module"
          When call validate_and_normalize "my-ns/MyMod"
          The status should equal 1
          The stderr should include "module 'MyMod' contains invalid characters"
          The output should equal ""
        End
      End
    End

    Describe "Given: a namespace with an uppercase letter"
      Describe "When: call validate_and_normalize with 'Abc/mod'"
        It "[Error] T-CLI-VAN-14: Should: return status 1 and report the whole error message"
          When call validate_and_normalize "Abc/mod"
          The status should equal 1
          The stderr should equal "Error: namespace 'Abc' contains invalid characters
  Allowed: a-z, 0-9, hyphen (-), underscore (_), starting with a-z"
          The output should equal ""
        End
      End
    End

    Describe "Given: a caller running under a UTF-8 locale"
      use_utf8_locale() { export LC_ALL=en_US.UTF-8; }
      Before "use_utf8_locale"

      Describe "When: call validate_and_normalize with a non-ASCII letter in the module name"
        It "[Edge] T-CLI-VAN-12: Should: return status 1 and report the invalid module"
          When call validate_and_normalize $'ns/mod\xc3\xa9'
          The status should equal 1
          The stderr should include "contains invalid characters"
          The output should equal ""
        End
      End
    End

    Describe "Given: a path that is empty, padded, or has extra parts"
      Parameters
        "01" ""
        "02" "/"
        "03" "a//b"
        "04" "a/b/c"
        "05" " my-ns/my-mod"
        "06" "my-ns/my-mod "
        "07" "my-ns/ "
        "08" "-a/b"
        "09" "a/1b"
        "10" "ns/2fa"
        "11" "2ns/mod"
        "12" "ns/a.b"
        "13" "ns/Mod"
      End

      It "[Edge] T-CLI-VAN-09-$1: '$2' -> status 1, error on stderr, no output"
        When call validate_and_normalize "$2"
        The status should equal 1
        The stderr should include "Error:"
        The output should equal ""
      End
    End
  End

  # --------------------------------------------------------------------------
  # validate_and_normalize_with_fallback
  # --------------------------------------------------------------------------

  Describe "T-CLI-VNF: validate_and_normalize_with_fallback"

    Before "load_module_functions"
    Before "init_vars"

    # Mock: override _get_default_ns after source to return the default namespace 'proj'
    mock_default_ns_resolves() {
      # shellcheck disable=SC2329
      _get_default_ns() { echo "proj"; }
    }

    Describe "Given: a <namespace>/<module> path"
      Describe "When: call validate_and_normalize_with_fallback with 'my-ns/my-mod'"
        It "[Normal] T-CLI-VNF-01: Should: return status 0 and output the path unchanged"
          When call validate_and_normalize_with_fallback "my-ns/my-mod"
          The status should equal 0
          The output should equal "my-ns/my-mod"
        End
      End

      Describe "When: call validate_and_normalize_with_fallback with 'MyNS/my-mod'"
        It "[Error] T-CLI-VNF-04: Should: return status 1 and report the invalid namespace"
          When call validate_and_normalize_with_fallback "MyNS/my-mod"
          The status should equal 1
          The stderr should include "namespace 'MyNS' contains invalid characters"
          The output should equal ""
        End
      End
    End

    Describe "Given: a <module>-only path and a resolvable default namespace"
      # Mock: override _get_default_ns after source to return the default namespace 'proj'
      Before "mock_default_ns_resolves"

      Describe "When: call validate_and_normalize_with_fallback with 'my-feature'"
        It "[Normal] T-CLI-VNF-02: Should: return status 0 and output the path prefixed with the default namespace"
          When call validate_and_normalize_with_fallback "my-feature"
          The status should equal 0
          The output should equal "proj/my-feature"
        End
      End

      Describe "When: call validate_and_normalize_with_fallback with 'MyFeature'"
        It "[Edge] T-CLI-VNF-05: Should: return status 1 and report the invalid module after the namespace is filled in"
          When call validate_and_normalize_with_fallback "MyFeature"
          The status should equal 1
          The stderr should include "module 'MyFeature' contains invalid characters"
          The output should equal ""
        End
      End
    End

    Describe "Given: an empty or padded <module>-only value"
      Before "mock_default_ns_resolves"

      Parameters
        "01" ""
        "02" " my-feature"
        "03" "my-feature "
      End

      It "[Edge] T-CLI-VNF-07-$1: '$2' -> status 1, error on stderr, no output"
        When call validate_and_normalize_with_fallback "$2"
        The status should equal 1
        The stderr should include "Error:"
        The output should equal ""
      End
    End

    Describe "Given: a <module>-only path and an unresolvable default namespace"
      # Mock: override _get_default_ns after source to return a resolution failure
      mock_default_ns_fails() {
        # shellcheck disable=SC2329
        _get_default_ns() {
          echo "Error: Cannot determine default namespace" >&2
          return 1
        }
      }
      Before "mock_default_ns_fails"

      Describe "When: call validate_and_normalize_with_fallback with 'my-feature'"
        It "[Error] T-CLI-VNF-03: Should: return status 1 and output nothing"
          When call validate_and_normalize_with_fallback "my-feature"
          The status should equal 1
          The output should equal ""
          The stderr should include "Cannot determine default namespace"
        End
      End

      Describe "When: call validate_and_normalize_with_fallback inside a caller that handles the failure"
        caller_continues_vnf() {
          validate_and_normalize_with_fallback "my-feature" || echo "continued"
        }

        It "[Error] T-CLI-VNF-06: Should: return to the caller instead of exiting the shell"
          When call caller_continues_vnf
          The status should equal 0
          The output should include "continued"
          The stderr should include "Cannot determine default namespace"
        End
      End
    End
  End

  # --------------------------------------------------------------------------
  # create_module_dirs
  # --------------------------------------------------------------------------

  Describe "T-CLI-CMD: create_module_dirs"

    Before "setup_deckrd_tmpdir" "load_module_functions"
    Before "init_vars"
    After "teardown_deckrd_tmpdir"

    Describe "Given: the module directory does not exist"
      Describe "When: call create_module_dirs with 'my-ns/my-mod' and force=false"
        It "[Normal] T-CLI-CMD-01: Should: return status 0 and create every module subdirectory"
          When call create_module_dirs "my-ns/my-mod" false
          The status should equal 0
          The output should include "Initializing module: my-ns/my-mod"
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/specifications" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/implementation" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/tasks" should be directory
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces" should be directory
        End
      End

      Describe "When: call create_module_dirs with 'my-ns/my-mod' and force=true"
        It "[Edge] T-CLI-CMD-05: Should: return status 0 and create the module as if force were false"
          When call create_module_dirs "my-ns/my-mod" true
          The status should equal 0
          The output should include "Initializing module: my-ns/my-mod"
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces" should be directory
        End
      End
    End

    Describe "Given: the module directory already exists"
      # shellcheck disable=SC2329
      setup_existing_module_dir() {
        mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod"
      }
      Before "setup_existing_module_dir"

      Describe "When: call create_module_dirs with 'my-ns/my-mod' and force=true"
        It "[Normal] T-CLI-CMD-02: Should: return status 0 and re-initialize the module"
          When call create_module_dirs "my-ns/my-mod" true
          The status should equal 0
          The output should include "Initializing module: my-ns/my-mod"
        End
      End

      Describe "When: call create_module_dirs with 'my-ns/my-mod' and force=false"
        It "[Error] T-CLI-CMD-03: Should: return status 1 and report the existing directory"
          When call create_module_dirs "my-ns/my-mod" false
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: Module directory already exists: ${DECKRD_DOCS_DIR}/my-ns/my-mod"
          The stderr should include "Use --force to re-initialize."
        End
      End

      Describe "When: call create_module_dirs with 'my-ns/my-mod' and force omitted"
        It "[Edge] T-CLI-CMD-04: Should: return status 1 because an omitted force means false"
          When call create_module_dirs "my-ns/my-mod"
          The status should equal 1
          The stderr should include "Error: Module directory already exists: ${DECKRD_DOCS_DIR}/my-ns/my-mod"
        End
      End

      Describe "When: call create_module_dirs inside a caller that handles the failure"
        caller_continues_cmd() {
          create_module_dirs "my-ns/my-mod" false || echo "continued"
        }

        It "[Error] T-CLI-CMD-06: Should: return to the caller instead of exiting the shell"
          When call caller_continues_cmd
          The status should equal 0
          The output should include "continued"
          The stderr should include "Module directory already exists"
        End
      End
    End

    Describe "Given: the module directory exists and a regular file occupies a subdirectory path"
      # shellcheck disable=SC2329
      setup_blocked_subdir() {
        mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod"
        : >"${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements"
      }
      Before "setup_blocked_subdir"

      Describe "When: call create_module_dirs with force=true inside a caller that handles the failure"
        # call in the same `|| ` context as main (set -e disabled)
        caller_handles_mkdir_failure() {
          create_module_dirs "my-ns/my-mod" true || echo "failed"
        }

        It "[Error] T-CLI-CMD-08: Should: return failure without reporting the subdirectory as created"
          When call caller_handles_mkdir_failure
          The status should equal 0
          The output should include "failed"
          The output should not include "created: requirements/"
          The stderr should include "Error: failed to create directory: ${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements"
        End
      End
    End

    Describe "Given: the module directory already exists and the global force option is true"
      # shellcheck disable=SC2329,SC2034 # OPTIONS is the module.sh global that create_module_dirs must ignore
      setup_existing_module_dir_with_global_force() {
        mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod"
        OPTIONS["force"]=true
      }
      Before "setup_existing_module_dir_with_global_force"

      Describe "When: call create_module_dirs with 'my-ns/my-mod' and force=false"
        It "[Error] T-CLI-CMD-07: Should: return status 1 because only the force argument is honored"
          When call create_module_dirs "my-ns/my-mod" false
          The status should equal 1
          The stderr should include "Module directory already exists"
        End
      End
    End
  End

  # --------------------------------------------------------------------------
  # collect_declared_scopes
  # --------------------------------------------------------------------------

  Describe "T-CLI-CDS: collect_declared_scopes"

    # Helper: create <namespace>/<module>/module.md in a temporary docs directory
    # shellcheck disable=SC2329
    write_module_md() {
      local module_path="$1"
      shift
      mkdir -p "${DECKRD_DOCS_DIR}/${module_path}/workspaces/module"
      printf '%s\n' "$@" >"${DECKRD_DOCS_DIR}/${module_path}/workspaces/module/module.md"
    }

    Before "setup_deckrd_tmpdir" "load_module_functions"
    Before "init_vars"
    After "teardown_deckrd_tmpdir"

    Describe "Given: multiple module.md files declaring test_scope"
      # shellcheck disable=SC2329
      setup_declared_modules() {
        write_module_md "alpha/normalize" "---" "title: normalize" "test_scope: NOR" "---" "" "# normalize"
        write_module_md "bravo/parser" "---" "title: parser" "test_scope: PAR" "---"
      }
      Before "setup_declared_modules"

      Describe "When: call collect_declared_scopes"
        It "[Normal] T-CLI-CDS-01: Should: exit with status 0 and output '<test_scope><TAB><relative module.md path>' per module"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'NOR\talpha/normalize/workspaces/module/module.md\nPAR\tbravo/parser/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is padded with whitespace"
      # shellcheck disable=SC2329
      setup_padded_module() {
        write_module_md "charlie/padded" "---" "test_scope:   PAD   " "---"
      }
      Before "setup_padded_module"

      Describe "When: call collect_declared_scopes"
        It "[Normal] T-CLI-CDS-02: Should: exit with status 0 and output the scope with surrounding whitespace stripped"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'PAD\tcharlie/padded/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md without a test_scope key alongside one that has it"
      # shellcheck disable=SC2329
      setup_mixed_modules() {
        write_module_md "delta/plain" "---" "title: plain" "---" "" "# plain"
        write_module_md "echo/scoped" "---" "test_scope: ECH" "---"
      }
      Before "setup_mixed_modules"

      Describe "When: call collect_declared_scopes"
        It "[Normal] T-CLI-CDS-03: Should: exit with status 0 and output only the module that declares test_scope"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'ECH\techo/scoped/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: no module.md exists under the docs directory"
      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-04: Should: exit with status 0 and output nothing"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: module.md files with test_scope written outside the frontmatter"
      # shellcheck disable=SC2329
      setup_body_text_modules() {
        write_module_md "foxtrot/bodyonly" "---" "title: bodyonly" "---" "" "test_scope: BAD"
        write_module_md "golf/both" "---" "test_scope: GOL" "---" "" "test_scope: BAD"
        write_module_md "hotel/no-frontmatter" "test_scope: BAD" "" "# no frontmatter"
      }
      Before "setup_body_text_modules"

      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-05: Should: exit with status 0 and read test_scope only from the frontmatter"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'GOL\tgolf/both/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is wrapped in double quotes"
      # shellcheck disable=SC2329
      setup_double_quoted_module() {
        write_module_md "india/quoted" "---" 'test_scope: "QDQ"' "---"
      }
      Before "setup_double_quoted_module"

      Describe "When: call collect_declared_scopes"
        It "[Normal] T-CLI-CDS-06: Should: exit with status 0 and output the scope with the surrounding double quotes stripped"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'QDQ\tindia/quoted/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is wrapped in single quotes"
      # shellcheck disable=SC2329
      setup_single_quoted_module() {
        write_module_md "juliett/quoted" "---" "test_scope: 'QSQ'" "---"
      }
      Before "setup_single_quoted_module"

      Describe "When: call collect_declared_scopes"
        It "[Normal] T-CLI-CDS-07: Should: exit with status 0 and output the scope with the surrounding single quotes stripped"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'QSQ\t%s' 'juliett/quoted/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is quoted and padded with whitespace"
      # shellcheck disable=SC2329
      setup_quoted_padded_module() {
        write_module_md "kilo/padded" "---" 'test_scope:   "QPD"   ' "---"
      }
      Before "setup_quoted_padded_module"

      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-08: Should: exit with status 0 and output the scope with both the whitespace and the quotes stripped"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'QPD\tkilo/padded/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value has a trailing double quote only"
      # shellcheck disable=SC2329
      setup_trailing_quote_module() {
        write_module_md "lima/unbalanced" "---" 'test_scope: QTR"' "---"
      }
      Before "setup_trailing_quote_module"

      Describe "When: call collect_declared_scopes"
        It "[Error] T-CLI-CDS-09: Should: exit with status 0 and keep the unmatched trailing quote"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'QTR"\tlima/unbalanced/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value has a leading double quote only"
      # shellcheck disable=SC2329
      setup_leading_quote_module() {
        write_module_md "mike/unbalanced" "---" 'test_scope: "QLD' "---"
      }
      Before "setup_leading_quote_module"

      Describe "When: call collect_declared_scopes"
        It "[Error] T-CLI-CDS-10: Should: exit with status 0 and keep the unmatched leading quote"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf '"QLD\tmike/unbalanced/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value mixes a single and a double quote"
      # shellcheck disable=SC2329
      setup_mixed_quote_module() {
        write_module_md "november/unbalanced" "---" 'test_scope: '"'"'QMX"' "---"
      }
      Before "setup_mixed_quote_module"

      Describe "When: call collect_declared_scopes"
        It "[Error] T-CLI-CDS-11: Should: exit with status 0 and keep both mismatched quotes"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf "'QMX\"\tnovember/unbalanced/workspaces/module/module.md")"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is an empty pair of double quotes"
      # shellcheck disable=SC2329
      setup_empty_quotes_module() {
        write_module_md "oscar/emptyquotes" "---" 'test_scope: ""' "---"
      }
      Before "setup_empty_quotes_module"

      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-12: Should: exit with status 0 and keep the empty quote pair as a declared but invalid value"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf '""\toscar/emptyquotes/workspaces/module/module.md')"
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is an empty pair of single quotes"
      # shellcheck disable=SC2329
      setup_empty_single_quotes_module() {
        write_module_md "quebec/emptysinglequotes" "---" "test_scope: ''" "---"
      }
      Before "setup_empty_single_quotes_module"

      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-14: Should: exit with status 0 and keep the empty quote pair as a declared but invalid value"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf "''\tquebec/emptysinglequotes/workspaces/module/module.md")"
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a module.md whose test_scope value ends with a carriage return and a space"
      # shellcheck disable=SC2329
      setup_cr_scope_module() {
        # The CR must not sit at end of line: Windows gawk reads in text mode and
        # would strip it, making this case pass vacuously.
        write_module_md "romeo/cr-scope" "---" "$(printf 'test_scope: "ALP"\r ')" "---"
      }
      Before "setup_cr_scope_module"

      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-15: Should: exit with status 0 and strip the trailing carriage return as whitespace"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf 'ALP\tromeo/cr-scope/workspaces/module/module.md')"
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is a single double quote character"
      # shellcheck disable=SC2329
      setup_lone_quote_module() {
        write_module_md "papa/lonequote" "---" 'test_scope: "' "---"
      }
      Before "setup_lone_quote_module"

      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-13: Should: exit with status 0 and keep the lone quote because it has no pair"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal "$(printf '"\tpapa/lonequote/workspaces/module/module.md')"
        End
      End
    End

    Describe "Given: a module.md only at the legacy location directly under the module directory"
      # shellcheck disable=SC2329
      setup_legacy_module_md() {
        mkdir -p "${DECKRD_DOCS_DIR}/sierra/legacy"
        printf '%s\n' "---" "test_scope: LEG" "---" >"${DECKRD_DOCS_DIR}/sierra/legacy/module.md"
      }
      Before "setup_legacy_module_md"

      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-16: Should: exit with status 0 and output nothing because the legacy location is not read"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a module.md nested deeper than <namespace>/<module>"
      # shellcheck disable=SC2329
      setup_nested_module_md() {
        write_module_md "tango/deep/nested" "---" "test_scope: DEP" "---"
      }
      Before "setup_nested_module_md"

      Describe "When: call collect_declared_scopes"
        It "[Edge] T-CLI-CDS-17: Should: exit with status 0 and output nothing because only <namespace>/<module> is searched"
          When call collect_declared_scopes
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a module.md and a frontmatter reader that cannot run"
      # shellcheck disable=SC2329
      setup_module_without_reader() {
        write_module_md "uniform/no-reader" "---" "test_scope: UNI" "---"
        break_frontmatter_reader
      }
      Before "setup_module_without_reader"
      After "restore_frontmatter_reader"

      Describe "When: call collect_declared_scopes"
        It "[Error] T-CLI-CDS-18: Should: exit with status 1 and name the unreadable declaration on stderr"
          When call collect_declared_scopes
          The status should equal 1
          The output should equal ""
          The stderr should include "cannot read module declaration"
          The stderr should include "uniform/no-reader/workspaces/module/module.md"
        End
      End
    End

    Describe "Given: a module.md without read permission"
      Skip if "chmod cannot block reading here" chmod_cannot_block_read

      # shellcheck disable=SC2329
      setup_unreadable_module() {
        write_module_md "victor/locked" "---" "test_scope: VIC" "---"
        chmod 000 "${DECKRD_DOCS_DIR}/victor/locked/workspaces/module/module.md"
      }
      Before "setup_unreadable_module"

      Describe "When: call collect_declared_scopes"
        It "[Error] T-CLI-CDS-19: Should: exit with status 1 and name the unreadable declaration on stderr"
          When call collect_declared_scopes
          The status should equal 1
          The output should equal ""
          The stderr should include "cannot read module declaration"
          The stderr should include "victor/locked/workspaces/module/module.md"
        End
      End
    End
  End

  # --------------------------------------------------------------------------
  # read_declared_scope
  # --------------------------------------------------------------------------

  Describe "T-CLI-RDS: read_declared_scope"

    # Helper: create module.md declaring test_scope in a temporary docs directory
    # the value is written as is, so quoted declarations are reproduced unchanged
    # shellcheck disable=SC2329
    declare_raw_module_scope() {
      local module_path="$1"
      local raw_value="$2"
      mkdir -p "${DECKRD_DOCS_DIR}/${module_path}/workspaces/module"
      printf '%s\n' "---" "title: normalize" "test_scope: ${raw_value}" "---" \
        >"${DECKRD_DOCS_DIR}/${module_path}/workspaces/module/module.md"
    }

    Before "setup_deckrd_tmpdir" "load_module_functions"
    Before "init_vars"
    After "teardown_deckrd_tmpdir"

    Describe "Given: a module.md whose test_scope value has no quotes"
      # shellcheck disable=SC2329
      setup_unquoted_declaration() {
        declare_raw_module_scope "alpha/normalize" "NOR"
      }
      Before "setup_unquoted_declaration"

      Describe "When: call read_declared_scope for that module"
        It "[Normal] T-CLI-RDS-01: Should: exit with status 0 and output the declared scope as written"
          When call read_declared_scope "alpha/normalize"
          The status should equal 0
          The output should equal "NOR"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is wrapped in double quotes"
      # shellcheck disable=SC2329
      setup_double_quoted_declaration() {
        declare_raw_module_scope "alpha/normalize" '"NOR"'
      }
      Before "setup_double_quoted_declaration"

      Describe "When: call read_declared_scope for that module"
        It "[Normal] T-CLI-RDS-02: Should: exit with status 0 and output the scope with the double quotes stripped"
          When call read_declared_scope "alpha/normalize"
          The status should equal 0
          The output should equal "NOR"
        End
      End
    End

    Describe "Given: a module.md whose test_scope value is wrapped in single quotes"
      # shellcheck disable=SC2329
      setup_single_quoted_declaration() {
        declare_raw_module_scope "alpha/normalize" "'NOR'"
      }
      Before "setup_single_quoted_declaration"

      Describe "When: call read_declared_scope for that module"
        It "[Normal] T-CLI-RDS-03: Should: exit with status 0 and output the scope with the single quotes stripped"
          When call read_declared_scope "alpha/normalize"
          The status should equal 0
          The output should equal "NOR"
        End
      End
    End

    Describe "Given: the module has no module.md at all"
      Describe "When: call read_declared_scope for that module"
        It "[Edge] T-CLI-RDS-04: Should: exit with status 0 and output nothing"
          When call read_declared_scope "alpha/normalize"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a module.md only at the legacy location directly under the module directory"
      # shellcheck disable=SC2329
      setup_legacy_declaration() {
        mkdir -p "${DECKRD_DOCS_DIR}/alpha/normalize"
        printf '%s\n' "---" "title: normalize" "test_scope: NOR" "---" >"${DECKRD_DOCS_DIR}/alpha/normalize/module.md"
      }
      Before "setup_legacy_declaration"

      Describe "When: call read_declared_scope for that module"
        It "[Edge] T-CLI-RDS-05: Should: exit with status 0 and output nothing because the legacy location is not read"
          When call read_declared_scope "alpha/normalize"
          The status should equal 0
          The output should equal ""
          The stderr should equal ""
        End
      End
    End

    Describe "Given: a module.md and a frontmatter reader that cannot run"
      # shellcheck disable=SC2329
      setup_declaration_without_reader() {
        declare_raw_module_scope "alpha/normalize" "NOR"
        break_frontmatter_reader
      }
      Before "setup_declaration_without_reader"
      After "restore_frontmatter_reader"

      Describe "When: call read_declared_scope for that module"
        It "[Error] T-CLI-RDS-06: Should: exit with status 1 and name the unreadable declaration on stderr"
          When call read_declared_scope "alpha/normalize"
          The status should equal 1
          The output should equal ""
          The stderr should include "cannot read module declaration"
        End
      End
    End

    Describe "Given: a module.md without read permission"
      Skip if "chmod cannot block reading here" chmod_cannot_block_read

      # shellcheck disable=SC2329
      setup_unreadable_declaration() {
        declare_raw_module_scope "alpha/normalize" "NOR"
        chmod 000 "${DECKRD_DOCS_DIR}/alpha/normalize/workspaces/module/module.md"
      }
      Before "setup_unreadable_declaration"

      Describe "When: call read_declared_scope for that module"
        It "[Error] T-CLI-RDS-07: Should: exit with status 1 and name the unreadable declaration on stderr"
          When call read_declared_scope "alpha/normalize"
          The status should equal 1
          The output should equal ""
          The stderr should include "cannot read module declaration"
        End
      End
    End
  End

  # --------------------------------------------------------------------------
  # resolve_test_scope
  # --------------------------------------------------------------------------

  Describe "T-CLI-RTS: resolve_test_scope"

    # Helper: create <namespace>/<module>/module.md in a temporary docs directory
    # shellcheck disable=SC2329
    declare_module_scope() {
      local module_path="$1"
      local scope="$2"
      mkdir -p "${DECKRD_DOCS_DIR}/${module_path}/workspaces/module"
      printf '%s\n' "---" "test_scope: ${scope}" "---" >"${DECKRD_DOCS_DIR}/${module_path}/workspaces/module/module.md"
    }

    # Helper: create <namespace>/<module>/module.md with an unclosed frontmatter naming NOR.
    # $1: module path; $2: trailing-space (test_scope: after a `--- ` line)
    #     or no-newline (final --- without a newline)
    # Sets unclosed_md to the path of the created file
    # shellcheck disable=SC2329
    declare_unclosed_module_scope() {
      unclosed_md="${DECKRD_DOCS_DIR}/$1/workspaces/module/module.md"
      mkdir -p "${unclosed_md%/*}"
      case "$2" in
        trailing-space) printf '%s\n' '---' "title: ${1#*/}" '--- ' 'test_scope: NOR' ;;
        no-newline) printf '%s\n%s\n%s' '---' 'test_scope: NOR' '---' ;;
      esac >"$unclosed_md"
    }

    Before "setup_deckrd_tmpdir" "load_module_functions"
    Before "init_vars"
    After "teardown_deckrd_tmpdir"

    Describe "Given: an explicit test scope that no module has declared"
      Describe "When: call resolve_test_scope with the explicit scope"
        It "[Normal] T-CLI-RTS-01: Should: exit with status 0 and output the explicit scope"
          When call resolve_test_scope "alpha/normalize" "XYZ"
          The status should equal 0
          The output should equal "XYZ"
        End
      End
    End

    Describe "Given: no explicit test scope is provided"
      Describe "When: call resolve_test_scope with only the module path"
        It "[Normal] T-CLI-RTS-02: Should: exit with status 0 and output the scope derived from the module name"
          When call resolve_test_scope "alpha/normalize"
          The status should equal 0
          The output should equal "NOR"
        End
      End

      Describe "When: call resolve_test_scope with an empty explicit scope"
        It "[Edge] T-CLI-RTS-03: Should: exit with status 0 and output the scope derived from the module name"
          When call resolve_test_scope "alpha/normalize" ""
          The status should equal 0
          The output should equal "NOR"
        End
      End
    End

    Describe "Given: an explicit test scope that is not 2-4 uppercase alphanumerics"
      Parameters
        "abc"
        "A"
        "ABCDE"
        "A-B"
      End

      Describe "When: call resolve_test_scope with the malformed explicit scope"
        It "[Error] T-CLI-RTS-04: Should: exit with status 1 and report the rejected scope on stderr"
          When call resolve_test_scope "alpha/normalize" "$1"
          The status should equal 1
          The stderr should include "Error"
          The stderr should include "$1"
          The output should equal ""
        End
      End
    End

    Describe "Given: an explicit test scope at the length limits or made of digits"
      Parameters
        "01" "AB"
        "02" "ABCD"
        "03" "12"
      End

      It "[Edge] T-CLI-RTS-17-$1: '$2' -> accepted as is"
        When call resolve_test_scope "alpha/normalize" "$2"
        The status should equal 0
        The output should equal "$2"
      End
    End

    Describe "Given: an explicit test scope padded with whitespace"
      Parameters
        "01" " XY"
        "02" "XY "
        "03" " "
      End

      It "[Error] T-CLI-RTS-18-$1: '$2' -> rejected, not trimmed"
        When call resolve_test_scope "alpha/normalize" "$2"
        The status should equal 1
        The stderr should include "invalid test scope"
        The output should equal ""
      End
    End

    Describe "Given: no explicit scope and a malformed test_scope declared in the module's own module.md"
      Parameters
        "01" "foo-bar"
        "02" "toolong1"
      End

      It "[Error] T-CLI-RTS-19-$1: '$2' -> rejected, naming module.md"
        declare_module_scope "alpha/normalize" "$2"
        When call resolve_test_scope "alpha/normalize"
        The status should equal 1
        The output should equal ""
        The stderr should include "invalid test scope '$2'"
        The stderr should include "module.md"
      End
    End

    Describe "Given: no explicit scope and a test_scope declared with empty quotes or an inline comment"
      Parameters
        "01" '""'
        "02" "''"
        "03" "NOR # note"
      End

      It "[Edge] T-CLI-RTS-20-$1: $2 -> rejected as is, naming module.md"
        declare_module_scope "alpha/normalize" "$2"
        When call resolve_test_scope "alpha/normalize"
        The status should equal 1
        The output should equal ""
        The stderr should include "invalid test scope '$2'"
        The stderr should include "module.md"
      End
    End

    Describe "Given: no explicit scope and an empty test_scope in the module's own module.md"
      Describe "When: call resolve_test_scope with only the module path"
        Describe "Then: [T-01-01-01] - the empty declaration counts as none"
          It "[Normal] T-CLI-RTS-21: Should: exit with status 0 and output the scope derived from the module name"
            declare_module_scope "alpha/normalize" ""
            When call resolve_test_scope "alpha/normalize"
            The status should equal 0
            The output should equal "NOR"
            The stderr should equal ""
          End

          It "[Edge] T-CLI-RTS-24: Should: exit with status 0 and output the derived scope for a bare test_scope: line"
            # Written directly: declare_module_scope always puts a space after the colon
            mkdir -p "${DECKRD_DOCS_DIR}/alpha/normalize/workspaces/module"
            printf '%s\n' "---" "test_scope:" "---" >"${DECKRD_DOCS_DIR}/alpha/normalize/workspaces/module/module.md"
            When call resolve_test_scope "alpha/normalize"
            The status should equal 0
            The output should equal "NOR"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: no explicit scope and a valid unique test_scope in the module's own module.md"
      Describe "When: call resolve_test_scope with only the module path"
        Describe "Then: [T-01-01-01] - the declaration wins over the derived scope"
          It "[Normal] T-CLI-RTS-25: Should: exit with status 0 and output the declared scope, not the derived one"
            # alpha/parser derives PAR, so NOR can only come from the declaration
            declare_module_scope "alpha/parser" "NOR"
            When call resolve_test_scope "alpha/parser"
            The status should equal 0
            The output should equal "NOR"
            The stderr should equal ""
          End
        End
      End
    End

    Describe "Given: an explicit scope and a malformed test_scope declared in the module's own module.md"
      Describe "When: call resolve_test_scope with a well-formed explicit scope"
        Describe "Then: [T-01-02-02] - the malformed declaration is reported instead of a scope mismatch"
          It "[Error] T-CLI-RTS-22: Should: exit with status 1 and report the malformed declaration, naming module.md"
            declare_module_scope "alpha/normalize" "foo-bar"
            When call resolve_test_scope "alpha/normalize" "XYZ"
            The status should equal 1
            The output should equal ""
            The stderr should include "invalid test scope 'foo-bar' declared in"
            The stderr should include "module.md"
          End
        End
      End
    End

    Describe "Given: the module itself and another module declare the same malformed test_scope"
      Describe "When: call resolve_test_scope with only the module path"
        Describe "Then: [T-01-03-01] - the format check precedes conflict detection"
          It "[Edge] T-CLI-RTS-23: Should: exit with status 1 and report the malformed declaration, not a conflict"
            declare_module_scope "alpha/normalize" "foo-bar"
            declare_module_scope "bravo/notation" "foo-bar"
            When call resolve_test_scope "alpha/normalize"
            The status should equal 1
            The output should equal ""
            The stderr should include "invalid test scope 'foo-bar' declared in"
            The stderr should not include "conflicts"
          End
        End
      End
    End

    Describe "Given: no explicit scope and a module name too short to derive a scope from"
      Describe "When: call resolve_test_scope with only the module path"
        It "[Error] T-CLI-RTS-05: Should: exit with status 1 and propagate the derivation error to stderr"
          When call resolve_test_scope "alpha/a"
          The status should equal 1
          The stderr should include "cannot derive a test scope"
          The output should equal ""
        End
      End
    End

    Describe "Given: another module already declares the candidate scope"
      # shellcheck disable=SC2329
      setup_conflicting_module() {
        declare_module_scope "bravo/notation" "NOR"
      }
      Before "setup_conflicting_module"

      Describe "When: call resolve_test_scope without an explicit scope"
        It "[Error] T-CLI-RTS-06: Should: exit with status 1 and report the conflict, the owner module.md and the --test-scope hint"
          When call resolve_test_scope "alpha/normalize"
          The status should equal 1
          The stderr should include "conflict"
          The stderr should include "bravo/notation/workspaces/module/module.md"
          The stderr should include "--test-scope"
          The output should equal ""
        End
      End

      Describe "When: call resolve_test_scope with the same scope given explicitly"
        It "[Error] T-CLI-RTS-07: Should: exit with status 1 and report the conflict, the owner module.md and the --test-scope hint"
          When call resolve_test_scope "alpha/normalize" "NOR"
          The status should equal 1
          The stderr should include "conflict"
          The stderr should include "bravo/notation/workspaces/module/module.md"
          The stderr should include "--test-scope"
          The output should equal ""
        End
      End
    End

    Describe "Given: the module itself already declares the candidate scope"
      # shellcheck disable=SC2329
      setup_self_declared_module() {
        declare_module_scope "alpha/normalize" "NOR"
      }
      Before "setup_self_declared_module"

      Describe "When: call resolve_test_scope for that same module"
        It "[Edge] T-CLI-RTS-08: Should: exit with status 0 and output the scope, ignoring its own declaration"
          When call resolve_test_scope "alpha/normalize"
          The status should equal 0
          The output should equal "NOR"
          The stderr should equal ""
        End
      End

      Describe "When: call resolve_test_scope with the same scope given explicitly"
        It "[Normal] T-CLI-RTS-14: Should: exit with status 0 and output the scope, accepting the redundant explicit scope"
          When call resolve_test_scope "alpha/normalize" "NOR"
          The status should equal 0
          The output should equal "NOR"
          The stderr should equal ""
        End
      End

      Describe "When: call resolve_test_scope with a different scope given explicitly"
        It "[Error] T-CLI-RTS-13: Should: exit with status 1 and report both the declared scope and the explicit one on stderr"
          When call resolve_test_scope "alpha/normalize" "XYZ"
          The status should equal 1
          The stderr should include "NOR"
          The stderr should include "XYZ"
          The output should equal ""
        End
      End
    End

    Describe "Given: another module declares the candidate scope wrapped in double quotes"
      # shellcheck disable=SC2329
      setup_double_quoted_conflict() {
        declare_module_scope "bravo/notation" '"NOR"'
      }
      Before "setup_double_quoted_conflict"

      Describe "When: call resolve_test_scope with the same scope given explicitly"
        It "[Error] T-CLI-RTS-09: Should: exit with status 1 and report the conflict, the owner module.md and the --test-scope hint"
          When call resolve_test_scope "alpha/normalize" "NOR"
          The status should equal 1
          The stderr should include "conflict"
          The stderr should include "bravo/notation/workspaces/module/module.md"
          The stderr should include "--test-scope"
          The output should equal ""
        End
      End
    End

    Describe "Given: another module declares the candidate scope wrapped in single quotes"
      # shellcheck disable=SC2329
      setup_single_quoted_conflict() {
        declare_module_scope "bravo/notation" "'NOR'"
      }
      Before "setup_single_quoted_conflict"

      Describe "When: call resolve_test_scope with the same scope given explicitly"
        It "[Error] T-CLI-RTS-10: Should: exit with status 1 and report the conflict, the owner module.md and the --test-scope hint"
          When call resolve_test_scope "alpha/normalize" "NOR"
          The status should equal 1
          The stderr should include "conflict"
          The stderr should include "bravo/notation/workspaces/module/module.md"
          The stderr should include "--test-scope"
          The output should equal ""
        End
      End
    End

    Describe "Given: the module itself declares the candidate scope wrapped in double quotes"
      # shellcheck disable=SC2329
      setup_self_double_quoted_module() {
        declare_module_scope "alpha/normalize" '"NOR"'
      }
      Before "setup_self_double_quoted_module"

      Describe "When: call resolve_test_scope with the scope read back from its own module.md"
        It "[Edge] T-CLI-RTS-11: Should: exit with status 0 and keep the declared scope"
          When call resolve_test_scope "alpha/normalize" "$(read_declared_scope "alpha/normalize")"
          The status should equal 0
          The output should equal "NOR"
          The stderr should equal ""
        End
      End
    End

    Describe "Given: another module's declaration cannot be read"
      # shellcheck disable=SC2329
      setup_unread_conflict() {
        declare_module_scope "bravo/notation" "NOR"
        break_frontmatter_reader
      }
      Before "setup_unread_conflict"
      After "restore_frontmatter_reader"

      Describe "When: call resolve_test_scope with the scope that module declares"
        It "[Error] T-CLI-RTS-15: Should: exit with status 1 and output no scope instead of accepting a possible duplicate"
          When call resolve_test_scope "alpha/normalize" "NOR"
          The status should equal 1
          The output should equal ""
          The stderr should include "bravo/notation/workspaces/module/module.md"
        End
      End
    End

    Describe "Given: another module declares the candidate scope and the reader exits with a failure"
      # shellcheck disable=SC2329
      setup_failing_reader_conflict() {
        declare_module_scope "bravo/notation" "NOR"
        export AWK=false
      }
      Before "setup_failing_reader_conflict"
      After "restore_frontmatter_reader"

      Describe "When: call resolve_test_scope with the scope that module declares"
        It "[Error] T-CLI-RTS-16: Should: exit with status 1 and output no scope instead of accepting the duplicate"
          When call resolve_test_scope "alpha/normalize" "NOR"
          The status should equal 1
          The output should equal ""
          The stderr should include "Error: cannot read module declaration: ${DECKRD_DOCS_DIR}/bravo/notation/workspaces/module/module.md"
        End
      End
    End

    Describe "Given: the module itself declares the candidate scope wrapped in single quotes"
      # shellcheck disable=SC2329
      setup_self_single_quoted_module() {
        declare_module_scope "alpha/normalize" "'NOR'"
      }
      Before "setup_self_single_quoted_module"

      Describe "When: call resolve_test_scope with the scope read back from its own module.md"
        It "[Edge] T-CLI-RTS-12: Should: exit with status 0 and keep the declared scope"
          When call resolve_test_scope "alpha/normalize" "$(read_declared_scope "alpha/normalize")"
          The status should equal 0
          The output should equal "NOR"
          The stderr should equal ""
        End
      End
    End

    Describe "Given: no explicit scope and an own module.md whose only closing candidate is --- with a trailing space"
      Describe "When: call resolve_test_scope with only the module path"
        Describe "Then: [T-01-01-01] - the module.md is rejected as unclosed"
          It "[Error] T-CLI-RTS-26: Should: exit with status 1 and output neither the body test_scope nor the derived scope"
            # alpha/parser derives PAR, so NOR could only come from the body line
            declare_unclosed_module_scope "alpha/parser" "trailing-space"
            # The all-module scan rereads this file and would report the same errors
            # shellcheck disable=SC2329
            collect_declared_scopes() { return 0; }
            When call resolve_test_scope "alpha/parser"
            The status should equal 1
            The output should equal ""
            The stderr should include "Error: unclosed frontmatter in ${unclosed_md}"
            The stderr should include "Error: cannot read module declaration: ${unclosed_md}"
          End
        End
      End
    End

    Describe "Given: another module's module.md whose only closing candidate is --- with a trailing space"
      Describe "When: call resolve_test_scope with an explicit scope that does not conflict"
        Describe "Then: [T-01-01-02] - the other module.md is rejected as unclosed"
          It "[Error] T-CLI-RTS-27: Should: exit with status 1 and report the unclosed module.md, not a conflict"
            # XYZ differs from NOR, so the failure can only come from the unclosed file
            declare_unclosed_module_scope "bravo/notation" "trailing-space"
            When call resolve_test_scope "alpha/normalize" "XYZ"
            The status should equal 1
            The output should equal ""
            The stderr should include "Error: unclosed frontmatter in ${unclosed_md}"
            The stderr should include "Error: cannot read module declaration: ${unclosed_md}"
            The stderr should not include "conflicts"
          End
        End
      End
    End

    Describe "Given: no explicit scope and an own module.md whose final --- has no newline before EOF"
      Describe "When: call resolve_test_scope with only the module path"
        Describe "Then: [T-01-02-01] - the module.md is rejected as unclosed"
          It "[Edge] T-CLI-RTS-28: Should: exit with status 1 and output neither the written test_scope nor the derived scope"
            declare_unclosed_module_scope "alpha/parser" "no-newline"
            # The all-module scan rereads this file and would report the same errors
            # shellcheck disable=SC2329
            collect_declared_scopes() { return 0; }
            When call resolve_test_scope "alpha/parser"
            The status should equal 1
            The output should equal ""
            The stderr should include "Error: unclosed frontmatter in ${unclosed_md}"
            The stderr should include "Error: cannot read module declaration: ${unclosed_md}"
          End
        End
      End
    End

    Describe "Given: another module's module.md whose final --- has no newline before EOF"
      Describe "When: call resolve_test_scope with an explicit scope that does not conflict"
        Describe "Then: [T-01-02-02] - the other module.md is rejected as unclosed"
          It "[Edge] T-CLI-RTS-29: Should: exit with status 1 and report the unclosed module.md, not a conflict"
            declare_unclosed_module_scope "bravo/notation" "no-newline"
            When call resolve_test_scope "alpha/normalize" "XYZ"
            The status should equal 1
            The output should equal ""
            The stderr should include "Error: unclosed frontmatter in ${unclosed_md}"
            The stderr should include "Error: cannot read module declaration: ${unclosed_md}"
            The stderr should not include "conflicts"
          End
        End
      End
    End
  End

  Describe "T-CLI-MMT: create_module_meta and CLI integration"

    # --------------------------------------------------------------------------
    # create_module_meta / CLI wiring
    # --------------------------------------------------------------------------

    Describe "Given: a module path and no explicit test scope"
      Before "setup_deckrd_tmpdir"
      After "teardown_deckrd_tmpdir"

      Describe "When: run module.sh with the module path"
        It "[Normal] T-CLI-MMT-01: Should: exit with status 0 and write module.md declaring the derived test_scope"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should equal 0
          The output should include "module.md"
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "title: my-mod"
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "test_scope: MM"
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"test_scope":"MM"'
        End
      End
    End

    Describe "Given: a module path and an explicit test scope"
      Before "setup_deckrd_tmpdir"
      After "teardown_deckrd_tmpdir"

      Describe "When: run module.sh with --test-scope"
        It "[Normal] T-CLI-MMT-02: Should: exit with status 0 and write module.md declaring the explicit test_scope"
          When run bash "$SCRIPT" my-ns/my-mod --test-scope XY
          The status should equal 0
          The output should include "module.md"
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "test_scope: XY"
        End
      End

      Describe "When: run module.sh with the inline form --test-scope=XY"
        It "[Normal] T-CLI-MMT-10: Should: exit with status 0 and write module.md declaring the inline test_scope"
          When run bash "$SCRIPT" my-ns/my-mod --test-scope=XY
          The status should equal 0
          The output should include "module.md"
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "test_scope: XY"
        End
      End
    End

    Describe "Given: another module already declares the requested test scope"
      # shellcheck disable=SC2329
      setup_conflicting_declaration() {
        setup_deckrd_tmpdir
        mkdir -p "${DECKRD_DOCS_DIR}/other-ns/othermod/workspaces/module"
        printf '%s\n' "---" "test_scope: XY" "---" >"${DECKRD_DOCS_DIR}/other-ns/othermod/workspaces/module/module.md"
      }
      Before "setup_conflicting_declaration"
      After "teardown_deckrd_tmpdir"

      Describe "When: run module.sh with the taken scope via --test-scope"
        It "[Error] T-CLI-MMT-03: Should: exit with status 1, report the conflicting module.md and write no module.md"
          When run bash "$SCRIPT" my-ns/my-mod --test-scope XY
          The status should equal 1
          The output should not include "Initializing module"
          The stderr should include "conflict"
          The stderr should include "other-ns/othermod/workspaces/module/module.md"
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should not be exist
        End
      End
    End

    Describe "Given: an existing module.md declaring a test scope"
      # shellcheck disable=SC2329
      setup_existing_module_meta() {
        setup_deckrd_tmpdir
        mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module"
        printf '%s\n' "---" "title: my-mod" "test_scope: ZZ" "---" >"${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md"
      }
      Before "setup_existing_module_meta"
      After "teardown_deckrd_tmpdir"

      Describe "When: re-initialize the module with --force"
        It "[Edge] T-CLI-MMT-04: Should: exit with status 0 and keep the test_scope already declared in module.md"
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 0
          The output should include "module.md"
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "test_scope: ZZ"
        End
      End
    End

    Describe "Given: a module initialized with an explicit test scope"
      # shellcheck disable=SC2329
      setup_module_with_explicit_scope() {
        setup_deckrd_tmpdir_with_project
        bash "$SCRIPT" my-ns/my-mod --test-scope XY >/dev/null 2>&1
      }
      Before "setup_module_with_explicit_scope"
      After "teardown_deckrd_tmpdir"

      Describe "When: re-initialize the module with --force and no --test-scope"
        It "[Normal] T-CLI-MMT-06: Should: keep the declared scope in both module.md and session.json"
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 0
          The output should include "module.md"
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "test_scope: XY"
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"test_scope":"XY"'
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should not include '"test_scope": "MM"'
        End
      End
    End

    Describe "Given: a third module already declares the scope derived from the module name"
      # shellcheck disable=SC2329
      setup_derived_scope_taken_by_third_module() {
        setup_deckrd_tmpdir_with_project
        mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module" "${DECKRD_DOCS_DIR}/third-ns/thirdmod/workspaces/module"
        printf '%s\n' "---" "title: my-mod" "test_scope: XY" "---" >"${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md"
        printf '%s\n' "---" "title: thirdmod" "test_scope: MM" "---" >"${DECKRD_DOCS_DIR}/third-ns/thirdmod/workspaces/module/module.md"
      }
      Before "setup_derived_scope_taken_by_third_module"
      After "teardown_deckrd_tmpdir"

      Describe "When: re-initialize the module with --force and no --test-scope"
        It "[Edge] T-CLI-MMT-07: Should: exit with status 0 because the declared scope is used instead of the derived one"
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 0
          The output should include "module.md"
          The stderr should not include "conflict"
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"test_scope":"XY"'
        End
      End
    End

    Describe "Given: an existing module.md whose test_scope value is wrapped in double quotes"
      # shellcheck disable=SC2329
      setup_quoted_declaration() {
        setup_deckrd_tmpdir_with_project
        mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module"
        printf '%s\n' "---" "title: my-mod" 'test_scope: "ZZ"' "---" \
          >"${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md"
      }
      Before "setup_quoted_declaration"
      After "teardown_deckrd_tmpdir"

      Describe "When: re-initialize the module with --force and no --test-scope"
        It "[Normal] T-CLI-MMT-08: Should: exit with status 0 and keep the quoted scope, recording it unquoted in session.json"
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 0
          The stderr should not include "invalid test scope"
          The output should include "kept existing test_scope"
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"test_scope":"ZZ"'
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include 'test_scope: "ZZ"'
        End
      End
    End

    Describe "Given: the environment has neither jq nor jaq"
      mock_validate_env_failure() {
        setup_deckrd_tmpdir
        # shellcheck disable=SC2329
        validate_env() { echo "Error: jq or jaq is required but not installed." >&2; return 1; }
        export -f validate_env
      }
      unmock_validate_env_failure() {
        unset -f validate_env
        teardown_deckrd_tmpdir
      }
      Before "mock_validate_env_failure"
      After "unmock_validate_env_failure"

      Describe "When: run module.sh with a module path"
        It "[Error] T-CLI-MMT-09: Should: exit with status 1 and print only the library message to stderr"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should equal 1
          The lines of entire stderr should eq 1
          The stderr should include "jq or jaq is required"
        End
      End
    End

    Describe "Given: a declared module.md and a frontmatter reader that cannot run"
      # shellcheck disable=SC2329
      setup_cli_without_reader() {
        setup_deckrd_tmpdir
        mkdir -p "${DECKRD_DOCS_DIR}/bravo/notation/workspaces/module"
        printf '%s\n' "---" "test_scope: NOR" "---" >"${DECKRD_DOCS_DIR}/bravo/notation/workspaces/module/module.md"
        # module.sh ignores $AWK, so the reader is broken through the awk command itself
        awk() { return 1; }
        export -f awk
      }
      # shellcheck disable=SC2329
      restore_awk_command() { unset -f awk; }
      Before "setup_cli_without_reader"
      After "restore_awk_command" "teardown_deckrd_tmpdir"

      Describe "When: run module.sh for another module that would derive the same scope"
        It "[Error] T-CLI-MMT-11: Should: exit with status 1 and write neither module.md nor session.json"
          When run bash "$SCRIPT" alpha/normalize
          The status should equal 1
          The output should not include "Session updated"
          The stderr should include "cannot read module declaration"
          The path "${DECKRD_DOCS_DIR}/alpha/normalize/workspaces/module/module.md" should not be exist
          The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
        End
      End

      Describe "When: run module.sh with --force for the declared module itself"
        It "[Error] T-CLI-MMT-12: Should: exit with status 1 and write no session.json"
          When run bash "$SCRIPT" bravo/notation --force --test-scope XYZ
          The status should equal 1
          The output should not include "Session updated"
          The stderr should include "cannot read module declaration"
          The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
        End
      End
    End

    # Helper: declare <test_scope> in the module.md of <namespace/module>, then set a
    # multi-word AWK that no command lookup can resolve
    # shellcheck disable=SC2329
    setup_awk_env_with_declaration() {
      setup_deckrd_tmpdir
      mkdir -p "${DECKRD_DOCS_DIR}/$1/workspaces/module"
      printf '%s\n' "---" "test_scope: $2" "---" >"${DECKRD_DOCS_DIR}/$1/workspaces/module/module.md"
      export AWK="gawk --posix"
    }

    Describe "Given: another module declares a different scope and AWK is a multi-word command"
      # shellcheck disable=SC2329
      setup_awk_env_with_other_scope() { setup_awk_env_with_declaration "bravo/notation" "NOR"; }
      Before "setup_awk_env_with_other_scope"
      After "restore_frontmatter_reader" "teardown_deckrd_tmpdir"

      Describe "When: run module.sh for a new module"
        It "[Normal] T-CLI-MMT-13: Should: exit with status 0 and create the module with the derived scope"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should equal 0
          The output should include "Session updated"
          The stderr should equal ""
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "test_scope: MM"
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"test_scope":"MM"'
        End
      End
    End

    Describe "Given: another module declares the derived scope and AWK is a multi-word command"
      # shellcheck disable=SC2329
      setup_awk_env_with_taken_scope() { setup_awk_env_with_declaration "third-ns/thirdmod" "MM"; }
      Before "setup_awk_env_with_taken_scope"
      After "restore_frontmatter_reader" "teardown_deckrd_tmpdir"

      Describe "When: run module.sh for a new module"
        It "[Error] T-CLI-MMT-14: Should: exit with status 1, report the conflicting module.md and write no module.md"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should equal 1
          The output should not include "Initializing module"
          The stderr should include "conflict"
          The stderr should include "third-ns/thirdmod/workspaces/module/module.md"
          The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should not be exist
        End
      End
    End

    Describe "Given: a module declaring its own test scope and AWK is a multi-word command"
      # shellcheck disable=SC2329
      setup_awk_env_with_own_scope() { setup_awk_env_with_declaration "my-ns/my-mod" "ZZ"; }
      Before "setup_awk_env_with_own_scope"
      After "restore_frontmatter_reader" "teardown_deckrd_tmpdir"

      Describe "When: re-initialize the module with --force"
        It "[Edge] T-CLI-MMT-15: Should: exit with status 0 and read back the declared scope into session.json"
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 0
          The output should include "kept existing test_scope"
          The stderr should equal ""
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"test_scope":"ZZ"'
        End
      End
    End

    Describe "Given: a new module without module.md"
      Before "setup_deckrd_tmpdir"
      After "teardown_deckrd_tmpdir"

      # shellcheck disable=SC2329
      expected_module_meta() {
        cat <<'EOF'
---
title: my-mod
test_scope: MM
owns:
  - # TODO: list the source/test roots this module owns (globs and multiple entries allowed)
---

## my-mod

(Describe the module here.)

## Test target abbreviations

| Abbreviation | Target |
| ------------ | ------ |
|              |        |
EOF
      }

      Describe "When: run module.sh with the module path"
        It "[Normal] T-CLI-MMT-16: Should: write module.md in English"
          When run bash "$SCRIPT" my-ns/my-mod
          The status should equal 0
          The output should include "module.md"
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should equal "$(expected_module_meta)"
        End
      End
    End

    Describe "Given: an existing module.md with its own body"
      # shellcheck disable=SC2329
      existing_module_meta() { printf '%s
' "---" "title: my-mod" "test_scope: ZZ" "---" "custom body"; }
      # shellcheck disable=SC2329
      setup_existing_module_meta() {
        setup_deckrd_tmpdir
        mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module"
        existing_module_meta >"${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md"
      }
      Before "setup_existing_module_meta"
      After "teardown_deckrd_tmpdir"

      Describe "When: run module.sh with --force"
        It "[Edge] T-CLI-MMT-17: Should: leave module.md untouched"
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 0
          The output should include "kept existing test_scope"
          The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should equal "$(existing_module_meta)"
        End
      End
    End
  End

  Describe "T-CLI-MSW: main switch mode (switching to an existing module)"
    # Two registered modules: ns/a (active, has progress) and ns/b (module.md declares BBB)
    _MSW_MODULES='{"ns/a":{"current_step":"req","completed":["module","req"],"documents":{"req":"x.md"},"test_scope":"AAA"},"ns/b":{"current_step":"module","completed":["module"],"documents":{},"test_scope":"BBB"}}'
    _MSW_SESSION="{\"active\":\"ns/a\",\"modules\":${_MSW_MODULES},\"created_at\":\"2026-01-01T00:00:00Z\",\"updated_at\":\"2026-01-01T00:00:00Z\"}"

    # shellcheck disable=SC2329
    setup_two_modules() {
      setup_deckrd_tmpdir
      local ns_mod
      for ns_mod in a:AAA b:BBB; do
        mkdir -p "${DECKRD_DOCS_DIR}/ns/${ns_mod%%:*}/workspaces/module"
        printf '%s\n' "---" "title: ${ns_mod%%:*}" "test_scope: ${ns_mod##*:}" "---" \
          >"${DECKRD_DOCS_DIR}/ns/${ns_mod%%:*}/workspaces/module/module.md"
      done
      printf '%s\n' "$_MSW_SESSION" >"${DECKRD_LOCAL_DATA}/session.json"
    }

    # shellcheck disable=SC2329
    session_query() {
      jq -c "$1" "${DECKRD_LOCAL_DATA}/session.json"
    }

    Describe "Given: two registered modules whose directories exist"
      Before "setup_two_modules"
      After "teardown_deckrd_tmpdir"

      Describe "When: run module.sh with the existing module path and no --force"
        It "[Normal] T-CLI-MSW-01: Should: exit with status 0 and switch the active module to ns/b"
          When run bash "$SCRIPT" ns/b
          The status should equal 0
          The output should include "Switched active module: ns/b"
          The value "$(session_query '.active')" should equal '"ns/b"'
        End
      End

      Describe "When: run module.sh with the existing module path and no --force"
        It "[Normal] T-CLI-MSW-02: Should: leave module.md and the module directory untouched and skip create output"
          When run bash "$SCRIPT" ns/b
          The status should equal 0
          The output should not include "Initializing module"
          The output should not include "Module meta"
          The contents of file "${DECKRD_DOCS_DIR}/ns/b/workspaces/module/module.md" should equal "$(printf '%s\n' '---' 'title: b' 'test_scope: BBB' '---')"
          The value "$(cd "${DECKRD_DOCS_DIR}/ns/b" && find . | sort | tr '\n' ' ')" should equal ". ./workspaces ./workspaces/module ./workspaces/module/module.md "
        End
      End

      Describe "When: run module.sh with a new module path whose directory does not exist"
        It "[Normal] T-CLI-MSW-03: Should: create the module and register it as active at the module step"
          When run bash "$SCRIPT" ns/new
          The status should equal 0
          The output should include "Session updated"
          The path "${DECKRD_DOCS_DIR}/ns/new/requirements" should be directory
          The path "${DECKRD_DOCS_DIR}/ns/new/specifications" should be directory
          The path "${DECKRD_DOCS_DIR}/ns/new/implementation" should be directory
          The path "${DECKRD_DOCS_DIR}/ns/new/tasks" should be directory
          The path "${DECKRD_DOCS_DIR}/ns/new/workspaces" should be directory
          The path "${DECKRD_DOCS_DIR}/ns/new/workspaces/module/module.md" should be file
          The value "$(session_query '.modules["ns/new"].current_step')" should equal '"module"'
          The value "$(session_query '.active')" should equal '"ns/new"'
        End
      End

      Describe "When: run module.sh with --force on the existing module with progress"
        It "[Normal] T-CLI-MSW-04: Should: bypass switch mode and reset the entry to the module step keeping test_scope"
          When run bash "$SCRIPT" ns/a --force
          The status should equal 0
          The output should include "Session updated"
          The value "$(session_query '.modules["ns/a"]')" should equal '{"current_step":"module","completed":["module"],"documents":{},"test_scope":"AAA"}'
        End
      End

      Describe "When: run module.sh with --test-scope on the existing module without --force"
        It "[Error] T-CLI-MSW-07: Should: exit with status 1, name --test-scope in stderr and leave session.json untouched"
          When run bash "$SCRIPT" ns/b --test-scope MYM
          The status should equal 1
          The stderr should include "--test-scope"
          The stderr should include "cannot be changed"
          The output should not include "Switched"
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should equal "$_MSW_SESSION"
        End
      End
    End

    Describe "Given: an existing module directory that session.json does not register"
      # shellcheck disable=SC2329
      setup_unregistered_dir() {
        setup_two_modules
        mkdir -p "${DECKRD_DOCS_DIR}/ns/c"
      }
      Before "setup_unregistered_dir"
      After "teardown_deckrd_tmpdir"

      Describe "When: run module.sh with the unregistered module path and no --force"
        It "[Error] T-CLI-MSW-05: Should: exit with status 1, hint --force and leave session.json untouched"
          When run bash "$SCRIPT" ns/c
          The status should equal 1
          The stderr should include "--force"
          The output should not include "Switched"
          The contents of file "${DECKRD_LOCAL_DATA}/session.json" should equal "$_MSW_SESSION"
        End
      End
    End

    Describe "Given: an existing module directory and no session.json"
      # shellcheck disable=SC2329
      setup_dir_without_session() {
        setup_two_modules
        rm -f "${DECKRD_LOCAL_DATA}/session.json"
      }
      Before "setup_dir_without_session"
      After "teardown_deckrd_tmpdir"

      Describe "When: run module.sh with the existing module path and no --force"
        It "[Error] T-CLI-MSW-06: Should: exit with status 1, hint --force and create no session.json"
          When run bash "$SCRIPT" ns/b
          The status should equal 1
          The stderr should include "--force"
          The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
        End
      End
    End

    Describe "Given: two modules created one after another through module.sh"
      Before "setup_deckrd_tmpdir_with_project"
      After "teardown_deckrd_tmpdir"

      Describe "When: switch back and forth between them"
        It "[Transition] T-CLI-MSW-08: Should: switch the active module each time and keep the progress of both"
          bash "$SCRIPT" ns/aa >/dev/null
          jq '.modules["ns/aa"] |= (.current_step = "req" | .completed = ["module","req"] | .documents = {req:"x.md"})' \
            "${DECKRD_LOCAL_DATA}/session.json" >"${DECKRD_LOCAL_DATA}/session.tmp"
          mv "${DECKRD_LOCAL_DATA}/session.tmp" "${DECKRD_LOCAL_DATA}/session.json"
          bash "$SCRIPT" ns/bb >/dev/null
          jq '.modules["ns/bb"] |= (.current_step = "spec" | .completed = ["module","req","spec"] | .documents = {spec:"y.md"})' \
            "${DECKRD_LOCAL_DATA}/session.json" >"${DECKRD_LOCAL_DATA}/session.tmp"
          mv "${DECKRD_LOCAL_DATA}/session.tmp" "${DECKRD_LOCAL_DATA}/session.json"
          _MSW_CREATED_AT="$(session_query '.created_at')"
          bash "$SCRIPT" ns/aa >/dev/null
          bash "$SCRIPT" ns/bb >/dev/null
          When run bash "$SCRIPT" ns/aa
          The status should equal 0
          The output should include "Switched active module: ns/aa"
          The value "$(session_query '.active')" should equal '"ns/aa"'
          The value "$(session_query '.modules["ns/aa"] | [.current_step, .completed, .documents, .test_scope]')" should equal '["req",["module","req"],{"req":"x.md"},"AA"]'
          The value "$(session_query '.modules["ns/bb"] | [.current_step, .completed, .documents, .test_scope]')" should equal '["spec",["module","req","spec"],{"spec":"y.md"},"BB"]'
          The value "$(session_query '.created_at')" should equal "$_MSW_CREATED_AT"
        End
      End
    End
  End
End

# ============================================================================
# module.sh: prog written to session.json
# ============================================================================

Describe "T-CLI-MOP: module.sh: prog in session.json"
  Before "setup_deckrd_tmpdir"
  After "teardown_deckrd_tmpdir"

  _session_prog() {
    jq -r '.prog // "none"' "${DECKRD_LOCAL_DATA}/session.json"
  }
  _write_project_prog() {
    write_project_fixture "{\"project\":\"p\",\"prog\":\"$1\"}"
  }
  _write_session_prog() {
    mkdir -p "$DECKRD_LOCAL_DATA"
    printf '{"active":null,"prog":"%s","lang":"ja","modules":{}}
' "$1" >"${DECKRD_LOCAL_DATA}/session.json"
  }

  It "[Normal] T-CLI-MOP-01: new session.json takes prog from .project.json"
    _write_project_prog go
    When run bash "$SCRIPT" my-ns/my-mod
    The status should equal 0
    The output should include "Session updated"
    The result of function _session_prog should equal "go"
  End

  It "[Normal] T-CLI-MOP-02: existing session.json prog is overwritten by .project.json, other keys kept"
    _write_project_prog go
    _write_session_prog typescript
    When run bash "$SCRIPT" my-ns/my-mod --force
    The status should equal 0
    The output should include "Session updated"
    The result of function _session_prog should equal "go"
    The contents of file "${DECKRD_LOCAL_DATA}/session.json" should include '"lang":"ja"'
  End

  It "[Normal] T-CLI-MOP-03: --prog rust wins over .project.json"
    _write_project_prog go
    When run bash "$SCRIPT" my-ns/my-mod --prog rust
    The status should equal 0
    The output should include "Session updated"
    The result of function _session_prog should equal "rust"
  End

  It "[Normal] T-CLI-MOP-04: --prog bash is stored as shell"
    When run bash "$SCRIPT" my-ns/my-mod --prog bash
    The status should equal 0
    The output should include "Session updated"
    The result of function _session_prog should equal "shell"
  End

  It "[Normal] T-CLI-MOP-09: prog from .project.json migrates a legacy lang python: prog rust, lang removed, module registered"
    _write_project_prog rust
    write_session_fixture '{"active":null,"lang":"python"}'
    When run bash "$SCRIPT" my-ns/newmod
    The status should equal 0
    The output should include "Session updated"
    The value "$(session_query '[.prog, (.lang // "none"), (.modules | has("my-ns/newmod"))] | join(",")')" should equal "rust,none,true"
  End

  # _session_doc_paragraph <start-prefix> [doc] - the paragraph starting with <start-prefix>,
  # searched only inside the "### `prog` and `lang`" section of references/session.md
  _session_doc_paragraph() {
    awk -v start="$1" '
      /^#+ / { in_sec = ($0 == "### `prog` and `lang`"); on = 0; next }
      in_sec && index($0, start) == 1 { on = 1 }
      on && /^$/ { exit }
      on' "${2:-${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/references/session.md}"
  }
  _lang_migration_paragraph() { _session_doc_paragraph 'Older session files' "$@"; }

  It "[Normal] T-CLI-MOP-10: references/session.md names the commands that migrate a legacy lang"
    When call _lang_migration_paragraph
    The status should equal 0
    The output should include '`init` (when the session already exists) and `update` move it to `prog`.'
    The output should include '`project --prog` and `module` (when it sets a prog) drop it'
  End

  It "[Edge] T-CLI-MOP-05: no --prog and no .project.json -> new session.json has no prog"
    When run bash "$SCRIPT" my-ns/my-mod
    The status should equal 0
    The output should include "Session updated"
    The result of function _session_prog should equal "none"
  End

  It "[Edge] T-CLI-MOP-06: no --prog and no .project.json -> existing session.json prog is kept"
    _write_session_prog typescript
    When run bash "$SCRIPT" my-ns/my-mod --force
    The status should equal 0
    The output should include "Session updated"
    The result of function _session_prog should equal "typescript"
  End

  It "[Error] T-CLI-MOP-07: --prog with an unsupported language exits 1 and creates nothing"
    When run bash "$SCRIPT" my-ns/my-mod --prog cobol
    The status should equal 1
    The stderr should include "Unsupported language: cobol"
    The path "${DECKRD_LOCAL_DATA}/session.json" should not be exist
    The path "${DECKRD_DOCS_DIR}/my-ns/my-mod" should not be exist
  End

  It "[Error] T-CLI-MOP-08: --prog while switching to an existing module exits 1 and keeps session.json"
    _write_session_prog typescript
    mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod"
    When run bash "$SCRIPT" my-ns/my-mod --prog go
    The status should equal 1
    The stderr should include "--prog cannot be changed by switching"
    The result of function _session_prog should equal "typescript"
  End
End

# ============================================================================
# module.sh: a rejected test scope leaves nothing behind
# ============================================================================

Describe "T-CLI-MRJ: module.sh: rejected test scope"
  # Fixture: my-ns/other-mod declares MM (the scope derived for my-ns/my-mod); session.json snapshot kept
  # shellcheck disable=SC2329
  setup_scope_collision() {
    setup_deckrd_tmpdir_with_project
    mkdir -p "${DECKRD_DOCS_DIR}/my-ns/other-mod/workspaces/module"
    printf '%s\n' "---" "title: other-mod" "test_scope: MM" "---" \
      >"${DECKRD_DOCS_DIR}/my-ns/other-mod/workspaces/module/module.md"
    printf '%s\n' '{"active":"my-ns/other-mod","modules":{"my-ns/other-mod":{"current_step":"module","completed":["module"],"documents":{},"test_scope":"MM"}}}' \
      >"${DECKRD_LOCAL_DATA}/session.json"
    cp "${DECKRD_LOCAL_DATA}/session.json" "${DECKRD_TMPDIR}/session.orig.json"
  }
  # Shared assertion: no module directory ($1 = namespace/module) and session.json byte-identical
  # shellcheck disable=SC2329
  nothing_left_behind() { [[ ! -e ${DECKRD_DOCS_DIR}/$1 ]] && session_unchanged; }
  Before "setup_scope_collision"
  After "teardown_deckrd_tmpdir"

  Describe "Given: a new module whose derived scope collides with another module"
    Describe "When: run module.sh with the module path"
      It "[Error] T-CLI-MRJ-01: Should: exit 1, create no module directory and leave session.json byte-identical"
        When run bash "$SCRIPT" my-ns/my-mod
        The status should equal 1
        The stderr should include "conflicts with an existing module"
        The output should equal ""
        Assert nothing_left_behind my-ns/my-mod
      End
    End
  End

  Describe "Given: a new module and an explicit test scope with a bad format"
    Describe "When: run module.sh with --test-scope mm"
      It "[Error] T-CLI-MRJ-02: Should: exit 1, create no module directory and leave session.json byte-identical"
        When run bash "$SCRIPT" my-ns/my-mod --test-scope mm
        The status should equal 1
        The stderr should include "invalid test scope 'mm'"
        The output should equal ""
        Assert nothing_left_behind my-ns/my-mod
      End
    End
  End

  Describe "Given: a new module whose name yields no derivable test scope"
    Describe "When: run module.sh with 'my-ns/x'"
      It "[Error] T-CLI-MRJ-03: Should: exit 1, create no module directory and leave session.json byte-identical"
        When run bash "$SCRIPT" my-ns/x
        The status should equal 1
        The stderr should include "cannot derive a test scope from module name 'x'"
        The output should equal ""
        Assert nothing_left_behind my-ns/x
      End
    End
  End

  Describe "Given: another module's module.md cannot be read"
    # The frontmatter reader runs awk: a failing awk makes the read fail on every platform (no chmod)
    # shellcheck disable=SC2329
    break_awk_command() { awk() { return 1; }; export -f awk; }
    # shellcheck disable=SC2329
    restore_awk_command() { unset -f awk; }
    Before "break_awk_command"
    After "restore_awk_command"

    Describe "When: run module.sh with the module path"
      It "[Error] T-CLI-MRJ-04: Should: exit 1, create no module directory and leave session.json byte-identical"
        When run bash "$SCRIPT" my-ns/my-mod
        The status should equal 1
        The stderr should include "cannot read module declaration"
        The output should equal ""
        Assert nothing_left_behind my-ns/my-mod
      End
    End
  End

  Describe "Given: an existing module and --force with a colliding test scope"
    # my-ns/my-mod exists with its own module.md (no test_scope), a marker file and registered progress
    # shellcheck disable=SC2329
    setup_existing_module_for_force() {
      local base="${DECKRD_DOCS_DIR}/my-ns/my-mod"
      mkdir -p "${base}/workspaces/module" "${base}/requirements"
      printf '%s\n' "---" "title: my-mod" "---" >"${base}/workspaces/module/module.md"
      printf 'keep\n' >"${base}/requirements/marker.txt"
      printf '%s\n' '{"active":"my-ns/my-mod","modules":{"my-ns/my-mod":{"current_step":"spec","completed":["module","req"],"documents":{"req":"r.md"},"test_scope":"XY"},"my-ns/other-mod":{"current_step":"module","completed":["module"],"documents":{},"test_scope":"MM"}}}' \
        >"${DECKRD_LOCAL_DATA}/session.json"
      cp "${DECKRD_LOCAL_DATA}/session.json" "${DECKRD_TMPDIR}/session.orig.json"
      (cd "$base" && find . -type f -exec cksum {} + | sort && find . | sort) >"${DECKRD_TMPDIR}/module.orig.txt"
    }
    # shellcheck disable=SC2329
    module_unchanged() {
      (cd "${DECKRD_DOCS_DIR}/my-ns/my-mod" && find . -type f -exec cksum {} + | sort && find . | sort) \
        | cmp -s - "${DECKRD_TMPDIR}/module.orig.txt"
    }
    Before "setup_existing_module_for_force"

    Describe "When: run module.sh with --force --test-scope MM"
      It "[Error] T-CLI-MRJ-05: Should: exit 1 and keep the module content and session.json unchanged"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope MM
        The status should equal 1
        The stderr should include "conflicts with an existing module"
        The output should equal ""
        Assert module_unchanged
        Assert session_unchanged
      End
    End
  End

  Describe "Given: an existing module whose module.md declares a malformed test scope"
    # shellcheck disable=SC2329
    setup_malformed_declaration() {
      mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module"
      printf '%s\n' "---" "test_scope: foo-bar" "---" >"${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md"
    }
    Before "setup_malformed_declaration"

    Describe "When: run module.sh with --force"
      Describe "Then: [T-01-02-01] - the run is rejected before session.json is written"
        It "[Error] T-CLI-MRJ-07: Should: exit 1, name module.md and leave session.json byte-identical"
          When run bash "$SCRIPT" my-ns/my-mod --force
          The status should equal 1
          The stderr should include "invalid test scope 'foo-bar' declared in"
          The stderr should include "module.md"
          The output should equal ""
          Assert session_unchanged
        End
      End
    End
  End

  Describe "Given: a run rejected because the derived scope collides"
    # The first run must fail (status 1); a Before hook that returns non-zero stops the example
    # shellcheck disable=SC2329
    reject_first_run() { bash "$SCRIPT" my-ns/my-mod >/dev/null 2>&1; [[ $? -eq 1 ]]; }
    Before "reject_first_run"

    Describe "When: retry with a valid --test-scope"
      It "[Transition] T-CLI-MRJ-06: Should: fail first, then create the module and register it as active"
        When run bash "$SCRIPT" my-ns/my-mod --test-scope MYM
        The status should equal 0
        The output should include "Session updated"
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements" should be directory
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/specifications" should be directory
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/implementation" should be directory
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/tasks" should be directory
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces" should be directory
        The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "test_scope: MYM"
        The value "$(jq -r '.active' "${DECKRD_LOCAL_DATA}/session.json")" should equal "my-ns/my-mod"
      End
    End
  End
End

# ============================================================================
# module.sh --force: an explicit test scope is written into an existing module.md
# ============================================================================

Describe "T-CLI-MWR: module.sh: write explicit test scope into existing module.md"
  # Fixture: my-ns/my-mod exists with the module.md lines given as arguments
  # shellcheck disable=SC2329
  setup_existing_module_md() {
    setup_deckrd_tmpdir_with_project
    MODULE_MD="${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md"
    mkdir -p "${MODULE_MD%/*}"
    printf '%s\n' "$@" >"$MODULE_MD"
  }
  # shellcheck disable=SC2329
  scope_line_count() { grep -c '^test_scope:' "$MODULE_MD"; }
  # shellcheck disable=SC2329
  module_md_is() { cmp -s "$MODULE_MD" <(printf '%s\n' "$@"); }
  # shellcheck disable=SC2329
  module_tmp_is_absent() { ! compgen -G "${MODULE_MD}.tmp.*" >/dev/null; }
  After "teardown_deckrd_tmpdir"

  Describe "Given: an existing module.md without test_scope"
    Before "setup_existing_module_md --- 'title: my-mod' --- '' 'custom body'"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Normal] T-CLI-MWR-01: Should: write one test_scope line and keep the rest of module.md"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 0
        The output should include "Session updated"
        The contents of file "$MODULE_MD" should include "test_scope: ABC"
        The contents of file "$MODULE_MD" should include "title: my-mod"
        The contents of file "$MODULE_MD" should include "custom body"
        The value "$(scope_line_count)" should equal "1"
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements" should be directory
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/specifications" should be directory
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/implementation" should be directory
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/tasks" should be directory
      End
    End
  End

  Describe "Given: an existing module.md with an empty test_scope line"
    Before "setup_existing_module_md --- 'title: my-mod' 'test_scope:' --- '' 'custom body'"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Edge] T-CLI-MWR-02: Should: fill the empty line without adding a second test_scope line"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 0
        The output should include "Session updated"
        The contents of file "$MODULE_MD" should include "test_scope: ABC"
        The contents of file "$MODULE_MD" should include "title: my-mod"
        The contents of file "$MODULE_MD" should include "custom body"
        The value "$(scope_line_count)" should equal "1"
      End
    End
  End

  Describe "Given: an existing module.md declaring a different test_scope"
    Before "setup_existing_module_md --- 'title: my-mod' 'test_scope: XYZ' ---"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Error] T-CLI-MWR-03: Should: exit 1 and leave module.md declaring XYZ"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 1
        The stderr should include "already declares test scope 'XYZ'"
        The contents of file "$MODULE_MD" should include "test_scope: XYZ"
        The contents of file "$MODULE_MD" should not include "ABC"
      End
    End
  End

  Describe "Given: an existing module.md of 0 bytes"
    # shellcheck disable=SC2329
    empty_module_md() { : >"$MODULE_MD"; }
    Before "setup_existing_module_md" "empty_module_md"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Error] T-CLI-MWR-05: Should: exit 1 with an error and leave module.md empty"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 1
        The output should equal ""
        The stderr should include "Error: no frontmatter in"
        The file "$MODULE_MD" should be empty file
      End
    End
  End

  Describe "Given: an existing module.md without frontmatter"
    # shellcheck disable=SC2329
    print_seeded_session() { printf '%s\n' '{"active":"other-ns/other-mod","modules":{}}'; }
    # shellcheck disable=SC2329
    seed_session_json() {
      mkdir -p "$DECKRD_LOCAL_DATA"
      print_seeded_session >"${DECKRD_LOCAL_DATA}/session.json"
    }
    # shellcheck disable=SC2329
    session_json_is_seeded() {
      cmp -s "${DECKRD_LOCAL_DATA}/session.json" <(print_seeded_session)
    }
    Before "setup_existing_module_md '# my-mod' 'custom body'" "seed_session_json"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Error] T-CLI-MWR-06: Should: exit 1 with an error and change or create nothing"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 1
        The output should equal ""
        The stderr should equal "Error: no frontmatter in ${MODULE_MD}"
        Assert module_md_is '# my-mod' 'custom body'
        Assert session_json_is_seeded
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/requirements" should not be exist
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/specifications" should not be exist
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/implementation" should not be exist
        The path "${DECKRD_DOCS_DIR}/my-ns/my-mod/tasks" should not be exist
      End
    End

    Describe "When: run module.sh with --force and no --test-scope"
      It "[Edge] T-CLI-MWR-21: Should: succeed and leave module.md unchanged"
        When run bash "$SCRIPT" my-ns/my-mod --force
        The status should equal 0
        The output should include "Session updated"
        Assert module_md_is '# my-mod' 'custom body'
      End
    End
  End

  # shellcheck disable=SC2329
  write_crlf_module_md() { printf '%s\r\n' "$@" >"$MODULE_MD"; }
  # shellcheck disable=SC2329
  crlf_module_md_is() { cmp -s "$MODULE_MD" <(printf '%s\r\n' "$@"); }
  # No read precedes the write, so _FM_SCALAR_CACHE cannot answer the asserted read
  # shellcheck disable=SC2329
  write_scope_abc() {
    source_module_script
    set_meta_scope "$MODULE_MD" ABC
  }

  Describe "Given: an existing CRLF module.md with an empty test_scope line"
    Before "setup_existing_module_md" "write_crlf_module_md --- 'title: my-mod' 'test_scope:' --- 'custom body'"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Edge] T-CLI-MWR-08: Should: fill the empty line with CRLF and keep the other lines"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 0
        The output should include "Session updated"
        Assert crlf_module_md_is '---' 'title: my-mod' 'test_scope: ABC' '---' 'custom body'
      End
    End

    Describe "When: call fm_read_scalar for test_scope after set_meta_scope ABC"
      Before "write_scope_abc"

      It "[Edge] T-CLI-MWR-12: Should: read the filled test_scope as ABC without CR"
        When call fm_read_scalar "$MODULE_MD" test_scope
        The status should equal 0
        The output should equal "ABC"
      End
    End
  End

  Describe "Given: an existing CRLF module.md without test_scope"
    Before "setup_existing_module_md" "write_crlf_module_md --- 'title: my-mod' --- 'custom body'"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Edge] T-CLI-MWR-07: Should: add the test_scope line with CRLF and keep the other lines"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 0
        The output should include "Session updated"
        Assert crlf_module_md_is '---' 'test_scope: ABC' 'title: my-mod' '---' 'custom body'
      End
    End

    Describe "When: call fm_read_scalar for test_scope after set_meta_scope ABC"
      Before "write_scope_abc"

      It "[Edge] T-CLI-MWR-11: Should: read the added test_scope as ABC without CR"
        When call fm_read_scalar "$MODULE_MD" test_scope
        The status should equal 0
        The output should equal "ABC"
      End
    End
  End

  Describe "Given: an existing module.md with test_scope only in the body"
    Before "setup_existing_module_md --- 'title: my-mod' --- '' 'test_scope: XYZ'"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Edge] T-CLI-MWR-09: Should: add test_scope to the frontmatter and keep the body line"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 0
        The output should include "Session updated"
        Assert module_md_is '---' 'test_scope: ABC' 'title: my-mod' '---' '' 'test_scope: XYZ'
      End
    End
  End

  Describe "Given: an existing module.md with an empty test_scope line in both the frontmatter and the body"
    Before "setup_existing_module_md --- 'title: my-mod' 'test_scope:' --- '' 'test_scope:'"

    Describe "When: run module.sh with --force --test-scope ABC"
      It "[Edge] T-CLI-MWR-10: Should: fill the frontmatter line only and keep the body line"
        When run bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC
        The status should equal 0
        The output should include "Session updated"
        Assert module_md_is '---' 'title: my-mod' 'test_scope: ABC' '---' '' 'test_scope:'
      End
    End
  End

  # A frontmatter with no closing --- has no boundary between frontmatter and body
  Describe "Given: an existing module.md whose frontmatter has no closing ---"
    Before "setup_existing_module_md --- 'title: my-mod' '' 'custom body' 'test_scope:'" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-01-01-01] - the call is rejected before anything is written"
        It "[Error] T-CLI-MWR-13: Should: return 1 with an error and leave module.md unchanged"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 1
          The stderr should include "frontmatter"
          Assert module_md_is '---' 'title: my-mod' '' 'custom body' 'test_scope:'
        End
      End
    End
  End

  Describe "Given: an existing module.md whose frontmatter has no closing --- and no test_scope line"
    Before "setup_existing_module_md --- 'title: my-mod' 'custom body'" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-01-01-01] - the call is rejected before a test_scope line is inserted"
        It "[Error] T-CLI-MWR-14: Should: return 1 with an error and leave module.md unchanged"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 1
          The stderr should include "Error: unclosed frontmatter in"
          Assert module_md_is '---' 'title: my-mod' 'custom body'
        End
      End
    End
  End

  Describe "Given: an existing module.md with a closed frontmatter and no test_scope line"
    Before "setup_existing_module_md --- 'title: my-mod' --- 'custom body'" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-01-01-01] - the test_scope line is added directly after the opening ---"
        It "[Normal] T-CLI-MWR-15: Should: return 0 and add only the test_scope line as line 2"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 0
          Assert module_md_is '---' 'test_scope: ABC' 'title: my-mod' '---' 'custom body'
        End
      End
    End
  End

  Describe "Given: an existing CRLF module.md with test_scope only in the body"
    Before "setup_existing_module_md" "write_crlf_module_md --- 'title: my-mod' --- 'test_scope: XYZ'" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-01-01-01] - the test_scope search stops at the CRLF closing"
        It "[Normal] T-CLI-MWR-16: Should: return 0, add test_scope as line 2 and keep the body line"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 0
          Assert crlf_module_md_is '---' 'test_scope: ABC' 'title: my-mod' '---' 'test_scope: XYZ'
        End
      End
    End
  End

  Describe "Given: an existing CRLF module.md with an empty test_scope line in both the frontmatter and the body"
    Before "setup_existing_module_md" "write_crlf_module_md --- 'title: my-mod' 'test_scope:' --- 'test_scope:'" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-01-01-02] - the rewrite stops at the CRLF closing"
        It "[Normal] T-CLI-MWR-17: Should: return 0, fill the frontmatter line only and keep the body line"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 0
          Assert crlf_module_md_is '---' 'title: my-mod' 'test_scope: ABC' '---' 'test_scope:'
        End
      End
    End
  End

  Describe "Given: an existing module.md whose only closing candidate is --- with a trailing space"
    Before "setup_existing_module_md --- 'title: my-mod' '--- ' 'custom body'" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-01-02-01] - the call is rejected as unclosed"
        It "[Error] T-CLI-MWR-18: Should: return 1 with an error and leave module.md unchanged"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 1
          The stderr should equal "Error: unclosed frontmatter in ${MODULE_MD}"
          Assert module_md_is '---' 'title: my-mod' '--- ' 'custom body'
        End
      End
    End
  End

  Describe "Given: an existing module.md whose only closing candidate is a final --- without newline"
    # shellcheck disable=SC2329
    print_module_md_without_final_newline() { printf -- '---\ntitle: my-mod\n---'; }
    # shellcheck disable=SC2329
    write_module_md_without_final_newline() { print_module_md_without_final_newline >"$MODULE_MD"; }
    # shellcheck disable=SC2329
    module_md_is_without_final_newline() { cmp -s "$MODULE_MD" <(print_module_md_without_final_newline); }
    Before "setup_existing_module_md" "write_module_md_without_final_newline" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-01-02-02] - the call is rejected as unclosed"
        It "[Error] T-CLI-MWR-19: Should: return 1 with an error and leave module.md byte-identical"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 1
          The stderr should equal "Error: unclosed frontmatter in ${MODULE_MD}"
          Assert module_md_is_without_final_newline
        End
      End
    End
  End

  Describe "Given: an existing module.md with --- plus a trailing space before an empty test_scope line"
    Before "setup_existing_module_md --- 'title: my-mod' '--- ' 'test_scope:' --- 'custom body'" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-01-03-01] - the line is not a closing and test_scope is filled in place"
        It "[Edge] T-CLI-MWR-20: Should: return 0 and fill the empty line without adding another"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 0
          Assert module_md_is '---' 'title: my-mod' '--- ' 'test_scope: ABC' '---' 'custom body'
        End
      End
    End
  End

  Describe "Given: an existing module.md and a make_temp_beside that records its call"
    # shellcheck disable=SC2329
    stub_recording_make_temp_beside() {
      make_temp_beside() {
        printf '%s' "$1" >"${DECKRD_TMPDIR}/beside.arg"
        : >"${DECKRD_TMPDIR}/beside.tmp"
        printf '%s\n' "${DECKRD_TMPDIR}/beside.tmp"
      }
    }
    Before "setup_existing_module_md --- 'title: my-mod' --- 'custom body'" "source_module_script" "stub_recording_make_temp_beside"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-02-01-01] - module.md is written through that temporary file"
        It "[Normal] T-CLI-MWR-23: Should: pass module.md to make_temp_beside, add test_scope and remove the file"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 0
          The contents of file "${DECKRD_TMPDIR}/beside.arg" should equal "$MODULE_MD"
          Assert module_md_is '---' 'test_scope: ABC' 'title: my-mod' '---' 'custom body'
          The path "${DECKRD_TMPDIR}/beside.tmp" should not be exist
        End
      End
    End
  End

  Describe "Given: an existing module.md and make_temp_beside fails"
    # shellcheck disable=SC2329
    stub_failing_make_temp_beside() { make_temp_beside() { return 1; }; }
    Before "setup_existing_module_md --- 'title: my-mod' --- 'custom body'" "source_module_script" "stub_failing_make_temp_beside"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-02-02-01] - the call fails before anything is written"
        It "[Error] T-CLI-MWR-24: Should: return 1 with no further message and keep module.md"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 1
          The stderr should equal ""
          Assert module_md_is '---' 'title: my-mod' '---' 'custom body'
        End
      End
    End
  End

  Describe "Given: an existing module.md and writing the temporary file fails"
    Before "setup_existing_module_md --- 'title: my-mod' --- 'custom body'" "source_module_script" "stub_failing_rewrite"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-02-02-02] - the failed rewrite leaves module.md and no temporary file"
        It "[Error] T-CLI-MWR-22: Should: return 1, keep module.md and leave no temporary file"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 1
          Assert module_md_is '---' 'title: my-mod' '---' 'custom body'
          Assert module_tmp_is_absent
        End
      End
    End
  End

  Describe "Given: a read-only module.md"
    # shellcheck disable=SC2329
    make_module_md_read_only() { chmod 444 "$MODULE_MD"; }
    Skip if "chmod cannot block writing here" chmod_cannot_block_write
    Before "setup_existing_module_md --- 'title: my-mod' --- 'custom body'" "make_module_md_read_only" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-02-02-03] - the failed write-back keeps module.md and leaves no temporary file"
        It "[Error] T-CLI-MWR-25: Should: return 1, keep module.md and leave no temporary file"
          # Empty stdin: a mv over a read-only file must not stop at a prompt
          Data ''
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 1
          The stderr should be present
          Assert module_md_is '---' 'title: my-mod' '---' 'custom body'
          Assert module_tmp_is_absent
        End
      End
    End
  End

  Describe "Given: a module.md of mode 0644"
    # shellcheck disable=SC2329
    make_module_md_mode_0644() { chmod 644 "$MODULE_MD"; }
    Skip if "chmod has no effect here" chmod_has_no_effect
    Before "setup_existing_module_md --- 'title: my-mod' --- 'custom body'" "make_module_md_mode_0644" "source_module_script"

    Describe "When: call set_meta_scope with ABC"
      Describe "Then: [T-02-03-01] - the write-back keeps the permissions"
        It "[Edge] T-CLI-MWR-26: Should: return 0 and keep module.md at mode 0644"
          When call set_meta_scope "$MODULE_MD" ABC
          The status should equal 0
          The value "$(stat -c %a "$MODULE_MD")" should equal "644"
        End
      End
    End
  End

  Describe "Given: ABC was written into an existing module.md by --force --test-scope ABC"
    # shellcheck disable=SC2329
    write_abc_first() { bash "$SCRIPT" my-ns/my-mod --force --test-scope ABC >/dev/null 2>&1; }
    Before "setup_existing_module_md --- 'title: my-mod' ---"
    Before "write_abc_first"

    Describe "When: run module.sh for another module with --test-scope ABC"
      It "[Edge] T-CLI-MWR-04: Should: exit 1 as a conflict and create no directory for the other module"
        When run bash "$SCRIPT" my-ns/third-mod --test-scope ABC
        The status should equal 1
        The stderr should include "conflicts with an existing module"
        The stderr should include "my-ns/my-mod/workspaces/module/module.md"
        The path "${DECKRD_DOCS_DIR}/my-ns/third-mod" should not be exist
      End
    End
  End
End
# ============================================================================
# module.sh: switch_module
# ============================================================================

_ACM_ENTRY='{"current_step":"req","completed":["module","req"],"documents":{"req":"x.md"},"test_scope":"MM"}'

# Helper: sandbox with my-ns/my-mod registered and another module active
# shellcheck disable=SC2329
setup_registered_module() {
  setup_deckrd_tmpdir
  mkdir -p "${DECKRD_DOCS_DIR}/my-ns/my-mod"
  write_session_fixture "{\"active\":\"my-ns/other\",\"modules\":{\"my-ns/my-mod\":${_ACM_ENTRY}}}"
}

# Helper: parse a command line the way main does, to set up OPTIONS
# shellcheck disable=SC2329
parse_fixture_args() {
  init_vars
  parse_module_args "$@"
}

Describe "T-CLI-SWM: module.sh: switch_module"
  Before "setup_registered_module" "load_module_functions" "parse_fixture_args my-ns/my-mod"
  After "teardown_deckrd_tmpdir"

  Describe "When: normal cases"
    It "[Normal] T-CLI-SWM-01: registered module -> status 0, active switched, entry unchanged"
      When call switch_module my-ns/my-mod
      The status should equal 0
      The stdout should equal "Switched active module: my-ns/my-mod"
      The stderr should equal ""
      The value "$(session_query '.active')" should equal "my-ns/my-mod"
      The value "$(session_query '.modules["my-ns/my-mod"] | tojson')" should equal "$_ACM_ENTRY"
    End
  End
End

# ============================================================================
# module.sh: create_module
# ============================================================================

# Helper: print the names of the module subdirectories on one line
# shellcheck disable=SC2329
module_subdirs() { (cd "${DECKRD_DOCS_DIR}/$1" && printf '%s ' */); }

Describe "T-CLI-CRM: module.sh: create_module"
  Before "setup_deckrd_tmpdir" "load_module_functions" "parse_fixture_args my-ns/my-mod"
  After "teardown_deckrd_tmpdir"

  Describe "When: normal cases"
    It "[Normal] T-CLI-CRM-01: new module -> status 0, directories, module.md and session.json created"
      When call create_module my-ns/my-mod go
      The status should equal 0
      The line 1 of stdout should equal "Initializing module: my-ns/my-mod"
      The stdout should include "Module meta: "
      The stdout should include "Session updated: "
      The stderr should equal ""
      The value "$(module_subdirs my-ns/my-mod)" should equal "implementation/ requirements/ specifications/ tasks/ workspaces/ "
      The contents of file "${DECKRD_DOCS_DIR}/my-ns/my-mod/workspaces/module/module.md" should include "test_scope: MM"
      The value "$(session_query '[.active, .prog] | join(",")')" should equal "my-ns/my-mod,go"
    End
  End
End

# ============================================================================
# module.sh: activate_module
# ============================================================================

Describe "T-CLI-ACM: module.sh: activate_module"
  Before "setup_registered_module" "load_module_functions"
  After "teardown_deckrd_tmpdir"

  Describe "When: normal cases"
    It "[Normal] T-CLI-ACM-01: existing directory without --force -> switches and keeps the progress"
      parse_fixture_args my-ns/my-mod
      When call activate_module my-ns/my-mod ""
      The status should equal 0
      The stdout should equal "Switched active module: my-ns/my-mod"
      The value "$(session_query '.modules["my-ns/my-mod"] | tojson')" should equal "$_ACM_ENTRY"
    End

    It "[Normal] T-CLI-ACM-02: existing directory with --force -> re-creates and resets the entry"
      parse_fixture_args my-ns/my-mod --force
      When call activate_module my-ns/my-mod ""
      The status should equal 0
      The line 1 of stdout should equal "Initializing module: my-ns/my-mod"
      The value "$(session_query '.modules["my-ns/my-mod"].current_step')" should equal "module"
    End
  End
End

# ============================================================================
# module.sh: a failing creation step stops main
# ============================================================================

Describe "T-CLI-MCF: module.sh: main stops at a failing creation step"
  # Helper: sandbox with a session.json and a pristine copy of it
  # shellcheck disable=SC2329
  setup_creation_failure() {
    setup_deckrd_tmpdir_with_project
    write_session_fixture '{"active":"other-ns/other-mod","modules":{}}'
    cp "${DECKRD_LOCAL_DATA}/session.json" "${DECKRD_TMPDIR}/session.orig.json"
    MODULE_DIR="${DECKRD_DOCS_DIR}/my-ns/my-mod"
  }
  # Helper: run module.sh for my-ns/my-mod --force inside the sandbox
  # shellcheck disable=SC2329
  run_module_force() {
    cd "$DECKRD_TMPDIR" && env -u SESSION_FILE PROJECT_ROOT="$DECKRD_TMPDIR" bash "$SCRIPT" my-ns/my-mod --force "$@"
  }
  Before "setup_creation_failure"
  After "teardown_deckrd_tmpdir"

  Describe "Given: requirements is a regular file"
    # shellcheck disable=SC2329
    block_requirements() { mkdir -p "$MODULE_DIR" && : >"${MODULE_DIR}/requirements"; }
    Before "block_requirements"

    Describe "When: run module.sh with --force"
      Describe "Then: [T-01-01-01] - main stops before module.md and session.json"
        It "[Error] T-CLI-MCF-01: Should: exit 1 naming the directory and write neither module.md nor session.json"
          When run run_module_force
          The status should equal 1
          The stderr should include "Error: failed to create directory: ${MODULE_DIR}/requirements"
          The output should not include "Session updated"
          The path "${MODULE_DIR}/workspaces/module/module.md" should not be exist
          Assert session_unchanged
        End
      End
    End
  End

  Describe "Given: workspaces/module is a regular file"
    # shellcheck disable=SC2329
    block_meta_dir() { mkdir -p "${MODULE_DIR}/workspaces" && : >"${MODULE_DIR}/workspaces/module"; }
    Before "block_meta_dir"

    Describe "When: run module.sh with --force"
      Describe "Then: [T-01-01-02] - main stops before session.json"
        It "[Error] T-CLI-MCF-02: Should: exit 1 and print neither Module meta nor Session updated"
          When run run_module_force
          The status should equal 1
          The stderr should be present
          The output should not include "Module meta:"
          The output should not include "Session updated"
          Assert session_unchanged
        End
      End
    End
  End

  Describe "Given: module.md has no test_scope and the rewrite fails"
    # shellcheck disable=SC2329
    seed_module_md() {
      MODULE_MD="${MODULE_DIR}/workspaces/module/module.md"
      mkdir -p "${MODULE_MD%/*}"
      printf '%s\n' --- 'title: my-mod' --- 'custom body' >"$MODULE_MD"
      cp "$MODULE_MD" "${DECKRD_TMPDIR}/module.orig.md"
    }
    # shellcheck disable=SC2329
    run_module_force_failing_rewrite() {
      stub_failing_rewrite
      export -f awk
      run_module_force --test-scope ABC
    }
    Before "seed_module_md"

    Describe "When: run module.sh with --force --test-scope ABC"
      Describe "Then: [T-01-01-03] - main stops before session.json"
        It "[Error] T-CLI-MCF-03: Should: exit 1 and leave module.md and session.json unchanged"
          When run run_module_force_failing_rewrite
          The status should equal 1
          The output should not include "Module meta:"
          The output should not include "Session updated"
          Assert cmp -s "$MODULE_MD" "${DECKRD_TMPDIR}/module.orig.md"
          Assert session_unchanged
        End
      End
    End
  End
End
