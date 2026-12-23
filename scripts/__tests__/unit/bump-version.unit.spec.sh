#!/usr/bin/env bash
# src: scripts/__tests__/unit/bump-version.unit.spec.sh
# @(#) : BDD unit tests for bump-version.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
# Sourcing skips main (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/bump-version.sh"

Describe "T-BV-SR: source guard"
  Describe "Given: the script file"
    Describe "When: it is sourced from another shell"
      Describe "Then: [T-01-01] - defines the functions without running main"
        It "[Normal] T-BV-SR-01: sourcing prints nothing and returns 0"
          When run bash -c '. "$1" && declare -F main > /dev/null' _ "${SHELLSPEC_PROJECT_ROOT}/scripts/bump-version.sh"
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

# Creates the directories that hold the version files of plugin <name>
_make_dirs() {
  mkdir -p "$1/.claude-plugin" "$1/skills/$2/.claude-plugin" "$1/skills/$2/skills/$2"
}

_setup_tree() {
  _TREE="$(make_spec_tmpdir)"
  _make_dirs "$_TREE" a
  printf '{\n  "version": "0.1.0",\n  "dep": { "version": "9.9.9" }\n}\n' >"${_TREE}/package.json"
  printf '{ "metadata": { "version": "0.2.0" } }\n' >"${_TREE}/.claude-plugin/marketplace.json"
  printf '{ "name": "a" }\n' >"${_TREE}/skills/a/.claude-plugin/plugin.json"
  printf -- '---\nmetadata:\n  version: 0.1.0\n---\nversion: 0.1.0\n' >"${_TREE}/skills/a/skills/a/SKILL.md"
}

_teardown_tree() {
  rm -rf "$_TREE"
}

# Runs main against the fixture tree
_main_in_tree() {
  PROJECT_ROOT="$_TREE"
  main "$@"
}

# Runs main against the fixture tree, then prints one of its files
_bump_and_cat() {
  local file="$1"
  shift
  _main_in_tree "$@" >/dev/null && cat "${_TREE}/${file}"
}

# Runs main against the fixture tree, then prints only the lines about one of its files
_report_of() {
  local file="$1"
  shift
  _main_in_tree "$@" | grep -F " $file"
}

