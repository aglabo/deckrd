#!/usr/bin/env bash
# src: ./runners/libs/__tests__/spec_helper.sh
# @(#) : Shared helpers of the runners/libs specs
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# The variables set here are read by the specs and the libraries
# shellcheck disable=SC2034

# @description Set FIXTURE_DIR to a new temporary directory. It is a physical path, so that it has
#              one spelling and a link in it is one an example made itself.
# @noargs
# @set FIXTURE_DIR string Physical path of the new directory
# @exitcode 0 FIXTURE_DIR is set
# @exitcode 1 No directory; FIXTURE_DIR stays unset. A caller must stop with "|| return"
make_fixture_dir() {
  local base
  unset FIXTURE_DIR
  if ! base="$(mktemp -d "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")" || [ -z "$base" ] \
    || ! base="$(cd "$base" && pwd -P)"; then
    echo "Error: cannot make a fixture directory" >&2
    return 1
  fi
  FIXTURE_DIR="$base"
}

# @description Remove the directory of make_fixture_dir.
# @noargs
# @exitcode 0 The directory is removed, or there is none
cleanup_fixture_dir() {
  [ -n "${FIXTURE_DIR:-}" ] || return 0
  rm -rf "${FIXTURE_DIR}"
}

# @description uname -s value of Git Bash.
_GITBASH_S='MINGW64_NT-10.0-26300'
# @description uname -r value of Git Bash.
_GITBASH_R='3.6.5-1.x86_64'
# @description uname -r value of WSL.
_WSL_R='5.15.167.4-microsoft-standard-WSL2'
# @description uname -r value of a plain Linux.
_PLAIN_R='6.8.0-45-generic'

# @description Define a stub of uname that answers -s and -r from STUB_UNAME_S and STUB_UNAME_R.
# @noargs
# @exitcode 0 The stub is defined
stub_uname() {
  # shellcheck disable=SC2329
  uname() {
    case $1 in
      -s) printf '%s\n' "$STUB_UNAME_S" ;;
      -r) printf '%s\n' "$STUB_UNAME_R" ;;
    esac
  }
}

# @description Make uname answer as Git Bash does. A drive letter is converted for the shell that
#              uname reports, so this keeps an example independent of the host.
# @noargs
# @set STUB_UNAME_S string uname -s of Git Bash
# @set STUB_UNAME_R string uname -r of Git Bash
use_gitbash_uname() {
  STUB_UNAME_S="$_GITBASH_S"
  STUB_UNAME_R="$_GITBASH_R"
  stub_uname
}

# @description Make uname answer as WSL does.
# @noargs
# @set STUB_UNAME_S string uname -s of WSL
# @set STUB_UNAME_R string uname -r of WSL
use_wsl_uname() {
  STUB_UNAME_S='Linux'
  STUB_UNAME_R="$_WSL_R"
  stub_uname
}

# @description Make uname answer as a plain Linux does, which is neither Git Bash nor WSL.
# @noargs
# @set STUB_UNAME_S string uname -s of Linux
# @set STUB_UNAME_R string uname -r of a plain Linux
use_plain_uname() {
  STUB_UNAME_S='Linux'
  STUB_UNAME_R="$_PLAIN_R"
  stub_uname
}

# @description Make a symbolic link <link> to <target>. A host that cannot make one is not an error;
#              an example that needs the link skips itself with not_a_symlink.
# @arg $1 string Target
# @arg $2 string Link
# @exitcode 0 Always
make_link() {
  ln -s "$1" "$2" 2> /dev/null || true
}

# @description Succeed when <path> is not a real symbolic link (ln -s may copy instead).
# @arg $1 string Path
# @exitcode 0 <path> is not a symbolic link
# @exitcode 1 <path> is a symbolic link
not_a_symlink() {
  [ ! -L "$1" ]
}

# @description Print a library without its "# src:" line, the only line allowed to differ between
#              a library and its copy.
# @arg $1 string Path from the project root
# @stdout The library without its "# src:" line
body_of() {
  grep -v '^# src:' "${SHELLSPEC_PROJECT_ROOT}/$1"
}

# @description Register fixed values in _PATH_ENVIRON, so that no example depends on the machine.
#              The paths are only processed as strings and do not have to exist.
# @noargs
# @set _PATH_ENVIRON array Fixed directories
setup_path_environ() {
  use_gitbash_uname
  PROJECT_ROOT=/c/proj
  SCRIPT_ROOT=/c/proj/runners
  HOME=/c/home/u
  TEMP='W:\temp'
  unset TMP XDG_CONFIG_HOME
  init_path_environ
}

# @description Empty _PATH_ENVIRON after a setup, so that an example sees only what its own call
#              stores.
# @noargs
# @set _PATH_ENVIRON array Empty
clear_path_environ() {
  _PATH_ENVIRON=()
}
