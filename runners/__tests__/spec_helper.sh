#!/usr/bin/env bash
# src: runners/__tests__/spec_helper.sh
# @(#) : common test helper for runners tests
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# spec_helper.sh - temporary directory and stub helpers shared by every runners test

# shellcheck shell=bash

# --- Constants --------------------------------------------------------------

# Base directory for build-once fixtures shared across examples.
# ShellSpec removes SHELLSPEC_TMPBASE wholesale when the run ends, so nothing leaks
# shellcheck disable=SC2034 # used by runners/libs helpers and specs
SPEC_FIXTURE_BASE="${SHELLSPEC_TMPBASE:-${TMPDIR:-/tmp}}"

# --- Temporary directories --------------------------------------------------

#
# @description Create a private temporary directory and store its path in a variable.
#              Use it for per-example trees that may be mutated; the shared fixture
#              from setup_temp_specs() is read-only
# @arg $1 string Name of the variable that receives the directory path
# @return 0 when the directory was created; 1 otherwise
# @sideeffect Sets the variable named by $1
# @sideeffect Creates the directory on disk
#
make_temp_dir() {
  local __dir
  __dir="$(mktemp -d)" || return 1
  printf -v "$1" '%s' "$__dir"
}

#
# @description Remove directories created by make_temp_dir() and unset their variables.
#              Variables that are unset or empty are skipped
# @arg $@ string Names of the variables holding the directory paths
# @return 0 always
# @sideeffect Deletes the directories and removes the variables
#
remove_temp_dir() {
  local __var
  for __var in "$@"; do
    if [[ -n ${!__var:-} ]]; then
      rm -rf "${!__var}"
    fi
    unset "$__var"
  done
}

# --- Stubs ------------------------------------------------------------------

#
# @description Write an executable bash script made of a shebang and the given lines.
#              Lines are written verbatim, so quote them to defer expansion to run time
# @arg $1 string Path of the script to write
# @arg $@ string Body lines (after $1)
# @return 0 when the script was written and made executable; non-zero otherwise
# @sideeffect Creates or overwrites the script at $1
#
write_bash_stub() {
  local __path="$1"
  shift
  {
    echo '#!/usr/bin/env bash'
    printf '%s\n' "$@"
  } > "$__path" && chmod +x "$__path"
}

#
# @description Install a ShellSpec stub that only prints its arguments as `[%s]`.
#              The output shows which arguments reached ShellSpec
# @arg none
# @return 0 when the stub is ready
# @sideeffect Sets _STUB_DIR and _SHELLSPEC_STUB
# @sideeffect Creates the stub directory and the stub script on disk
#
setup_shellspec_stub() {
  make_temp_dir _STUB_DIR || return 1
  _SHELLSPEC_STUB="${_STUB_DIR}/shellspec-stub"
  # shellcheck disable=SC2016 # stub body, expanded when the stub runs
  write_bash_stub "$_SHELLSPEC_STUB" 'printf "[%s]" "$@"'
}

#
# @description Remove the stub installed by setup_shellspec_stub() or any other setup
#              that stores its stub in _STUB_DIR / _SHELLSPEC_STUB
# @arg none
# @return 0 always
# @sideeffect Deletes _STUB_DIR and removes the stub variables
#
teardown_shellspec_stub() {
  remove_temp_dir _STUB_DIR
  unset _SHELLSPEC_STUB
}

# --- rg stubs ---------------------------------------------------------------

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
