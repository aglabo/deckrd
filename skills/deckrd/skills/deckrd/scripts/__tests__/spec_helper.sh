#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/__tests__/spec_helper.sh
# @(#) : ShellSpec helper for deckrd scripts
#
# Copyright (c) 2025 atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# ============================================================================
# Common setup for all deckrd spec files
# ============================================================================
# Usage in spec files:
#   Include spec_helper.sh   (shellspec DSL)
# ============================================================================

# A DECKRD_DOCS inherited from the caller outranks DECKRD_DOCS_DIR in bootstrap_init, so it would
# defeat the sandbox and let specs write into the caller's docs directory. Drop it on Include.
unset DECKRD_DOCS

# export_sandbox_local_dirs - Export all DECKRD_LOCAL_* variables under the sandbox at once
#
# Override every DECKRD_LOCAL_* exported by bootstrap.lib.sh.
# Missing one lets scripts reading that variable write into the real repository.
# The override is defined only here, and isolation helpers call it.
#
# Callers must be specs that called `bootstrap --no-finalize`.
# Once finalized, readonly makes the assignments fail.
#
# @arg $1 string Directory to use as the sandbox DECKRD_LOCAL_DATA
export_sandbox_local_dirs() {
  export DECKRD_LOCAL_DATA="$1"
  export DECKRD_LOCAL_TEMP="${1}/temp"
  export DECKRD_LOCAL_WORKSPACES="${1}/workspaces"
}

# unset_sandbox_local_dirs - Unset every variable overridden by export_sandbox_local_dirs
unset_sandbox_local_dirs() {
  unset DECKRD_LOCAL_DATA DECKRD_LOCAL_TEMP DECKRD_LOCAL_WORKSPACES
}

# make_spec_tmpdir - Create a temp directory for a spec and print its path
#
# The only way specs and support files create temp directories. Wraps `make_temp -d` of
# libs/tempfile.lib.sh, which is sourced in a subshell so that specs see no function of it.
#
# The parent is TMPDIR, else TEMP, else /tmp. A value that is unset, empty, missing,
# not writable, or relative is skipped. A drive letter is converted to the bash form
# ("X:/..." -> "/x/..."), so the path holds no ":" that splits PATH and
# is accepted by path_outside_repo.
#
# @arg $1 string Name prefix (optional; deckrd when omitted or empty)
# @stdout The created directory, "<parent>/<prefix>-temp.XXXXXX"
# @stderr "Error: invalid prefix: <prefix>" for a disallowed prefix, else the message of
#         make_temp when /tmp fails too. Messages of skipped parents are not printed
# @return 1 for a disallowed prefix, else the status of the last make_temp
make_spec_tmpdir() {
  (
    # shellcheck disable=SC1091
    . "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/tempfile.lib.sh" \
      || exit
    # Checked here so that a bad prefix is reported once, not once per attempt
    _check_prefix "${1-}" || exit
    make_temp -d "${1-}" 2> /dev/null && exit
    TMPDIR='' make_temp -d "${1-}" 2> /dev/null && exit
    TMPDIR=/tmp make_temp -d "${1-}"
  )
}

# output_kind - Print "directory" when the captured stdout names an existing directory
#
# For `The result of function output_kind should equal directory`.
#
# @arg $1 string Captured stdout, with its trailing newline
output_kind() {
  [[ -d ${1%$'\n'} ]] && printf 'directory\n'
}

# Helper: create an isolated temp directory and set DECKRD_TMPDIR / DECKRD_DOCS_DIR / DECKRD_LOCAL /
#         DECKRD_LOCAL_DATA / DECKRD_LOCAL_TEMP / DECKRD_LOCAL_WORKSPACES /
#         CLAUDE_RULES_DIR / CLAUDE_RULES_INDEX_DIR / PROJECT_ROOT
#
# PROJECT_ROOT points at the temp directory so that destinations derived only from it
# (the fixed docs/.deckrd/rules) never reach the repository, whose rules/ is a symlink
# into the asset source.
#
# Override every DECKRD_LOCAL_* exported by bootstrap.lib.sh.
# Missing one lets scripts reading that variable write into the real repository.
#
# Call this helper only from specs that called `bootstrap --no-finalize`.
# Once finalized, readonly makes the assignments fail.
setup_deckrd_tmpdir() {
  DECKRD_TMPDIR="$(make_spec_tmpdir)"
  _SAVED_PROJECT_ROOT="${PROJECT_ROOT:-}"
  export PROJECT_ROOT="$DECKRD_TMPDIR"
  export DECKRD_DOCS_DIR="${DECKRD_TMPDIR}/docs/.deckrd"
  export DECKRD_LOCAL="${DECKRD_TMPDIR}/.local/deckrd"
  export_sandbox_local_dirs "${DECKRD_TMPDIR}/.local/deckrd"
  export CLAUDE_RULES_DIR="${DECKRD_TMPDIR}/.claude/rules/claude-rules"
  export CLAUDE_RULES_INDEX_DIR="${DECKRD_TMPDIR}/.claude/rules/deckrd-rules"
  mkdir -p "$DECKRD_DOCS_DIR" "$DECKRD_LOCAL"
}

