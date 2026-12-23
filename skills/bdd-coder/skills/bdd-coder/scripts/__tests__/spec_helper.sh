#!/usr/bin/env bash
# spec_helper.sh - ShellSpec helper for bdd-coder scripts
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# ============================================================================
# Common setup for bdd-coder spec files
# ============================================================================
# Usage in spec files:
#   Include spec_helper.sh   (shellspec DSL)
# ============================================================================

# make_spec_tmpdir - Create a temp directory for a spec and print its path
#
# The only way specs and support files create temp directories. Wraps `make_temp -d` of
# libs/tempfile.lib.sh, which is sourced in a subshell so that specs see no function of it.
#
# The parent is TMPDIR, else /tmp, as with a plain `mktemp -d`. make_temp alone would fall
# back to TEMP, which on Windows Git Bash can be a `W:/...` form that splits PATH at ":".
#
# @arg $1 string Name prefix (optional; deckrd when omitted or empty)
# @stdout The created directory, "<parent>/<prefix>-temp.XXXXXX"
# @stderr The message of make_temp on failure
# @return The status of make_temp
make_spec_tmpdir() {
  (
    # shellcheck disable=SC1091
    . "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/libs/tempfile.lib.sh" \
      && TMPDIR="${TMPDIR:-/tmp}" make_temp -d "${1-}"
  )
}
