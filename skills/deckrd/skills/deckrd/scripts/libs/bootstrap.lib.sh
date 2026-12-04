#!/usr/bin/env bash
# skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh - Shared runtime bootstrap for deckrd plugins
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.5.5
# USAGE: source this file. It calls bootstrap_init and bootstrap_finalize
#   (pass --no-finalize to skip bootstrap_finalize).
#   . "$(dirname "${BASH_SOURCE[0]}")/bootstrap.lib.sh"

if [[ -n ${_BOOTSTRAP_LOADED:-} ]]; then
  return 0
fi
readonly _BOOTSTRAP_LOADED=1

# _resolve_project_root - Resolve PROJECT_ROOT via git or the current directory
#
# Priority: env var (already set) > git rev-parse > pwd
#
# @note Outside git, the current directory is used as is: there is no upward search for an
#   existing `.local/deckrd`. Run deckrd from the project root, or set PROJECT_ROOT.
#   From a subdirectory, `update` fails with "session not found" and `init` creates a
#   second `docs/.deckrd` and `.local/deckrd` there. This is intended.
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
# Callers check up front because a readonly assignment error would abort the caller's
# whole command without a usable status.
#
# @arg $1 string Variable name
# @return 0 if the variable is readonly, 1 otherwise (including an unset name)
_is_readonly() {
  [[ "$(declare -p "$1" 2> /dev/null)" =~ ^declare\ -[a-zA-Z]*r ]]
}

