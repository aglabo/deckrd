#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/asset-diff.lib.sh
# @(#) : Detect assets whose deployed copy differs from the source
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.4
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/asset-diff.lib.sh"
#
# Sections:
#   1. Asset directories  - init_asset_dirs
#   2. Asset listing      - list_asset_files and its file enumeration / checkers
#   3. Workspaces rule    - gitignore `!/workspaces/` rule detection and extraction

if [[ -n ${_ASSET_DIFF_LOADED:-} ]]; then
  return 0
fi
readonly _ASSET_DIFF_LOADED=1

# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/utils.lib.sh"

# ============================================================================
# 1. Asset directories
# ============================================================================

# init_asset_dirs - Set the asset source/destination directories and ASSET_TARGETS
#
# Directory variables already set are kept.
#
# The docs assets are split into two targets with the same source: everything
# but `rules/` goes to DECKRD_DOCS_DIR, and `rules/` goes under
# DOCS_RULES_ROOT_DIR (`${PROJECT_ROOT}/docs/.deckrd`, independent of
# DECKRD_DOCS / DECKRD_DOCS_DIR). The fourth field is passed as ASSET_EXCLUDE.
#
# @set ASSET_TARGETS Array of `<label>|<src_dir>|<dest_dir>[|<exclude>]`
init_asset_dirs() {
  INITS_DIR="${INITS_DIR:-${DECKRD_ROOT}/assets/inits}"
  RULES_INDEX_SRC_DIR="${RULES_INDEX_SRC_DIR:-${INITS_DIR}/deckrd-rules-index}"
  CLAUDE_RULES_SRC_DIR="${CLAUDE_RULES_SRC_DIR:-${INITS_DIR}/claude-rules}"
  DOCS_SRC_DIR="${DOCS_SRC_DIR:-${INITS_DIR}/docs}"
  LOCAL_SRC_DIR="${LOCAL_SRC_DIR:-${INITS_DIR}/local-deckrd}"
  CLAUDE_RULES_DIR="${CLAUDE_RULES_DIR:-${PROJECT_ROOT}/.claude/rules/claude-rules}"
  CLAUDE_RULES_INDEX_DIR="${CLAUDE_RULES_INDEX_DIR:-${PROJECT_ROOT}/.claude/rules/deckrd-rules}"
  DOCS_RULES_ROOT_DIR="${DOCS_RULES_ROOT_DIR:-${PROJECT_ROOT}/docs/.deckrd}"
  # shellcheck disable=SC2034 # consumed by callers
  ASSET_TARGETS=(
    "claude-rules|${CLAUDE_RULES_SRC_DIR}|${CLAUDE_RULES_DIR}"
    "deckrd-rules-index|${RULES_INDEX_SRC_DIR}|${CLAUDE_RULES_INDEX_DIR}"
    "docs|${DOCS_SRC_DIR}|${DECKRD_DOCS_DIR}|rules/*"
    "docs|${DOCS_SRC_DIR}|${DOCS_RULES_ROOT_DIR}|!(rules/*)"
    "local-deckrd|${LOCAL_SRC_DIR}|${DECKRD_LOCAL_DATA}"
  )
  return 0
}

# ============================================================================
# 2. Asset listing
# ============================================================================

# ASSET_KEEP_PATTERNS - Globs for deployed paths that are never overwritten (`.gitignore` at any depth)
# shellcheck disable=SC2034 # consumed by callers
ASSET_KEEP_PATTERNS=('.gitignore' '*/.gitignore')

# list_asset_files - List the assets that are missing from or outdated in dest_dir
#
# The destination of `<src_rel>` is `<dest_dir>/<src_rel without .org>`.
# Protected files (matching a keep pattern) missing from dest are included;
# protected files already present in dest are excluded. A destination that is
# a symlink is treated as deployed and is not listed. Read-only.
#
# In every mode, including `--force`, a source file is never listed when its
# destination is a real directory (not a symlink), resolves into the source tree at
# any level (self-deploy), or is a hard link to its source, or when its source
# relative path matches ASSET_EXCLUDE.
#
# `--force` (first argument only): list every other source file, ignoring dest
# existence, symlinks, mtime, content, and keep patterns.
#
# `--missing-only` (first argument only): list only files whose destination does not
# exist (a file or symlink counts as existing). Keep patterns still apply.
#
# Usage: list_asset_files [--force | --missing-only] <src_dir> <dest_dir> [keep...]
#
# @option --force Force mode, only as the first argument; the arguments below follow it
# @option --missing-only Missing-only mode, only as the first argument; the arguments below follow it
# @arg <src_dir> Source asset directory
# @arg <dest_dir> Destination directory
# @arg [keep...] Keep patterns (bash globs on the destination relative path), optional
# @stdout Source relative paths to copy, byte-sorted, one per line
list_asset_files() {
  local src_dir dest_dir src_rel dst_rel checker=_asset_can_update
  case "$1" in
    --force)
      shift
      _list_deployable_files "$1" "$2"
      return 0
      ;;
    --missing-only)
      shift
      checker=_asset_is_missing
      ;;
  esac
  src_dir="$(normalize_dir_path "$1")"
  dest_dir="$(normalize_dir_path "$2")"
  while IFS= read -r src_rel; do
    dst_rel="${src_rel%.org}"
    if "$checker" "${src_dir}/${src_rel}" "${dest_dir}/${dst_rel}"; then
      printf '%s\n' "$src_rel"
    fi
  done < <(_list_candidate_files "$src_dir" "$dest_dir" "${@:3}")
  return 0
}

