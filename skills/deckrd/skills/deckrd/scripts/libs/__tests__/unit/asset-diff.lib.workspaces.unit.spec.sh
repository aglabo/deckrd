#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/asset-diff.lib.workspaces.unit.spec.sh
# @(#) : ShellSpec tests for asset-diff.lib.sh - init_asset_dirs and the workspaces rule
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP"
bootstrap
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

SCRIPT="${DECKRD_LIB_DIR}/asset-diff.lib.sh"
. "$SCRIPT"

Describe "asset-diff.lib.sh"
  Describe "T-LIB-IAD: init_asset_dirs"
    # Helper: clear asset variables so each case starts from an unset state
    unset_asset_vars() {
      unset INITS_DIR RULES_SRC_DIR RULES_INDEX_SRC_DIR CLAUDE_RULES_SRC_DIR DOCS_SRC_DIR \
        LOCAL_SRC_DIR DECKRD_RULES_DIR DOCS_RULES_ROOT_DIR CLAUDE_RULES_DIR CLAUDE_RULES_INDEX_DIR \
        ASSET_TARGETS
    }
    Before "unset_asset_vars"

    Describe "Given: the asset variables are unset"
      Describe "When: init_asset_dirs is called"
        It "Then: [Normal] T-LIB-IAD-01: ASSET_TARGETS has 5 entries in the defined order"
          When call init_asset_dirs
          The status should equal 0
          The value "${#ASSET_TARGETS[@]}" should equal 5
          The value "${ASSET_TARGETS[0]}" should equal "claude-rules|${CLAUDE_RULES_SRC_DIR}|${CLAUDE_RULES_DIR}"
          The value "${ASSET_TARGETS[1]}" should equal "deckrd-rules-index|${RULES_INDEX_SRC_DIR}|${CLAUDE_RULES_INDEX_DIR}"
          The value "${ASSET_TARGETS[2]}" should equal "docs|${DOCS_SRC_DIR}|${DECKRD_DOCS_DIR}|rules/*"
          The value "${ASSET_TARGETS[3]}" should equal "docs|${DOCS_SRC_DIR}|${PROJECT_ROOT}/docs/.deckrd|!(rules/*)"
          The value "${ASSET_TARGETS[4]}" should equal "local-deckrd|${LOCAL_SRC_DIR}|${DECKRD_LOCAL_DATA}"
        End

        It "Then: [Normal] T-LIB-IAD-02: default values are set"
          When call init_asset_dirs
          The status should equal 0
          The variable CLAUDE_RULES_SRC_DIR should equal "${DECKRD_ROOT}/assets/inits/claude-rules"
          The variable CLAUDE_RULES_DIR should equal "${PROJECT_ROOT}/.claude/rules/claude-rules"
          The variable CLAUDE_RULES_INDEX_DIR should equal "${PROJECT_ROOT}/.claude/rules/deckrd-rules"
          The value "${ASSET_TARGETS[0]}" should equal "claude-rules|${DECKRD_ROOT}/assets/inits/claude-rules|${PROJECT_ROOT}/.claude/rules/claude-rules"
        End

        It "Then: [Normal] T-LIB-IAD-08: the other source and rules directories get their default values"
          When call init_asset_dirs
          The status should equal 0
          The variable RULES_INDEX_SRC_DIR should equal "${DECKRD_ROOT}/assets/inits/deckrd-rules-index"
          The variable DOCS_SRC_DIR should equal "${DECKRD_ROOT}/assets/inits/docs"
          The variable LOCAL_SRC_DIR should equal "${DECKRD_ROOT}/assets/inits/local-deckrd"
          The variable DOCS_RULES_ROOT_DIR should equal "${PROJECT_ROOT}/docs/.deckrd"
        End
      End
    End

    Describe "Given: CLAUDE_RULES_SRC_DIR and CLAUDE_RULES_DIR are preset"
      preset_claude_rules_dirs() {
        CLAUDE_RULES_SRC_DIR="/tmp/src/claude-rules"
        CLAUDE_RULES_DIR="/tmp/dst/claude-rules"
      }
      Before "preset_claude_rules_dirs"

      Describe "When: init_asset_dirs is called"
        It "Then: [Normal] T-LIB-IAD-04: the preset values are reflected in ASSET_TARGETS"
          When call init_asset_dirs
          The status should equal 0
          The value "${ASSET_TARGETS[0]}" should equal "claude-rules|/tmp/src/claude-rules|/tmp/dst/claude-rules"
        End
      End
    End

    Describe "Given: CLAUDE_RULES_SRC_DIR is set to an empty string"
      preset_empty_claude_rules_src() {
        CLAUDE_RULES_SRC_DIR=""
      }
      Before "preset_empty_claude_rules_src"

      Describe "When: init_asset_dirs is called"
        It "Then: [Error] T-LIB-IAD-05: an empty variable falls back to its default"
          When call init_asset_dirs
          The status should equal 0
          The variable CLAUDE_RULES_SRC_DIR should equal "${DECKRD_ROOT}/assets/inits/claude-rules"
        End
      End
    End

    Describe "Given: only INITS_DIR is preset"
      preset_inits_dir() {
        # shellcheck disable=SC2034  # read by init_asset_dirs
        INITS_DIR="/tmp/inits"
      }
      Before "preset_inits_dir"

      Describe "When: init_asset_dirs is called"
        It "Then: [Edge] T-LIB-IAD-06: each source directory is under INITS_DIR"
          When call init_asset_dirs
          The status should equal 0
          The value "${ASSET_TARGETS[2]}" should equal "docs|/tmp/inits/docs|${DECKRD_DOCS_DIR}|rules/*"
          The variable LOCAL_SRC_DIR should equal "/tmp/inits/local-deckrd"
        End
      End
    End
  End

  Describe "T-LIB-WRM: workspaces_rule_missing"
    # Test data: gitignore contents passed as the argument (the function reads no file)
    _GITIGNORE_NO_RULE=$'*\n!README*\n!.gitignore'
    _GITIGNORE_NEAR_MISS=$'!/workspaces/**\n# !/workspaces/\n !/workspaces/'
    _GITIGNORE_RULE=$'*\n!/workspaces/'
    _GITIGNORE_RULE_CRLF=$'*\r\n!/workspaces/\r\n'

    Describe "Given: gitignore content without a !/workspaces/ line"
      Describe "When: normal cases"
        It "Then: [Normal] T-LIB-WRM-01: LF content is judged as missing the rule and ends with status 0"
          When call workspaces_rule_missing "$_GITIGNORE_NO_RULE"
          The status should equal 0
        End
      End
    End

    Describe "Given: content with only lines that resemble !/workspaces/ but do not match exactly"
      Describe "When: error cases"
        It "Then: [Error] T-LIB-WRM-03: partial matches, comments and lines with leading spaces are not treated as the rule and end with status 0"
          When call workspaces_rule_missing "$_GITIGNORE_NEAR_MISS"
          The status should equal 0
        End
      End
    End

    Describe "Given: content with a !/workspaces/ line, or empty content"
      Describe "When: edge cases"
        It "Then: [Edge] T-LIB-WRM-04: an LF rule line is judged as having the rule and ends with status 1"
          When call workspaces_rule_missing "$_GITIGNORE_RULE"
          The status should equal 1
        End

        It "Then: [Edge] T-LIB-WRM-05: ignores a trailing CR, is judged as having the rule, prints nothing, and ends with status 1"
          When call workspaces_rule_missing "$_GITIGNORE_RULE_CRLF"
          The status should equal 1
          The output should equal ""
          The stderr should equal ""
        End

        It "Then: [Edge] T-LIB-WRM-06: empty content is judged as missing the rule and ends with status 0"
          When call workspaces_rule_missing ""
          The status should equal 0
        End
      End
    End

    Describe "Given: a rule line with trailing whitespace"
      It "Then: [Edge] T-LIB-WRM-07: is not treated as the rule and ends with status 0"
        When call workspaces_rule_missing "!/workspaces/ "
        The status should equal 0
      End
    End
  End

  Describe "T-LIB-WRB: workspaces_rule_block"
    # Test data: template contents passed as the argument (the function reads no file)
    _TEMPLATE_TWO_SECTIONS=$'*
