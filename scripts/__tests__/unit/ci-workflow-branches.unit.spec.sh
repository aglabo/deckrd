#!/usr/bin/env bash
# src: scripts/__tests__/unit/ci-workflow-branches.unit.spec.sh
# @(#) : BDD unit tests for the branch filters of the CI workflows
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# ============================================================================
# Target
# ============================================================================

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"

# ============================================================================
# Internal helpers
# ============================================================================

# constants

# Directory of the workflow files under test
_WORKFLOW_DIR="${SHELLSPEC_PROJECT_ROOT}/.github/workflows"

# Every workflow file under test
_WORKFLOWS=(
  "${_WORKFLOW_DIR}/ci-test-shellspec.yml"
  "${_WORKFLOW_DIR}/ci-docs-qa.yml"
  "${_WORKFLOW_DIR}/ci-workflows-qa.yml"
  "${_WORKFLOW_DIR}/ci-scan-secrets.yml"
)

# functions

##
# @description Split workflow lines by whether they are `on.pull_request.branches` entries
# @arg $1 string Part to print: `inside` (the entries, unquoted) or `outside` (every other line)
# @arg $@ string Workflow file paths
# @stdout One line per selected line; only the block list style is read as entries
# @exitcode Non-zero if a file cannot be read
_split_workflow_lines() {
  local part="$1"
  shift
  awk -v part="$part" '
    function outside() { if (part == "outside") print }
    FNR == 1 { in_on = in_pr = in_list = 0 }
    { sub(/\r$/, "") }
    /^[[:space:]]*(#|$)/ { outside(); next }
    in_list && /^ *- / {
      if (part == "inside") {
        sub(/^ *- */, "")
        sub(/[[:space:]]+#.*$/, "")
        gsub(/["\047]/, "")
        print
      }
      next
    }
    { outside(); indent = match($0, /[^ ]/) - 1 }
    indent == 0 { in_on = /^on:/; in_pr = in_list = 0; next }
    in_on && indent == 2 { in_pr = /^  pull_request:/; in_list = 0; next }
    in_pr && indent == 4 { in_list = /^    branches:/ }
  ' "$@"
}

##
# @description Print the `on.pull_request.branches` entries of a workflow
# @arg $1 string Workflow file path
# @stdout One branch pattern per line, unquoted
# @exitcode Non-zero if the file cannot be read
_pull_request_branches() {
  _split_workflow_lines inside "$1"
}

##
# @description Print the lines of workflows other than the `on.pull_request.branches` entries
# @arg $@ string Workflow file paths
# @stdout The other lines of every file, including comments and blank lines
# @exitcode Non-zero if a file cannot be read
_lines_outside_pull_request_branches() {
  _split_workflow_lines outside "$@"
}

##
# @description Report the long-standing branches that a `pull_request.branches` list lacks
# @arg $@ string Workflow file paths, each checked on its own
# @stdout One `<file name>: <branch>` line per missing entry
# @exitcode Non-zero if a file cannot be read
_missing_pull_request_branches() {
  local path entries branch
  for path in "$@"; do
    entries="$(_pull_request_branches "$path")" || return 1
    for branch in main master releases; do
      # whole-line match: `releases-old` is not `releases`
      grep -qxF -- "$branch" <<<"$entries" || echo "${path##*/}: ${branch}"
    done
  done
}

# ============================================================================
# Test body
# ============================================================================

Describe "T-NL-CIW: CI workflow triggers"
  Describe "Given: the CI workflow files"
    Describe "When: pull_request.branches is read"
      Describe "Then: [T-01-01] - lists the integration branch"
        It "[Normal] T-NL-CIW-01: ci-test-shellspec.yml lists feat-415/**"
          When call _pull_request_branches "${_WORKFLOW_DIR}/ci-test-shellspec.yml"
          The output should include "feat-415/**"
        End

        It "[Normal] T-NL-CIW-02: ci-docs-qa.yml lists feat-415/**"
          When call _pull_request_branches "${_WORKFLOW_DIR}/ci-docs-qa.yml"
          The output should include "feat-415/**"
        End

        It "[Normal] T-NL-CIW-03: ci-workflows-qa.yml lists feat-415/**"
          When call _pull_request_branches "${_WORKFLOW_DIR}/ci-workflows-qa.yml"
          The output should include "feat-415/**"
        End

        It "[Normal] T-NL-CIW-04: ci-scan-secrets.yml lists feat-415/**"
          When call _pull_request_branches "${_WORKFLOW_DIR}/ci-scan-secrets.yml"
          The output should include "feat-415/**"
        End
      End

      Describe "Then: [T-01-03] - keeps the existing branches"
        It "[Edge] T-NL-CIW-06: every list still contains main, master, and releases"
          When call _missing_pull_request_branches "${_WORKFLOWS[@]}"
          The status should be success
          The output should equal ""
        End
      End
    End

    Describe "When: the lines outside pull_request.branches are searched"
      Describe "Then: [T-01-02] - leaves other triggers unwidened"
        It "[Error] T-NL-CIW-05: no line outside pull_request.branches mentions feat-415"
          When call _lines_outside_pull_request_branches "${_WORKFLOWS[@]}"
          The status should be success
          # each header line proves that its file was read
          The output should include "# src: .github/workflows/ci-test-shellspec.yml"
          The output should include "# src: .github/workflows/ci-docs-qa.yml"
          The output should include "# src: .github/workflows/ci-workflows-qa.yml"
          The output should include "# src: .github/workflows/ci-scan-secrets.yml"
          The output should not include "feat-415"
        End
      End
    End
  End

  Describe "Given: a fixture listing feat-415/** only under push.branches"
    create_fixture() {
      _FIXTURE="$(mktemp)"
      cat >"$_FIXTURE" <<'YAML'
on:
  push:
    branches:
      - "feat-415/**"
  pull_request:
    branches:
      - main
      - master
      - releases
YAML
    }
    remove_fixture() { rm -f "$_FIXTURE"; }
    BeforeEach create_fixture
    AfterEach remove_fixture

    Describe "When: the check runs"
      Describe "Then: [T-01-03] - reports the pull request entry as missing"
        It "[Edge] T-NL-CIW-07: an entry under push is not read as a pull request entry"
          When call _pull_request_branches "$_FIXTURE"
          The output should equal "$(printf 'main\nmaster\nreleases')"
        End
      End
    End
  End
End