# _absolutize_project_root - Make a relative PROJECT_ROOT absolute against the current directory
#
# Callers prefix relative paths with PROJECT_ROOT and compare paths against it, so a
# relative root would be applied twice or match the wrong paths.
# Absolute values are kept as is: POSIX "/...", Windows "C:/..." or "C:\...", and values
# starting with a backslash. "." becomes the current directory and a leading "./" is
# dropped. ".." is kept in the result (".../cwd/.."): removing it as text could name
# another directory than the filesystem does when a symlink is involved.
# A readonly PROJECT_ROOT is accepted only when it is absolute; a relative one fails
# fast (see _is_readonly).
#
# @set PROJECT_ROOT The absolute path
# @stderr Mismatch message for a readonly relative PROJECT_ROOT
# @return 0 on success, 1 if a readonly PROJECT_ROOT is relative
_absolutize_project_root() {
  local _absolute
  case "${PROJECT_ROOT}" in
    /* | [A-Za-z]:/* | [A-Za-z]:\\* | \\*) return 0 ;;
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
# Resolves to the root of the skill whose scripts/libs/ holds this file (through a link,
# the linking skill's root), regardless of the caller's path.
# Resolution is relative to BASH_SOURCE[0] (this file), independent of PROJECT_ROOT.
#
# BASH_SOURCE[0] path: .../skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh
# dirname -> .../skills/deckrd/skills/deckrd/scripts/libs/
# ../..   -> .../skills/deckrd/skills/deckrd/ (= SKILL_ROOT)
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
# when unset). Absolute values are printed as is: POSIX "/...", Windows "C:/..." or "C:\...",
# and values starting with a backslash (UNC "\\server\share", root-relative "\dir").
# A value starting with `~` is rejected: the shell did not expand it, so it would name a
# literal `~` directory. A `~` elsewhere in the value is kept.
# Reads the variables only; nothing is set or exported.
#
# @stdout Docs directory path (no trailing newline); nothing when rejected
# @stderr The rejected value
# @return 0 on success, 1 if the value starts with `~`
resolve_deckrd_docs_dir() {
  local _docs_dir="${DECKRD_DOCS:-${DECKRD_DOCS_DIR:-docs/.deckrd}}"

  case "${_docs_dir}" in
    '~'*)
      printf 'Error: the docs directory starts with an unexpanded ~: %s\n' "${_docs_dir}" >&2
      return 1
      ;;
    /* | \\* | [A-Za-z]:/* | [A-Za-z]:\\*) printf '%s' "${_docs_dir}" ;;
    *) printf '%s/%s' "$(_resolve_project_root)" "${_docs_dir}" ;;
  esac
}

# _init_skill_root - Set SKILL_ROOT, the root of the skill that sourced this library
#
# Always computed from BASH_SOURCE of this file (independent of PROJECT_ROOT and the
# caller path); relies on the layout <SKILL_ROOT>/scripts/libs/*.lib.sh.
# Skills share this library through links, so a value inherited from a parent
# process may belong to another skill: any pre-set value is ignored, and the
# variable is not exported (export -n also drops an inherited export, and
# works on readonly variables).
# A readonly SKILL_ROOT is accepted only when it equals the computed value;
# a mismatch fails fast (see _is_readonly).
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
# DECKRD_ROOT is kept for compatibility: when unset (or empty) it takes the computed
# SKILL_ROOT; a pre-set DECKRD_ROOT flows into DECKRD_SCRIPTS_DIR, DECKRD_ASSETS_DIR
# and DECKRD_LIB_DIR. Setting DECKRD_ROOT never changes SKILL_ROOT.
# These four are skill-dependent: computed values are not exported, so a child process
# that sources another skill's linked copy of this library computes its own.
# Explicit env overrides are honored and keep their export (no export -n).
# An empty value is not an override: it is replaced by the default and unexported.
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

# bootstrap_init - Set all runtime variables (no readonly yet)
#
# Sets: PROJECT_ROOT, SKILL_ROOT, DECKRD_ROOT, DECKRD_SCRIPTS_DIR,
#       DECKRD_ASSETS_DIR, DECKRD_LIB_DIR, DECKRD_DATA_DIR, DECKRD_LOCAL_DATA,
#       DECKRD_LOCAL_WORKSPACES, DECKRD_LOCAL_TEMP, DECKRD_DOCS_DIR, SYMBOL
# All variables except SKILL_ROOT and DECKRD_LOCAL_WORKSPACES respect pre-existing
# values (env var > computed default; DECKRD_DOCS_DIR has the exception below); SKILL_ROOT is always computed, and
# DECKRD_LOCAL_WORKSPACES is always ${DECKRD_LOCAL_DATA}/workspaces.
# A relative PROJECT_ROOT is made absolute (see _init_project_root).
# DECKRD_DOCS_DIR takes the value of resolve_deckrd_docs_dir (see there for the
# order and the handling of relative paths). DECKRD_DOCS is only read.
# Exported: PROJECT_ROOT, DECKRD_DATA_DIR, DECKRD_LOCAL_DATA,
#   DECKRD_LOCAL_WORKSPACES, DECKRD_LOCAL_TEMP, DECKRD_DOCS_DIR, SYMBOL
#   (project-dependent).
# Not exported: SKILL_ROOT, and computed values of DECKRD_ROOT,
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
  # Mock support: define SYMBOL before sourcing this file to override.
  if [[ -z ${SYMBOL:-} ]]; then
    SYMBOL='[a-z][a-z_-]*'
  fi
  export SYMBOL
}

# bootstrap_finalize - Lock all runtime variables as readonly
#
# Must be called after bootstrap_init().
# SYMBOL is locked unconditionally: if pre-set by the caller, it was already
# exported and will be made readonly here. SYMBOL stays mutable only when the
# library is sourced with --no-finalize. This makes the readonly contract
# consistent across all variables.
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
}

# Auto-invocation: sourcing this file calls bootstrap_init and, by default,
# bootstrap_finalize to lock all variables.
#
# Pass "--no-finalize" as an argument to skip finalize:
#   . bootstrap.lib.sh --no-finalize # init only - variables remain writable
#   . bootstrap.lib.sh               # init + finalize - variables locked
bootstrap_init || return 1
if [[ ${1:-} != "--no-finalize" ]]; then
  bootstrap_finalize
fi
