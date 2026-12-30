#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/spec_helper.sh
# @(#) : ShellSpec helper for deckrd scripts/lib
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# The variables set here are read by the specs and the libraries
# shellcheck disable=SC2034

# ============================================================================
# Delegate to the canonical spec_helper in scripts/__tests__/
# ============================================================================

_HELPER_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/__tests__" && pwd)"
# shellcheck disable=SC1091
. "${_HELPER_DIR}/spec_helper.sh"
unset _HELPER_DIR

# ---- tmp directory helpers ----

# Helper: create an isolated temp directory
setup_tmpdir() {
  NAMING_TMPDIR="$(make_spec_tmpdir)"
  export NAMING_TMPDIR
}

# Helper: clean up temp directory
teardown_tmpdir() {
  [[ -n ${NAMING_TMPDIR:-} && -d $NAMING_TMPDIR ]] && rm -rf "$NAMING_TMPDIR"
  unset NAMING_TMPDIR
}

# Helper: create isolated cache directory for naming cache tests
#
# Delegates the DECKRD_LOCAL_* overrides to export_sandbox_local_dirs. Listing the
# variables one by one here would leave one helper behind when a variable is added.
#
# DECKRD_LOCAL_DATA points at NAMING_TMPDIR itself. naming.lib.sh derives
# _FILENAME_CACHE_DIR from it, so no intermediate level may be inserted.
setup_naming_cache() {
  setup_tmpdir
  export_sandbox_local_dirs "$NAMING_TMPDIR"
  export _FILENAME_CACHE_DIR="${NAMING_TMPDIR}/cache/filenames"
}

# Helper: clean up naming cache temp directory
#
# Mirrors the variables overridden by setup_naming_cache and clears all of them.
teardown_naming_cache() {
  teardown_tmpdir
  unset_sandbox_local_dirs
  unset _FILENAME_CACHE_DIR
}

# ---- path.lib helpers ----

# @description Set FIXTURE_DIR to a new temporary directory. It is a physical path, so that a link
#              in it is one an example made itself.
# @noargs
# @set FIXTURE_DIR string Physical path of the new directory
# @exitcode 0 FIXTURE_DIR is set
# @exitcode 1 No directory; FIXTURE_DIR stays unset. A caller must stop with "|| return"
make_fixture_dir() {
  local base
  unset FIXTURE_DIR
  # An empty base must not reach cd: cd "" succeeds, and the cleanup would remove the current directory
  if ! base="$(make_spec_tmpdir)" || [[ -z $base ]] || ! base="$(cd "$base" && pwd -P)"; then
    echo "Error: cannot make a fixture directory" >&2
    return 1
  fi
  FIXTURE_DIR="$base"
}

# @description Remove the directory of make_fixture_dir.
# @noargs
# @exitcode 0 The directory is removed, or there is none
cleanup_fixture_dir() {
  [[ -n ${FIXTURE_DIR:-} ]] || return 0
  rm -rf "${FIXTURE_DIR}"
}

# @description uname -s value of Git Bash.
_GITBASH_S='MINGW64_NT-10.0-26300'
# @description uname -r value of Git Bash.
_GITBASH_R='3.6.5-1.x86_64'
# @description uname -r value of WSL.
_WSL_R='5.15.153.1-microsoft-standard-WSL2'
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

# @description Make uname answer as Git Bash does.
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
  [[ ! -L $1 ]]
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

# @description Empty _PATH_ENVIRON after a setup, so that an example sees only what its own call stores.
# @noargs
# @set _PATH_ENVIRON array Empty
clear_path_environ() {
  _PATH_ENVIRON=()
}

# ---- asset helpers ----

# @description Write <content> to <dir>/<name>, creating <dir>.
# @arg $1 string Directory
# @arg $2 string File name
# @arg $3 string Content
put_file() {
  mkdir -p "$1"
  printf '%s\n' "$3" > "$1/$2"
}

# @description Set the mtime of <path> to the past, so that the other side is newer.
# @arg $1 string Path
make_old() {
  touch -d '2000-01-01 00:00:00' "$1"
}

# @description Succeed when <path> still has the past mtime set by make_old.
# @arg $1 string Path
is_old() {
  [[ "$(stat -c %Y "$1")" == "$(date -d '2000-01-01 00:00:00' +%s)" ]]
}

# @description Succeed when <a> and <b> have the same mtime (in seconds).
# @arg $1 string a
# @arg $2 string b
same_mtime() {
  [[ "$(stat -c %Y "$1")" == "$(stat -c %Y "$2")" ]]
}

# @description Succeed when <a> is newer than <b>.
# @arg $1 string a
# @arg $2 string b
is_newer() {
  [[ $1 -nt $2 ]]
}

# @description Create a symlink <link> to <target>, creating the parent of <link>.
#              MSYS=winsymlinks:nativestrict lets Git Bash create a native (even dangling)
#              symlink; it is harmless elsewhere.
# @arg $1 string Target
# @arg $2 string Link
put_symlink() {
  mkdir -p "$(dirname "$2")"
  MSYS=winsymlinks:nativestrict ln -s "$1" "$2"
}