Describe "T-BV-MN: main"
  BeforeEach '_setup_tree'
  AfterEach '_teardown_tree'

  Describe "Given: a tree with old versions"
    Describe "When: main is called with a new version"
      Describe "Then: [T-03-01] - rewrites the version of each file"
        It "[Normal] T-BV-MN-01: package.json: only the first version is replaced"
          When run _bump_and_cat package.json 1.0.0
          The line 2 of output should eq '  "version": "1.0.0",'
          The line 3 of output should eq '  "dep": { "version": "9.9.9" }'
        End

        It "[Normal] T-BV-MN-02: marketplace.json is updated"
          When run _bump_and_cat .claude-plugin/marketplace.json 1.0.0
          The output should include '"version": "1.0.0"'
        End

        It "[Edge] T-BV-MN-03: SKILL.md: only the indented metadata line is replaced"
          When run _bump_and_cat skills/a/skills/a/SKILL.md 1.0.0
          The line 3 of output should eq "  version: 1.0.0"
          The line 5 of output should eq "version: 0.1.0"
        End

        It "[Edge] T-BV-MN-04: multi-digit numbers are accepted"
          When run _bump_and_cat package.json 10.20.999
          The line 2 of output should eq '  "version": "10.20.999",'
        End
      End

      Describe "Then: [T-03-02] - leaves the files as they are"
        It "[Normal] T-BV-MN-05: --dry-run does not modify a file"
          When run _bump_and_cat package.json --dry-run 1.0.0
          The line 2 of output should eq '  "version": "0.1.0",'
        End

        It "[Edge] T-BV-MN-06: a file already at the version is reported as skipped"
          When run _main_in_tree 0.1.0
          The status should be success
          The output should include "–"
          The output should include "Done."
        End
      End

      Describe "Then: [T-03-04] - does not report a file it cannot update"
        It "[Error] T-BV-MN-08: a file without a version is reported as skipped"
          When run _report_of skills/a/.claude-plugin/plugin.json 1.0.0
          The output should include "–"
          The output should not include "→"
        End
      End

      Describe "Then: [T-03-05] - leaves a version that is not plain X.Y.Z"
        _setup_prerelease() {
          printf '{\n  "version": "1.0.0-beta",\n  "dep": { "version": "9.9.9" }\n}\n' >"${_TREE}/package.json"
          printf -- '---\nmetadata:\n  version: 1.0.0-beta\n---\n' >"${_TREE}/skills/a/skills/a/SKILL.md"
        }
        BeforeEach '_setup_prerelease'

        It "[Edge] T-BV-MN-09: a later dependency version is not rewritten"
          When run _bump_and_cat package.json 2.0.0
          The line 2 of output should eq '  "version": "1.0.0-beta",'
          The line 3 of output should eq '  "dep": { "version": "9.9.9" }'
        End

        It "[Edge] T-BV-MN-10: a prerelease SKILL.md is reported as skipped"
          When run _report_of skills/a/skills/a/SKILL.md 2.0.0
          The output should include "–"
          The output should not include "→"
        End

        It "[Edge] T-BV-MN-11: a prerelease package.json is reported as skipped"
          When run _report_of package.json 2.0.0
          The output should include "–"
          The output should not include "→"
        End
      End

      Describe "Then: [T-03-03] - stops on an invalid version"
        Parameters
          "01" ""
          "02" " 1.0.0"
          "03" "1.0.0 "
          "04" "1.0"
          "05" "1.0.0.0"
          "06" "   "
        End

        It "[Error] T-BV-MN-07-$1: rejects '$2' without output"
          When run _main_in_tree "$2"
          The status should be failure
          The stderr should be present
          The output should eq ""
        End
      End
    End
  End
End

Describe "T-BV-PA: _parse_args"
  Describe "Given: the script is sourced with default settings"
    Describe "When: _parse_args is called with arguments"
      Describe "Then: [T-01-01] - sets the configuration and returns 0"
        It "[Normal] T-BV-PA-01: a version sets _NEW_VERSION and keeps dry-run off"
          When call _parse_args 0.7.0
          The status should be success
          The variable _NEW_VERSION should eq "0.7.0"
          The variable _DRY_RUN should eq "false"
        End

        It "[Normal] T-BV-PA-02: --dry-run sets _DRY_RUN"
          When call _parse_args --dry-run 0.7.0
          The status should be success
          The variable _DRY_RUN should eq "true"
        End
      End

      Describe "Then: [T-02-01] - shows the usage and returns 1"
        It "[Error] T-BV-PA-03: no version -> usage"
          When call _parse_args
          The status should be failure
          The stderr should start with "Usage:"
        End

        It "[Edge] T-BV-PA-04: -h -> usage"
          When call _parse_args -h
          The status should be failure
          The stderr should start with "Usage:"
        End

        It "[Edge] T-BV-PA-09: --help -> usage"
          When call _parse_args --help
          The status should be failure
          The stderr should start with "Usage:"
        End

        It "[Edge] T-BV-PA-10: --dry-run without a version -> usage"
          When call _parse_args --dry-run
          The status should be failure
          The stderr should start with "Usage:"
        End

        It "[Error] T-BV-PA-05: extra argument -> Unexpected argument"
          When call _parse_args 0.7.0 0.8.0
          The status should be failure
          The stderr should start with "Error: Unexpected argument: 0.8.0"
        End

        It "[Error] T-BV-PA-06: unknown option -> Unknown option"
          When call _parse_args -x
          The status should be failure
          The stderr should start with "Error: Unknown option: -x"
        End

        It "[Error] T-BV-PA-11: --dry-run=1 -> does not take a value"
          When call _parse_args --dry-run=1 0.7.0
          The status should be failure
          The stderr should start with "Error: --dry-run does not take a value"
        End

        It "[Edge] T-BV-PA-08: a version followed by another line -> not a valid semver"
          When call _parse_args $'1.0.0\nfoo'
          The status should be failure
          The stderr should include "is not a valid semver"
        End

        It "[Error] T-BV-PA-07: non-semver version -> not a valid semver"
          When call _parse_args v0.7.0
          The status should be failure
          The stderr should include "is not a valid semver"
        End
      End
    End
  End
