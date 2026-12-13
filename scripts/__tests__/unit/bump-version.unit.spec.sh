#!/usr/bin/env bash
# src: scripts/__tests__/unit/bump-version.unit.spec.sh
# @(#) : BDD unit tests for bump-version.sh - _parse_args
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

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

_setup_tree() {
  _TREE="$(mktemp -d)"
  mkdir -p "${_TREE}/.claude-plugin" "${_TREE}/skills/a/.claude-plugin" "${_TREE}/skills/a/skills/a"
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
