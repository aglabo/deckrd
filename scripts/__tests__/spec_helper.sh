#!/usr/bin/env bash
# src: scripts/__tests__/spec_helper.sh
# @(#) : shared test helper for scripts tests
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# shellcheck source=../libs/tempfile.lib.sh disable=SC1091
. "${SHELLSPEC_PROJECT_ROOT}/scripts/libs/tempfile.lib.sh"

# make_spec_tmpdir - Create a temp directory for a spec and print its path
#
# Wraps make_temp -d of scripts/libs/tempfile.lib.sh, so specs neither source the
# library nor name the directory themselves. The caller removes the directory.
#
# @stdout the created path
# @stderr the mktemp message on failure
# @return the status of make_temp
make_spec_tmpdir() {
  make_temp -d
}