# Helper: clean up temp directory
#
# Pairs with setup_deckrd_tmpdir. Clears every variable it overrode.
teardown_deckrd_tmpdir() {
  [[ -n ${DECKRD_TMPDIR:-} && -d $DECKRD_TMPDIR ]] && rm -rf "$DECKRD_TMPDIR"
  unset_sandbox_local_dirs
  [[ -z ${_SAVED_PROJECT_ROOT:-} ]] || export PROJECT_ROOT="$_SAVED_PROJECT_ROOT"
  unset _SAVED_PROJECT_ROOT
  unset DECKRD_TMPDIR DECKRD_DOCS_DIR DECKRD_LOCAL \
    CLAUDE_RULES_DIR CLAUDE_RULES_INDEX_DIR
}

# session_query - Print the raw jq result of a filter applied to session.json
#
# module.unit.spec.sh defines its own session_query (jq -c) inside one Describe; that local one wins there.
#
# @arg $1 string jq filter
session_query() { jq -r "$1" "${DECKRD_LOCAL_DATA}/session.json"; }

# session_prog_and_lang - Print "<prog>,<lang>" of session.json
#
# An absent prog prints as empty and an absent lang as `none`, so ",python" means no prog and lang python.
session_prog_and_lang() { session_query '[.prog, (.lang // "none")] | join(",")'; }

# _session_unchanged - Succeed when ${DECKRD_LOCAL}/session.json is byte-identical to its session.orig copy
#
# The spec writes the copy. A spec may define its own _session_unchanged; that local one wins there.
_session_unchanged() {
  cmp "${DECKRD_LOCAL}/session.json" "${DECKRD_LOCAL}/session.orig"
}

# project_query - Print the raw jq result of a filter applied to .project.json
# @arg $1 string jq filter
project_query() { jq -r "$1" "${DECKRD_LOCAL_DATA}/.project.json"; }

# write_session_fixture - Write a JSON fixture to session.json, creating the local data directory
# @arg $1 string JSON text
write_session_fixture() {
  mkdir -p "$DECKRD_LOCAL_DATA"
  printf '%s\n' "$1" > "${DECKRD_LOCAL_DATA}/session.json"
}

# write_project_fixture - Write text to .project.json as is, creating the local data directory
# @arg $1 string File content (no newline is added)
write_project_fixture() {
  mkdir -p "$DECKRD_LOCAL_DATA"
  printf '%s' "$1" > "${DECKRD_LOCAL_DATA}/.project.json"
}

# Helper: report whether a command is absent from PATH
#
# Do NOT write `! command -v foo >/dev/null 2>&1` directly in a `Skip if` condition.
# ShellSpec does not treat a leading `!` as negation, so the guard never fires.
# Live tests then run instead of skipping and report a missing CLI as a failure.
# Keep the negation inside this function and write `Skip if "..." command_missing foo`.
#
# @arg $1 string Command name
# @return 0 if the command is not on PATH, 1 if it is
command_missing() {
  ! command -v "$1" > /dev/null 2>&1
}

# path_outside_repo - Report whether the given path points outside the repository tree
#
# For the same reason as `Skip if`, keep the negation in this function, not in the ShellSpec condition.
#
# Empty strings and relative paths are false. Checking only `!= "$ROOT"/*` would let both
# unset variables (`${VAR:-}` becomes empty) and relative paths pass as "outside",
# so assertions would miss an implementation that forgot to override a variable.
#
# @arg $1 string Path to check
# @return 0 if the path is absolute and outside SHELLSPEC_PROJECT_ROOT, 1 otherwise
path_outside_repo() {
  [[ $1 == /* && $1 != "${SHELLSPEC_PROJECT_ROOT}"/* ]]
}

# Assets directory (source of truth for generated files)
ASSETS_DIR="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/assets"
export ASSETS_DIR

# Helper: return the path to an asset file
asset_path() {
  echo "${ASSETS_DIR}/${1}"
}

# Helper: return the contents of an asset file
load_asset() {
  cat "${ASSETS_DIR}/${1}"
}

# ---- Model names for live tests ----

# SPEC_CODEX_MODEL - OpenAI model name passed to codex in live tests
#
# OpenAI model names become unusable as generations change (`gpt-5` is already unavailable).
# Scattering literals across spec files means every missed update makes live tests fail
# because the model name is stale, not because the CLI is broken.
# Update only this line when the model changes.
SPEC_CODEX_MODEL='gpt-5.6-luna'
export SPEC_CODEX_MODEL

# SPEC_OPENCODE_MODEL - Model name passed to opencode in live tests
#
# opencode resolves models from its own list, so OpenAI names cannot be reused as-is.
# Sharing SPEC_CODEX_MODEL would make opencode live tests fail because opencode lacks
# that model, not because the CLI is broken, so it is kept separate from codex.
# Callers add the `opencode/` prefix.
SPEC_OPENCODE_MODEL='big-pickle'
export SPEC_OPENCODE_MODEL

# stub_kv_has - Replace kv_has with a stub that records its arguments and returns a status
#
# Call inside the example body, after the script under test is sourced.
#
# @arg $1 int Status to return
# @set _KV_HAS_STATUS, _KV_HAS_ARGS
stub_kv_has() {
  _KV_HAS_STATUS="$1"
  _KV_HAS_ARGS=""
  # shellcheck disable=SC2329
  kv_has() {
    _KV_HAS_ARGS="$*"
    return "$_KV_HAS_STATUS"
  }
}