End

# ── T-BV-RT: PROJECT_ROOT of the script ──────────────────────────────────────
# Every Case runs a COPY of the script inside a fixture repo (FIX), never the real tree.

_rt_hash_files() {
  (cd "$1" && find . -name .git -prune -o -type f -exec sha256sum {} + | sort)
}

_rt_make_repo() {
  local dir="$1" name="$2"
  _make_dirs "$dir" "$name"
  printf '{\n  "version": "0.1.0"\n}\n' >"${dir}/package.json"
  printf '{ "metadata": { "version": "0.1.0" } }\n' >"${dir}/.claude-plugin/marketplace.json"
  printf '{\n  "version": "0.1.0"\n}\n' >"${dir}/skills/${name}/.claude-plugin/plugin.json"
  printf -- '---\nmetadata:\n  version: 0.1.0\n---\n' >"${dir}/skills/${name}/skills/${name}/SKILL.md"
  GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 git -C "$dir" init -q
}

_rt_setup() {
  FIX="$(make_spec_tmpdir)"
  OTHER="$(make_spec_tmpdir)"
  PLAIN="$(make_spec_tmpdir)"
  _rt_make_repo "$FIX" a
  _rt_make_repo "$OTHER" o
  mkdir -p "${FIX}/scripts/libs"
  cp "${SHELLSPEC_PROJECT_ROOT}/scripts/bump-version.sh" "${FIX}/scripts/"
  cp "${SHELLSPEC_PROJECT_ROOT}/scripts/libs/args.lib.sh" "${FIX}/scripts/libs/"
  _RT_OTHER_BEFORE="$(_rt_hash_files "$OTHER")"
}

_rt_teardown() {
  rm -rf "$FIX" "$OTHER" "$PLAIN"
}

# Runs <script> from <cwd>, then prints the FIX version and whether OTHER changed
# _rt_bump_via <cwd> <script> [args...]
_rt_bump_via() {
  local rc=0 out other=changed
  out="$(cd "$1" && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 bash "$2" "${@:3}" 2>&1)" || rc=$?
  [[ "$(_rt_hash_files "$OTHER")" == "$_RT_OTHER_BEFORE" ]] && other=unchanged
  printf '%s\nfix=%s other=%s\n' "$out" "$(grep -m1 -oE '[0-9]+\.[0-9]+\.[0-9]+' "${FIX}/package.json")" "$other"
  return "$rc"
}

# Runs the fixture script by its absolute path
# _rt_bump <cwd> [args...]
_rt_bump() {
  _rt_bump_via "$1" "${FIX}/scripts/bump-version.sh" "${@:2}"
}

_rt_no_symlink() {
  ! { ln -s "$OTHER" "${PLAIN}/l" 2>/dev/null && [[ -L ${PLAIN}/l ]]; }
}

_rt_bump_via_symlink() {
  ln -s "${FIX}/scripts/bump-version.sh" "${OTHER}/bump.sh"
  _rt_bump_via "$OTHER" ./bump.sh "$@"
}

_rt_bump_without_git() {
  rm -rf "${FIX:?}/.git"
  _rt_bump "$OTHER" "$@"
}

