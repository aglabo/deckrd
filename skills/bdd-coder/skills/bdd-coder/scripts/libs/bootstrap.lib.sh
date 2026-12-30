#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh
# @(#) : Shared runtime bootstrap for deckrd plugins
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.6.0
# USAGE: source this file, then call bootstrap. Sourcing only defines functions.
#   . "$(dirname "${BASH_SOURCE[0]}")/bootstrap.lib.sh"
#   bootstrap || exit 1                # set and lock the runtime variables
#   bootstrap --no-finalize || exit 1  # set them and leave them writable
#
# Load guard: a second sourcing in the same shell does nothing. The guard tests whether
# _BOOTSTRAP_LOADED is readonly, which only this file makes it. Neither a value of
# _BOOTSTRAP_LOADED nor a function (such as `bootstrap`) inherited from the environment
# (`export -f`) is readonly, so they do not stop the first sourcing, which then defines
# the functions of this file over the inherited ones.

if [[ "$(declare -p _BOOTSTRAP_LOADED 2> /dev/null)" =~ ^declare\ -[a-zA-Z]*r ]]; then
  return 0
fi
readonly _BOOTSTRAP_LOADED=1

# Set by a successful bootstrap; assigned here so that an inherited value does not count
_BOOTSTRAP_DONE=''

# _resolve_project_root - Resolve PROJECT_ROOT via git or the current directory
#
# Priority: env var (already set) > git rev-parse > pwd
#
# @note Outside git the current directory is used, without searching upward for
#   `.local/deckrd` (intended). Run deckrd from the project root or set PROJECT_ROOT.
#
# @stdout Resolved PROJECT_ROOT path
# @return 0 always
_resolve_project_root() {
  if [[ -n ${PROJECT_ROOT:-} ]]; then
    printf '%s' "${PROJECT_ROOT}"
    return 0
  fi
  git rev-parse --show-toplevel 2> /dev/null || pwd
}

# _is_readonly - Check whether a variable is readonly
#
# Checked up front: a readonly assignment error would abort the caller's command.
#
# @arg $1 string Variable name
# @return 0 if the variable is readonly, 1 otherwise (including an unset name)
_is_readonly() {
  [[ "$(declare -p "$1" 2> /dev/null)" =~ ^declare\ -[a-zA-Z]*r ]]
}

