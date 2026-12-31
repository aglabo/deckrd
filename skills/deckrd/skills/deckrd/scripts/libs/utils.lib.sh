#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/utils.lib.sh
# @(#) : Shared utility functions for deckrd runtime
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/utils.lib.sh"

if [[ -n ${_UTILS_LOADED:-} ]]; then
  return 0
fi
readonly _UTILS_LOADED=1

# shellcheck source=tempfile.lib.sh disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/tempfile.lib.sh"

# drain_input - Read stdin to EOF and discard it
#
# Call it before an early `return` or `break` from a loop that reads `< <(...)` or a pipe.
# Without it the writer hits a closed pipe, and reports "Broken pipe" on stderr when the caller ignores SIGPIPE.
#
# @note It does not return while the writer keeps the input open.
# @stdin  Consumed up to EOF
# @return 0 always
drain_input() {
  local _rest
  while IFS= read -r -d '' _rest; do :; done
  return 0
}

# jq_read - Run jq and normalize output line endings to LF
#
# Strips CR from jq output for LF-only line endings on all platforms.
#
# @note pipefail runs in a subshell: a jq failure is reported regardless of the
#       caller's options, which stay untouched.
# @note Every CR byte is removed, even one inside a JSON string value.
# @arg ... All arguments are passed through to jq
# @stdin  Passed through to jq if no file argument is given
# @stdout jq output with CRLF normalized to LF
# @stderr Passed through from jq. Callers that want it silenced write
#         `jq_read ... 2>/dev/null`
# @return jq exit code
jq_read() {
  (
    set -o pipefail
    "${jqexe:-jq}" "$@" | tr -d '\r'
  )
}

# write_json_file - Replace a file with jq_read output via a temp file
#
# The temp file comes from make_temp_beside (`<target>.tmp.XXXXXX` in the same directory)
# and is moved with `mv -f`.
# The target may also be a jq input file. On failure the target is unchanged and the
# temp file is removed. A directory target (or symlink to one) is rejected first.
#
# @note Empty jq output is a failure, never a valid JSON document. It happens for a
#       0-byte or whitespace-only input file, or a filter such as `empty`. `-n` with a
#       filter that yields a value still succeeds over a 0-byte target.
# @arg $1 Target file path (created if it does not exist)
# @arg ... Arguments passed to jq_read
# @stderr jq and make_temp_beside (mktemp) messages, plus `Error: write_json_file: jq produced no output: <target>`
#         when jq succeeds but prints nothing. A failing mv prints nothing itself.
# @return 0 on success, 1 if target is an existing directory (or a symlink to one),
#         or if make_temp_beside, jq_read or mv fails, or if jq produced no output
write_json_file() {
  local target="$1"
  shift
  [[ -d $target ]] && return 1
  local tmp
  tmp="$(make_temp_beside "$target")" || return 1
  if ! {
    jq_read "$@" > "$tmp" \
      && { [[ -s $tmp ]] || {
        printf 'Error: write_json_file: jq produced no output: %s\n' "$target" >&2
        false
      }; } \
      && mv -f "$tmp" "$target"
  }; then
    rm -f "$tmp"
    return 1
  fi
}

# normalize_dir_path - Normalize a directory path to `/` separators
#
# Turns `\` into `/`, collapses repeated `/` (except a leading UNC `//`), and strips
# one trailing `/` (`/a//b/` -> `/a/b`). The path need not exist; `.`/`..` are kept.
#
# @note `/` stays `/`. `C:\` becomes `C:`; callers append `/<rel>`.
# @note A leading `//` (UNC) is kept: collapsing it would name another path under MSYS.
#       Three or more leading `/` collapse to one; a bare `//` gives `/`.
# @note The path must not contain a newline.
# @arg $1 Directory path, optional (a missing argument is treated as empty)
# @stdout Normalized path followed by a newline (an empty line for empty input)
# @return 0 always
normalize_dir_path() {
  printf '%s\n' "${1:-}" | sed -E 's#\\#/#g; s#^/{3,}#/#; s#([^/])/+#\1/#g; s#(.)/$#\1#'
}

# strip_suffix - Remove one trailing occurrence of a literal suffix from a string
#
# Prints the string with the suffix removed once from its end
# (e.g. `rules/.gitignore.org` `.org` -> `rules/.gitignore`, `a.org.org` -> `a.org`).
# A string that does not end with the suffix is printed unchanged.
#
# @note Only a suffix of the whole string is removed, so a `.org` inside a
#       directory name is kept (`rules.org/a.md` is unchanged).
# @note The suffix is quoted in the expansion, so it is literal: glob characters
#       such as `*` or `?` are not treated as patterns.
# @arg $1 String (typically a relative path)
# @arg $2 Suffix to remove (an empty suffix removes nothing)
# @stdout The resulting string followed by a newline (an empty line for empty input)
# @return 0 always
strip_suffix() {
  printf '%s\n' "${1%"$2"}"
}

# utc_timestamp - Print the current time in UTC
#
# The one definition of the timestamp format recorded in the session and project files.
#
# @stdout ISO 8601 time to the second, such as `2026-01-02T03:04:05Z`, followed by a newline
# @return The status of date
utc_timestamp() {
  date -u +"%Y-%m-%dT%H:%M:%SZ"
}

# ============================================================================
# Environment validation (validate_env)
# ============================================================================

# validate_env - Validate that required environment tools are available
#
# @note Exports jqexe into the caller's shell: "jq" if available, otherwise "jaq".
#       jqexe is overwritten unconditionally, even if it was set before the call.
#       Call it as `validate_env || exit 1`; a command substitution such as
#       `$(validate_env)` runs it in a subshell and discards the export.
# @stderr Error message if validation fails
# @return 0 if all requirements are met, 1 if neither jq nor jaq is installed
#
# Mock support: define validate_env before sourcing this file to override.
if ! declare -f validate_env > /dev/null 2>&1; then
  validate_env() {
    if command -v jq > /dev/null 2>&1; then
      export jqexe="jq"
    elif command -v jaq > /dev/null 2>&1; then
      export jqexe="jaq"
    else
      echo "Error: jq or jaq is required but not installed." >&2
      return 1
    fi
    return 0
  }
fi

# ============================================================================
# Supported programming languages
# ============================================================================

# Programming languages accepted by --prog. The one list for init, project, and module.
SUPPORTED_LANGUAGES=(typescript go python rust shell)

##
# @description Check a language against SUPPORTED_LANGUAGES (no output)
# @arg $1 string Language to check
# @return 0 if supported, 1 otherwise
validate_language() {
  local lang="$1" supported
  for supported in "${SUPPORTED_LANGUAGES[@]}"; do
    [[ $lang == "$supported" ]] && return 0
  done
  return 1
}

##
# @description Normalize language aliases (bash -> shell)
# @arg $1 string Language name
# @stdout The normalized language name
normalize_language() {
  case "$1" in
    bash) echo "shell" ;;
    *) echo "$1" ;;
  esac
}

##
# @description validate_language, with the error line for callers that report it
# @arg $1 string Language to check
# @stderr `Error: Unsupported language: <lang>. Supported: <list>` when unsupported
# @return 0 if supported, 1 otherwise
require_language() {
  validate_language "$1" && return 0
  echo "Error: Unsupported language: ${1}. Supported: ${SUPPORTED_LANGUAGES[*]}" >&2
  return 1
}