## ---- ##
##  Unrelated section ##
## ---- ##
!README*
## ---- ##
##  Shared notes layer: track workspaces/ only ##
## ---- ##
!/workspaces/
!/workspaces/**'
    _BLOCK_OF_TWO_SECTIONS=$'## ---- ##
##  Shared notes layer: track workspaces/ only ##
## ---- ##
!/workspaces/
!/workspaces/**'
    _TEMPLATE_MARKERLESS=$'*
!README*'
    _TEMPLATE_MARKER_NO_BANNER=$'*
##  Shared notes layer: track workspaces/ only ##'

    # Helper: print a template file from the line just above its first marker line through EOF
    # Computed with grep/tail from the file, independently of the sed in workspaces_rule_block
    _expected_rule_block() {
      local marker_line
      marker_line="$(grep -n -m 1 -F 'Shared notes layer' "$1" | cut -d: -f1)"
      tail -n "+$((marker_line - 1))" "$1"
    }

    Describe "Given: template content with a marker line and the banner line just above it"
      TEMPLATE="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/assets/inits/local-deckrd/.gitignore.org"
      read_bundled_template() {
        TEMPLATE_CONTENT="$(cat -- "$TEMPLATE")"
      }
      Before "read_bundled_template"

      Describe "When: normal cases"
        It "Then: [Normal] T-LIB-WRB-01: prints a block that exactly matches the bundled template from the banner line above the marker to the end"
          When call workspaces_rule_block "$TEMPLATE_CONTENT"
          The status should equal 0
          The output should equal "$(_expected_rule_block "$TEMPLATE")"
        End

        It "Then: [Normal] T-LIB-WRB-02: prints from the banner line above the marker to the end, without the unrelated preceding section"
          When call workspaces_rule_block "$_TEMPLATE_TWO_SECTIONS"
          The status should equal 0
          The output should equal "$_BLOCK_OF_TWO_SECTIONS"
          The output should not include "Unrelated section"
        End
      End
    End

    Describe "Given: template content without a marker line"
      Describe "When: error cases"
        It "Then: [Error] T-LIB-WRB-03: prints nothing and ends with status 1"
          When call workspaces_rule_block "$_TEMPLATE_MARKERLESS"
          The status should equal 1
          The output should equal ""
        End
      End
    End

    Describe "Given: template content with a marker line but no banner line above it"
      Describe "When: edge cases"
        It "Then: [Edge] T-LIB-WRB-04: prints nothing and ends with status 1 because there is no block start"
          When call workspaces_rule_block "$_TEMPLATE_MARKER_NO_BANNER"
          The status should equal 1
          The output should equal ""
        End
      End
    End

    Describe "Given: empty template content"
      It "Then: [Edge] T-LIB-WRB-05: prints nothing and ends with status 1"
        When call workspaces_rule_block ""
        The status should equal 1
        The output should equal ""
      End
    End

    Describe "Given: a blank line separates the banner line and the marker line"
      It "Then: [Edge] T-LIB-WRB-06: prints nothing and ends with status 1"
        When call workspaces_rule_block $'*\n## ---- ##\n\n##  Shared notes layer ##'
        The status should equal 1
        The output should equal ""
      End
    End
  End
End
