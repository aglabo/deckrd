#!/usr/bin/env bash
# src: runners/__tests__/rg-stub.helper.sh
# @(#) : shared fixture for runner specs that fake rg (Include this file; it holds no examples)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

#
# @description Check that _RGS_TMP is a non-empty existing directory
#   Every helper that writes under _RGS_TMP calls this first, so an empty value can never reach /bin or /.
# @stderr Error: line when the check fails
# @exitcode 0 if _RGS_TMP is usable, 1 otherwise
#
_rgs_have_tmp() {
  [[ -n ${_RGS_TMP:-} && -d $_RGS_TMP ]] && return 0
  echo 'Error: _RGS_TMP is not a directory (run _rgs_setup first)' >&2
  return 1
}

#
# @description Create a temp dir holding an empty search root
# @sideeffect Sets _RGS_TMP to the temp dir; the search root is "${_RGS_TMP}/root"
# @exitcode 0 on success, 1 if mktemp fails or does not yield a directory
#
_rgs_setup() {
  _RGS_TMP="$(mktemp -d)" || {
    _RGS_TMP=""
    echo 'Error: mktemp -d failed' >&2
    return 1
  }
  _rgs_have_tmp || return 1
  mkdir -p "${_RGS_TMP}/root"
}

#
# @description Remove the temp dir created by _rgs_setup
#
_rgs_teardown() {
  [[ -n ${_RGS_TMP:-} && -d $_RGS_TMP ]] && rm -rf "$_RGS_TMP"
  unset _RGS_TMP
}

#
# @description Write a stub rg into "${_RGS_TMP}/bin"; put that dir first on PATH to use it
# @arg $1 string Body of the stub script
#
_rgs_write_stub() {
  _rgs_have_tmp || return 1
  mkdir -p "${_RGS_TMP}/bin"
  printf '#!/usr/bin/env bash\n%s\n' "$1" > "${_RGS_TMP}/bin/rg"
  chmod +x "${_RGS_TMP}/bin/rg"
}