_rt_real_hashes() {
  (cd "$SHELLSPEC_PROJECT_ROOT" && sha256sum package.json deckrd.json .claude-plugin/marketplace*.json \
    skills/*/.claude-plugin/plugin.json skills/*/skills/*/SKILL.md 2>/dev/null)
}

Describe "T-BV-RT: PROJECT_ROOT"
  BeforeAll '_RT_REAL_BEFORE="$(_rt_real_hashes)"'
  BeforeEach '_rt_setup'
  AfterEach '_rt_teardown'

  Describe "Given: a script copy inside its own repo and another repo elsewhere"
    Describe "When: it runs from the other repo"
      Describe "Then: [T-01-01] - the target is the repo the script belongs to"
        It "[Normal] T-BV-RT-01: the script's repo is bumped, the other repo is untouched"
          When run _rt_bump "$OTHER" 1.0.0
          The status should be success
          The output should include "fix=1.0.0 other=unchanged"
        End
      End
    End

    Describe "When: --dry-run runs from the other repo"
      Describe "Then: [T-01-02] - the plan is for the script's repo and nothing is written"
        It "[Normal] T-BV-RT-05: plans skills/a, changes no file"
          When run _rt_bump "$OTHER" --dry-run 1.0.0
          The status should be success
          The output should include "(dry-run)"
          The output should include "0.1.0 → 1.0.0 skills/a/.claude-plugin/plugin.json"
          The output should not include "skills/o/"
          The output should include "fix=0.1.0 other=unchanged"
        End
      End
    End

    Describe "When: it is invoked through a relative path from the other repo"
      Describe "Then: [T-01-03] - the script's repo is bumped"
        It "[Edge] T-BV-RT-06: ../<fixture>/scripts/bump-version.sh"
          When run _rt_bump_via "$OTHER" "../${FIX##*/}/scripts/bump-version.sh" 1.0.0
          The status should be success
          The output should include "fix=1.0.0 other=unchanged"
        End
      End
    End

    Describe "When: it is invoked through a symlink in the other repo"
      Describe "Then: [T-01-03] - the symlink is resolved to the script's repo"
        It "[Edge] T-BV-RT-07: ./bump.sh -> <fixture>/scripts/bump-version.sh"
          Skip if "symlinks are unavailable" _rt_no_symlink
          When run _rt_bump_via_symlink 1.0.0
          The status should be success
          The output should include "fix=1.0.0 other=unchanged"
        End
      End
    End

    Describe "When: the script is outside any git repo and runs from the other repo"
      Describe "Then: [T-01-03] - the root is the script's parent directory"
        It "[Edge] T-BV-RT-08: no git repository around the script"
          When run _rt_bump_without_git 1.0.0
          The status should be success
          The output should include "fix=1.0.0 other=unchanged"
        End
      End
    End

    Describe "When: it runs from its own repo"
      Describe "Then: [T-01-01] - the repo is bumped"
        It "[Normal] T-BV-RT-02: from the repo root"
          When run _rt_bump "$FIX" 1.0.0
          The status should be success
          The output should include "fix=1.0.0 other=unchanged"
        End
      End
    End

    Describe "When: it runs from a subdirectory of its own repo"
      Describe "Then: [T-01-01] - the repo root is bumped"
        It "[Normal] T-BV-RT-03: from skills/a"
          When run _rt_bump "${FIX}/skills/a" 1.0.0
          The status should be success
          The output should include "fix=1.0.0 other=unchanged"
        End
      End
    End

    Describe "When: it runs from a directory outside any repo"
      Describe "Then: [T-01-01] - the script's repo is bumped"
        It "[Normal] T-BV-RT-04: from a plain directory"
          When run _rt_bump "$PLAIN" 1.0.0
          The status should be success
          The output should include "fix=1.0.0 other=unchanged"
        End
      End
    End
  End

  Describe "Given: the whole group above has run"
    Describe "When: the real repo's version files are hashed again"
      Describe "Then: [T-01-04] - none of them was written"
        It "[Normal] T-BV-RT-09: the hashes equal those taken before the group"
          When call _rt_real_hashes
          The output should include "package.json"
          The output should eq "$_RT_REAL_BEFORE"
        End
      End
    End
  End
End