# --- File enumeration (internal) --------------------------------------------

# _list_all_files - List every file under a directory (internal)
#
# @arg $1 Directory
# @stdout Relative paths with `/` separators, byte-sorted, one per line
_list_all_files() {
  local src_dir
  src_dir="$(normalize_dir_path "$1")"
  [[ -d $src_dir ]] || return 0
  (cd -- "$src_dir" && find . -type f) | sed -e 's|^\./||' -e 's#\\#/#g' | LC_ALL=C sort
  return 0
}

# _list_deployable_files - List the source files whose destination may be written (internal)
#
# `_list_all_files` without the paths matching ASSET_EXCLUDE, filtered by
# `_asset_dest_is_blocked` on `<dest_dir>/<src_rel without .org>`, and without a destination that is the
# same file as its source (a hard link). The directories of the source tree are
# listed once per call, not per file.
#
# @arg $1 Source asset directory
# @arg $2 Destination directory
# @env ASSET_EXCLUDE Bash glob on the source relative path to leave out, optional
# @stdout Source relative paths, byte-sorted, one per line
_list_deployable_files() {
  local src_dir dest_dir src_rel dest REPLY
  local -a src_dirs
  src_dir="$(normalize_dir_path "$1")"
  dest_dir="$(normalize_dir_path "$2")"
  # Rooted, so a src_dir starting with `-` is not taken as a find option
  _asset_rooted_path "$src_dir"
  # -H follows src_dir itself when it is a symlink; a missing src_dir leaves the list empty
  mapfile -t src_dirs < <(find -H "$REPLY" -type d 2> /dev/null)
  while IFS= read -r src_rel; do
    # shellcheck disable=SC2053 # the pattern is a glob on purpose
    [[ -n ${ASSET_EXCLUDE:-} && $src_rel == $ASSET_EXCLUDE ]] && continue
    dest="${dest_dir}/${src_rel%.org}"
    _asset_dest_is_blocked "$dest" "${src_dirs[@]}" && continue
    # A hard link to its own source (not a symlink, which copy_asset_file replaces)
    # would be copied onto itself
    [[ ! -L $dest && $dest -ef "${src_dir}/${src_rel}" ]] && continue
    printf '%s\n' "$src_rel"
  done < <(_list_all_files "$src_dir")
  return 0
}

# _asset_dest_is_blocked - Check whether a destination must never be written (internal)
#
# Blocked when dest is a real directory (not a symlink to one), or resolves into
# the source tree: the nearest existing ancestor of dest (`_asset_nearest_dir`,
# starting at the parent, so a symlinked dest is judged by where it sits) is the
# same directory (`-ef`) as a source tree directory. File identity catches symlinks
# above dest, case variants, and drive-letter paths, and never walks `..` (Git Bash
# folds `..` in a drive-letter path before following symlinks).
#
# A dest with `..` behind a missing directory may be blocked conservatively; this
# only skips a write.
#
# @arg $1 Destination file path
# @arg $2+ Source tree directories: src_dir and every directory under it (none never blocks by location)
# @return 0 blocked, 1 not blocked
_asset_dest_is_blocked() {
  local REPLY dir
  [[ -d $1 && ! -L $1 ]] && return 0
  _asset_nearest_dir "$1"
  for dir in "${@:2}"; do
    [[ $REPLY -ef $dir ]] && return 0
  done
  return 1
}

