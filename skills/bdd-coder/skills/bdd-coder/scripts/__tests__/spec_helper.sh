#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh
# @(#) : ShellSpec helper for bdd-coder scripts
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
# The parent is TMPDIR, else TEMP, else /tmp. A value that is unset, empty, missing,
# not writable, or relative is skipped. A drive letter is converted to the bash form
# ("X:/..." -> "/x/..."), so the path holds no ":" that splits PATH.
#
# @arg $1 string Name prefix (optional; deckrd when omitted or empty)
# @stdout The created directory, "<parent>/<prefix>-temp.XXXXXX"
# @stderr "Error: invalid prefix: <prefix>" for a disallowed prefix, else the message of
#         make_temp when /tmp fails too. Messages of skipped parents are not printed
# @return 1 for a disallowed prefix, else the status of the last make_temp
make_spec_tmpdir() {
  (
    # shellcheck disable=SC1091
    . "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/libs/tempfile.lib.sh" \
      || exit
    # Checked here so that a bad prefix is reported once, not once per attempt
    _check_prefix "${1-}" || exit
    make_temp -d "${1-}" 2> /dev/null && exit
    TMPDIR='' make_temp -d "${1-}" 2> /dev/null && exit
    TMPDIR=/tmp make_temp -d "${1-}"
  )
}