# is_rooted_path - Check whether a path starts from a root
#
# Rooted forms: "/...", a leading backslash (UNC "\\server\share", root-relative "\dir"),
# "C:/..." and "C:\...". "C:" and "C:x" are not rooted.
# It matches text only: the path need not exist and is not normalized.
#
# @arg $1 string Path
# @return 0 if the path is rooted, 1 otherwise (prints nothing)
is_rooted_path() {
  [[ $1 == /* || $1 == \\* || $1 == [A-Za-z]:/* || $1 == [A-Za-z]:\\* ]]
}

# is_name_format - Check that a value matches the whole of a name pattern
#
# The pattern is an ERE without anchors, such as SYMBOL or MODULE_SYMBOL of bootstrap.lib.sh.
# The locale is that of the caller: a caller that needs ASCII-only ranges sets `LC_ALL=C`.
#
# @arg $1 string Value
# @arg $2 string Pattern
# @return 0 if the whole value matches, 1 otherwise (prints nothing)
is_name_format() {
  [[ $1 =~ ^${2}$ ]]
}

# _absolutize_project_root - Make a relative PROJECT_ROOT absolute against the current directory
#
# A relative root would be applied twice or match the wrong paths.
# Rooted values are kept (see is_rooted_path).
# "." becomes the cwd and a leading "./" is dropped. ".." is kept, as removing it
# as text could name another directory through a symlink.
# A readonly relative PROJECT_ROOT fails (see _is_readonly).
#
# @set PROJECT_ROOT The absolute path
# @stderr Mismatch message for a readonly relative PROJECT_ROOT
# @return 0 on success, 1 if a readonly PROJECT_ROOT is relative
_absolutize_project_root() {
  local _absolute
  ! is_rooted_path "${PROJECT_ROOT}" || return 0
  case "${PROJECT_ROOT}" in
    .) _absolute="${PWD}" ;;
    *) _absolute="${PWD%/}/${PROJECT_ROOT#./}" ;;
  esac
  if _is_readonly PROJECT_ROOT; then
    printf 'bootstrap.lib.sh: PROJECT_ROOT: readonly variable (%s, expected %s)\n' \
      "${PROJECT_ROOT}" "${_absolute}" >&2
    return 1
  fi
  PROJECT_ROOT="${_absolute}"
}

# _init_project_root - Set and export PROJECT_ROOT as an absolute path
#
# An unset or empty PROJECT_ROOT takes the value of _resolve_project_root; a relative
# value is made absolute (see _absolutize_project_root).
# A readonly PROJECT_ROOT without a value (empty, or declared but unset) cannot take
# the default and fails fast (see _is_readonly).
#
# @set PROJECT_ROOT The absolute path, exported
# @stderr Mismatch message for a readonly PROJECT_ROOT that is empty, unset, or relative
# @return 0 on success, 1 if a readonly PROJECT_ROOT is empty, unset, or relative
_init_project_root() {
  if [[ -z ${PROJECT_ROOT:-} ]]; then
    local _default
    _default="$(_resolve_project_root)"
    if _is_readonly PROJECT_ROOT; then
      printf 'bootstrap.lib.sh: PROJECT_ROOT: readonly variable (%s, expected %s)\n' \
        "${PROJECT_ROOT:-}" "${_default}" >&2
      return 1
    fi
    PROJECT_ROOT="${_default}"
  fi
  _absolutize_project_root || return 1
  export PROJECT_ROOT
}

# _resolve_deckrd_root - Resolve the deckrd skill root relative to this file's location
#
# The root of the skill whose scripts/libs/ holds this file (through a link, the
# linking skill), from BASH_SOURCE[0], independent of PROJECT_ROOT and the caller.
#
# @stdout Resolved skill root path (used for SKILL_ROOT and DECKRD_ROOT)
# @return 0 always
_resolve_deckrd_root() {
  local _skills_dir
  # CDPATH is cleared so cd prints nothing into the captured path
  _skills_dir="$(CDPATH='' cd -- "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

  printf '%s' "${_skills_dir}"
}

# resolve_deckrd_docs_dir - Resolve the deckrd docs directory
#
# The only definition of the resolution order; callers must not repeat it.
# Priority: DECKRD_DOCS > DECKRD_DOCS_DIR > docs/.deckrd (an empty value counts as unset).
# A relative value is anchored at PROJECT_ROOT (resolved as in _resolve_project_root
# when unset). Rooted values are printed as is (see is_rooted_path).
# A value starting with `~` is rejected: the shell did not expand it, so it would name a
# literal `~` directory. A `~` elsewhere in the value is kept.
# Reads the variables only; nothing is set or exported.
#
# @stdout Docs directory path (no trailing newline); nothing when rejected
# @stderr The rejected value
# @return 0 on success, 1 if the value starts with `~`
resolve_deckrd_docs_dir() {
  local _docs_dir="${DECKRD_DOCS:-${DECKRD_DOCS_DIR:-docs/.deckrd}}"

  if [[ ${_docs_dir} == '~'* ]]; then
    printf 'Error: the docs directory starts with an unexpanded ~: %s\n' "${_docs_dir}" >&2
    return 1
  fi
  if is_rooted_path "${_docs_dir}"; then
    printf '%s' "${_docs_dir}"
  else
    printf '%s/%s' "$(_resolve_project_root)" "${_docs_dir}"
  fi
}

# _init_skill_root - Set SKILL_ROOT, the root of the skill that sourced this library
#
# Computed from BASH_SOURCE of this file (layout <SKILL_ROOT>/scripts/libs/*.lib.sh).
# Skills share this library through links, so a pre-set value is ignored and the
# variable is not exported (export -n also drops an inherited export).
# A readonly SKILL_ROOT must equal the computed value (see _is_readonly).
#
# @stderr Mismatch message for a readonly SKILL_ROOT
# @return 0 on success, 1 if a readonly SKILL_ROOT differs from the computed value
_init_skill_root() {
  local _skill_root
  _skill_root="$(_resolve_deckrd_root)"
  if [[ ${SKILL_ROOT:-} != "${_skill_root}" ]]; then
    if _is_readonly SKILL_ROOT; then
      printf 'bootstrap.lib.sh: SKILL_ROOT: readonly variable (%s, expected %s)\n' \
        "${SKILL_ROOT}" "${_skill_root}" >&2
      return 1
    fi
    SKILL_ROOT="${_skill_root}"
  fi
  export -n SKILL_ROOT
}

# _init_deckrd_dirs - Set DECKRD_ROOT and the skill directories under it
#
# DECKRD_ROOT (kept for compatibility) defaults to SKILL_ROOT; a pre-set value flows
# into DECKRD_SCRIPTS_DIR, DECKRD_ASSETS_DIR and DECKRD_LIB_DIR, never into SKILL_ROOT.
# These four are skill-dependent: computed values are not exported.
# Env overrides keep their export; an empty value is replaced and unexported.
#
# @return 0 always
_init_deckrd_dirs() {
  if [[ -z ${DECKRD_ROOT:-} ]]; then
    DECKRD_ROOT="${SKILL_ROOT}"
    export -n DECKRD_ROOT
  fi

  if [[ -z ${DECKRD_SCRIPTS_DIR:-} ]]; then
    DECKRD_SCRIPTS_DIR="${DECKRD_ROOT}/scripts"
    export -n DECKRD_SCRIPTS_DIR
  fi

  if [[ -z ${DECKRD_ASSETS_DIR:-} ]]; then
    DECKRD_ASSETS_DIR="${DECKRD_ROOT}/assets"
    export -n DECKRD_ASSETS_DIR
  fi

  if [[ -z ${DECKRD_LIB_DIR:-} ]]; then
    DECKRD_LIB_DIR="${DECKRD_ROOT}/scripts/libs"
    export -n DECKRD_LIB_DIR
  fi
}

# validate_environment - Check the settings read from the caller's environment
#
# DECKRD_LOCK_WAIT is valid when unset, empty, "0", or digits without a leading "0"
# (DR-71). It is only matched as text: arithmetic evaluation could run a command.
#
# @env DECKRD_LOCK_WAIT Seconds to wait for the numbering lock
# @stderr The variable name and the rejected value
# @return 0 if the settings are valid, 1 otherwise
validate_environment() {
  if [[ ! ${DECKRD_LOCK_WAIT:-} =~ ^(0|[1-9][0-9]*)?$ ]]; then
    printf 'bootstrap.lib.sh: DECKRD_LOCK_WAIT: expected 0 or digits without a leading 0, got "%s"\n' \
      "${DECKRD_LOCK_WAIT}" >&2
    return 1
  fi
}

# bootstrap_init - Set all runtime variables (no readonly yet)
#
# Sets: PROJECT_ROOT, SKILL_ROOT, DECKRD_ROOT, DECKRD_SCRIPTS_DIR,
#       DECKRD_ASSETS_DIR, DECKRD_LIB_DIR, DECKRD_DATA_DIR, DECKRD_LOCAL_DATA,
#       DECKRD_LOCAL_WORKSPACES, DECKRD_LOCAL_TEMP, DECKRD_DOCS_DIR, SYMBOL,
#       MODULE_SYMBOL
# All variables except SKILL_ROOT, DECKRD_LOCAL_WORKSPACES, SYMBOL and MODULE_SYMBOL respect
# pre-existing values (env var > computed default; DECKRD_DOCS_DIR has the exception below);
# SKILL_ROOT is always computed, and DECKRD_LOCAL_WORKSPACES is always ${DECKRD_LOCAL_DATA}/workspaces.
# SYMBOL, the pattern of names, namespaces and domains, and MODULE_SYMBOL, the pattern of a
# module name, are always set to the same value: names are judged by them, so the environment
# must not widen them.
# A relative PROJECT_ROOT is made absolute (see _init_project_root).
# DECKRD_DOCS_DIR takes the value of resolve_deckrd_docs_dir (see there for the
# order and the handling of relative paths). DECKRD_DOCS is only read.
# Exported: PROJECT_ROOT, DECKRD_DATA_DIR, DECKRD_LOCAL_DATA,
#   DECKRD_LOCAL_WORKSPACES, DECKRD_LOCAL_TEMP, DECKRD_DOCS_DIR
#   (project-dependent), and MODULE_SYMBOL.
# Not exported: SYMBOL (an inherited export is dropped), SKILL_ROOT, and computed values of DECKRD_ROOT,
#   DECKRD_SCRIPTS_DIR, DECKRD_ASSETS_DIR, DECKRD_LIB_DIR (skill-dependent);
#   a non-empty value of these four exported by the caller keeps its export.
# Does NOT call readonly; call bootstrap_finalize() after to lock variables.
#
# @stderr The readonly mismatch or the rejected docs directory value
# @return 0 on success, 1 if a readonly PROJECT_ROOT is empty, unset, or relative, if a
#         readonly SKILL_ROOT differs from the computed value, or if resolve_deckrd_docs_dir
#         rejects the docs directory value
bootstrap_init() {
  # PROJECT_ROOT: env var > git > pwd
  _init_project_root || return 1

  _init_skill_root || return 1
  _init_deckrd_dirs

  # DECKRD_DATA_DIR: user-level deckrd data directory
  DECKRD_DATA_DIR="${DECKRD_DATA_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/deckrd}"
  export DECKRD_DATA_DIR

  # DECKRD_LOCAL_DATA: project-local deckrd data directory
  DECKRD_LOCAL_DATA="${DECKRD_LOCAL_DATA:-${PROJECT_ROOT}/.local/deckrd}"
  export DECKRD_LOCAL_DATA

  # DECKRD_LOCAL_WORKSPACES: project-local deckrd shared working directory
  # Always derived (no env override): it is git-tracked through the `!/workspaces/`
  # allowlist in ${DECKRD_LOCAL_DATA}/.gitignore, so it cannot live elsewhere.
  DECKRD_LOCAL_WORKSPACES="${DECKRD_LOCAL_DATA}/workspaces"
  export DECKRD_LOCAL_WORKSPACES

  # DECKRD_LOCAL_TEMP: project-local deckrd temporary working directory
  DECKRD_LOCAL_TEMP="${DECKRD_LOCAL_TEMP:-${DECKRD_LOCAL_DATA}/temp}"
  export DECKRD_LOCAL_TEMP

  # DECKRD_DOCS_DIR: deckrd docs directory
  DECKRD_DOCS_DIR="$(resolve_deckrd_docs_dir)" || return 1
  export DECKRD_DOCS_DIR

  # SYMBOL: valid character pattern for project names, namespaces, and domains
  # Usage: [[ "$value" =~ ^${SYMBOL}$ ]]  or  [[ "$path" =~ ^${SYMBOL}/${SYMBOL}$ ]]
  SYMBOL='[a-z][a-z_-]*'
  export -n SYMBOL

  # MODULE_SYMBOL: module name pattern (the hyphen stays last in the brackets)
  MODULE_SYMBOL='[a-z][a-z0-9_-]*'
  export MODULE_SYMBOL
}

# bootstrap_finalize - Lock all runtime variables as readonly
#
# Must be called after bootstrap_init().
# SYMBOL is locked too; it stays mutable only with --no-finalize.
#
# @return 0 always
bootstrap_finalize() {
  readonly PROJECT_ROOT
  readonly SKILL_ROOT
  readonly DECKRD_ROOT
  readonly DECKRD_SCRIPTS_DIR
  readonly DECKRD_ASSETS_DIR
  readonly DECKRD_LIB_DIR
  readonly DECKRD_DATA_DIR
  readonly DECKRD_LOCAL_DATA
  readonly DECKRD_LOCAL_WORKSPACES
  readonly DECKRD_LOCAL_TEMP
  readonly DECKRD_DOCS_DIR
  readonly SYMBOL
  readonly MODULE_SYMBOL
}

# bootstrap - Set the runtime variables and, by default, lock them
#
# Runs bootstrap_init, validate_environment (also with --no-finalize), then
# bootstrap_finalize, and stops at the first failure. Any non-zero status of
# bootstrap_finalize (including one redefined after sourcing) makes bootstrap return 1.
# After a successful call, further calls do nothing: a call that follows
# --no-finalize does not lock the variables. A failed call can be retried.
#
# @arg $1 string Optional "--no-finalize": skip bootstrap_finalize
# @stderr See bootstrap_init, validate_environment and bootstrap_finalize
# @return 0 on success or if already done, 1 if bootstrap_init, validate_environment
#         or bootstrap_finalize fails
bootstrap() {
  [[ -z ${_BOOTSTRAP_DONE} ]] || return 0
  bootstrap_init || return 1
  validate_environment || return 1
  if [[ ${1:-} != "--no-finalize" ]]; then
    bootstrap_finalize || return 1
  fi
  _BOOTSTRAP_DONE=1
}