# _asset_nearest_dir - Find the nearest existing ancestor directory of a path (internal)
#
# Starts at the parent (never returns the path itself), then strips one
# `/component` at a time (string operation, `..` not resolved) until it names a
# directory, so with `..` behind a missing directory the result can be deeper than
# the real ancestor. Stops at `./` for a relative path (walked as `./<path>`), and
# at `/` or a drive root such as `C:/`. No subshell.
#
# @arg $1 Path (need not exist)
# @set REPLY The nearest existing ancestor directory, with a trailing `/`
#   (the root of a missing drive is returned as is)
_asset_nearest_dir() {
  _asset_rooted_path "$1"
  REPLY="${REPLY%/*}"
  while [[ $REPLY == */* && ! -d "${REPLY}/" ]]; do
    REPLY="${REPLY%/*}"
  done
  REPLY="${REPLY}/"
}

# _asset_rooted_path - Root a path so that it never starts with a bare name (internal)
#
# A relative path gets a `./` prefix; an absolute path (`/...`) or a
# drive-letter path (`C:/...`) is kept. The result never starts with `-`, so a
# command never parses it as an option. Runs in-process, no subshell.
#
# @arg $1 Path
# @set REPLY The rooted path
_asset_rooted_path() {
  REPLY="$1"
  [[ $REPLY == /* || $REPLY == [A-Za-z]:/* ]] || REPLY="./${REPLY}"
}

# _list_candidate_files - List source files not shielded by a keep pattern (internal)
#
# Starts from `_list_deployable_files`, so self-deploy and real-directory
# destinations are already excluded.
#
# Drop `<src_rel>` when its destination `<dest_dir>/<src_rel without .org>`
# exists (file or symlink) and matches a keep pattern. Protected files missing
# from dest are kept as candidates. This is the only place keep patterns apply.
#
# @arg $1 Source asset directory
# @arg $2 Destination directory
# @arg $3+ Keep patterns (bash globs on the destination relative path), optional
# @stdout Source relative paths, byte-sorted, one per line
_list_candidate_files() {
  local src_dir dest_dir src_rel dst_rel
  src_dir="$(normalize_dir_path "$1")"
  dest_dir="$(normalize_dir_path "$2")"
  while IFS= read -r src_rel; do
    dst_rel="${src_rel%.org}"
    if [[ -e "${dest_dir}/${dst_rel}" || -L "${dest_dir}/${dst_rel}" ]] \
      && _asset_is_kept "$dst_rel" "${@:3}"; then
      continue
    fi
    printf '%s\n' "$src_rel"
  done < <(_list_deployable_files "$src_dir" "$dest_dir")
  return 0
}

# _asset_is_kept - Check whether a destination path matches a keep pattern (internal)
#
# The keep patterns are joined into one extglob alternation `@(p1|p2|...)`.
#
# @arg $1 Destination relative path
# @arg $2+ Keep patterns (bash globs, without `|` or `)`), optional
# @return 0 kept, 1 not kept
_asset_is_kept() {
  local IFS='|'
  # shellcheck disable=SC2053 # the patterns are globs on purpose
  [[ $1 == @(${*:2}) ]]
}

# --- Checkers (internal) ----------------------------------------------------
# Decide whether a source file is listed by list_asset_files.
# Every checker takes `<src_path> <dest_path>` and returns 0 to list, 1 to skip.

# _asset_can_update - Default checker: dest is missing or outdated (internal)
#
# List when dest does not exist, or when dest is a regular file older than and
# different from src. Skip when dest is newer (user edited) or has the same
# content. Never list when dest is a symlink (valid, dangling, or looping), so
# the link target is not overwritten.
#
# @arg $1 Source file path
# @arg $2 Destination file path
# @return 0 list, 1 skip
_asset_can_update() {
  local src="$1" dest="$2"
  # Check -L first: -e follows the link, so it is false for dangling or looping links
  [[ -L $dest ]] && return 1
  [[ -e $dest ]] || return 0
  [[ -f $dest && $src -nt $dest ]] && ! cmp -s "$src" "$dest"
}

# _asset_is_missing - `--missing-only` checker: dest is missing (internal)
#
# List only when dest neither exists nor is a symlink (valid, dangling, or
# looping). Never looks at mtime or content.
#
# @arg $1 Source file path (unused)
# @arg $2 Destination file path
# @return 0 list (missing), 1 skip (deployed)
_asset_is_missing() {
  [[ ! -e $2 && ! -L $2 ]]
}

# ============================================================================
# 3. Workspaces rule
# ============================================================================

# Marker text identifying the workspaces rule block in the local gitignore template
readonly WORKSPACES_RULE_MARKER='Shared notes layer'
# Regex (sed BRE) matching the banner lines that frame a gitignore template section
readonly WORKSPACES_RULE_BANNER='^## ---'

# workspaces_rule_missing - Check whether gitignore content lacks the `!/workspaces/` line
#
# @arg $1 Gitignore content (CRLF allowed)
# @return 0 missing, 1 present
workspaces_rule_missing() {
  ! grep -qxF '!/workspaces/' <<< "${1//$'\r'/}"
}

# workspaces_rule_block - Extract the workspaces rule block from the gitignore template
#
# The block runs from the `## ---` banner directly above the WORKSPACES_RULE_MARKER line
# to the end of the content.
#
# @arg $1 Gitignore template content
# @stdout The block
# @return 0 found, 1 not found
workspaces_rule_block() {
  # Slide a 2-line window; on a banner+marker pair print through EOF, else exit 1 at the last line
  sed -n "\$!N; /${WORKSPACES_RULE_BANNER}[^\n]*\n[^\n]*${WORKSPACES_RULE_MARKER}/{:a;p;n;ba}; \$q1; D" <<< "$1"
}