# @description Succeed when this host cannot create a dangling symlink, for use with "Skip if".
# @noargs
# @exitcode 0 A dangling symlink cannot be created
# @exitcode 1 It can
dangling_symlink_unsupported() {
  local probe_dir rc=1
  probe_dir="$(make_spec_tmpdir)" || return 0
  { MSYS=winsymlinks:nativestrict ln -s "${probe_dir}/missing" "${probe_dir}/link" 2> /dev/null \
    && [[ -L "${probe_dir}/link" ]]; } || rc=0
  rm -rf "$probe_dir"
  return "$rc"
}

# @description Succeed when this host cannot create a symlink to a regular file, for use with "Skip if".
# @noargs
# @exitcode 0 A symlink to a regular file cannot be created
# @exitcode 1 It can
symlink_unsupported() {
  local probe_dir rc=1
  probe_dir="$(make_spec_tmpdir)" || return 0
  { : > "${probe_dir}/target" \
    && MSYS=winsymlinks:nativestrict ln -s "${probe_dir}/target" "${probe_dir}/link" 2> /dev/null \
    && [[ -L "${probe_dir}/link" ]]; } || rc=0
  rm -rf "$probe_dir"
  return "$rc"
}

# ---- integration test helpers ----

# Helper: remove git from PATH
setup_no_git_path() {
  _SAVED_PATH="$PATH"
  local git_dir
  git_dir="$(dirname "$(command -v git 2> /dev/null)" 2> /dev/null || true)"
  if [[ -n $git_dir ]]; then
    PATH="$(printf '%s' "$PATH" | tr ':' '\n' | grep -v "^${git_dir}$" | tr '\n' ':')"
    PATH="${PATH%:}"
  fi
  export PATH
}

teardown_no_git_path() {
  [[ -n ${_SAVED_PATH:-} ]] && export PATH="$_SAVED_PATH"
  unset _SAVED_PATH
}

# Helper: create a temp directory outside any git repository
setup_nongit_tmpdir() {
  _NONGIT_TMPDIR="$(make_spec_tmpdir)"
  export _NONGIT_TMPDIR
}

teardown_nongit_tmpdir() {
  [[ -n ${_NONGIT_TMPDIR:-} && -d $_NONGIT_TMPDIR ]] && rm -rf "$_NONGIT_TMPDIR"
  unset _NONGIT_TMPDIR
}

# ---- bdd-coder path detection helpers ----

# Before: create a temp script file under a bdd-coder path
#
# The parent is created per example with make_spec_tmpdir. No fixed path is shared, so jobs
# under `--jobs 4` do not collide with each other or with other users on shared hosts.
#
# Keeps `plugins/bdd-coder` as a single path segment. This helper simulates sourcing
# bootstrap from a bdd-coder path, and that intent is encoded in the path name.
# Do not break the segment with a suffix such as `bdd-coder-XXXXXX`.
#
# The script is made by make_temp of libs/tempfile.lib.sh as `coder-temp.XXXXXX`, without
# a suffix.
setup_coder_tmpscript() {
  _CODER_TMPROOT="$(make_spec_tmpdir)"
  _CODER_TMPDIR="${_CODER_TMPROOT}/plugins/bdd-coder"
  mkdir -p "$_CODER_TMPDIR"
  _CODER_TMPSCRIPT="$(
    # shellcheck disable=SC1091
    . "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/tempfile.lib.sh" \
      && TMPDIR="$_CODER_TMPDIR" make_temp coder
  )"
  export _CODER_TMPSCRIPT
}

# After: remove the temp script file along with the directory tree that held it
#
# Removes the whole parent tree. Removing only the file leaves the created directories behind.
teardown_coder_tmpscript() {
  [[ -n ${_CODER_TMPROOT:-} && -d $_CODER_TMPROOT ]] && rm -rf "$_CODER_TMPROOT"
  unset _CODER_TMPSCRIPT _CODER_TMPDIR _CODER_TMPROOT
}

# ---- ai-runner helpers ----

# _SPEC_AI_PROMPT - Dummy prompt that passes the run_ai stdin guard; its content is not verified
_SPEC_AI_PROMPT='spec prompt'

# run_ai_piped - Call run_ai with a fixed prompt on stdin
#
# Spares cases that do not verify stdin content (timeout, argv, stderr separation)
# from supplying stdin just to pass the guard.
#
# @arg $@  Arguments passed through to run_ai
run_ai_piped() {
  run_ai "$@" <<< "$_SPEC_AI_PROMPT"
}

# Helper: call list_asset_files in <mode> (`default`, `--missing-only`, or `--force`)
# @arg $1 Mode; `default` passes no mode flag
# @arg $2+ Arguments for list_asset_files
list_in_mode() {
  local mode="$1"
  shift
  if [[ $mode == 'default' ]]; then
    list_asset_files "$@"
  else
    list_asset_files "$mode" "$@"
  fi
}
