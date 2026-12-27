#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/helpers/run-watched.helper.sh
# @(#) : fixtures shared by the run-watched.sh specs
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# setup_tmp - create the per-example directory, "$_TMP"
setup_tmp() { _TMP=$(make_spec_tmpdir); }

# cleanup_tmp - remove the per-example directory
cleanup_tmp() { rm -rf "$_TMP"; }

# write_input - write "$_TMP/in.txt", the file given to --stdin-file
#
# @arg $1 string The contents, with backslash escapes (printf %b); no newline is added
write_input() { printf '%b' "$1" > "$_TMP/in.txt"; }
