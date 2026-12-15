#!/usr/bin/env bash
# src: runners/run-textlint.sh
# @(#) : textlint runner
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1091

set -euo pipefail

# Init variables
# shellcheck source=runners/libs/init-vars.lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/libs/init-vars.lib.sh"

# load utility library
# shellcheck source=runners/libs/utils.lib.sh
. "${SCRIPT_ROOT}/libs/utils.lib.sh"

# load argument parser library
# shellcheck source=runners/libs/args.lib.sh
. "${SCRIPT_ROOT}/libs/args.lib.sh"

# load lint argument resolution (resolve_lint_filelist)
# shellcheck source=runners/libs/get-filelist.lib.sh
. "${SCRIPT_ROOT}/libs/get-filelist.lib.sh"

# Config file path relative to the global config directory
readonly CONFIG_GLOBAL_RELPATH='textlintrc.yaml'

# Config file path relative to PROJECT_ROOT
readonly CONFIG_LOCAL_RELPATH='configs/textlintrc.yaml'

# textlint options whose value is the next argument (see `textlint --help`)
readonly TEXTLINT_VALUE_OPTIONS='-c --config --ignore-path --stdin-filename -o --output-file -f --format --plugin --rule --preset --rulesdir --cache-location --rules-base-directory'

# @description Parse arguments: every argument is passed through
# @arg $@ Command line arguments
# @set ARGS_REST All arguments, unmodified
_parse_args() {
  args_init
  args_passthrough
  parse_args "$@"
}

# @description Rewrite LINT_FILES so that each path matches only as that file.
#              textlint expands every argument as a glob and converts '\' to '/' first,
#              so special characters are written as character classes, not backslash escapes.
#              A path containing '{' is rejected: '{' cannot appear in the pattern (brace expansion),
#              and a class standing in for it matches other files too, which --fix would rewrite
# @noargs
# @set LINT_FILES The paths as glob patterns
# @stderr Error: line naming the first path that contains '{'
# @exitcode 0 on success
# @exitcode 1 A path contains '{'
_escape_lint_files() {
  local file
  for file in "${LINT_FILES[@]}"; do
    if [[ $file == *'{'* ]]; then
      echo "Error: path contains '{', which cannot be passed to textlint as a literal path: ${file}" >&2
      return 1
    fi
  done
  LINT_FILES=("${LINT_FILES[@]//'['/'[[]'}")
  LINT_FILES=("${LINT_FILES[@]//'*'/'[*]'}")
  LINT_FILES=("${LINT_FILES[@]//'?'/'[?]'}")
  LINT_FILES=("${LINT_FILES[@]//'('/'[(]'}")
}

# @description Run textlint with the checked-in config,
#              or with the global config when the checked-in one is absent
# @arg $@ string Options, files, directories, globs and '!' exclusions.
#   Every invocation is resolved by resolve_lint_filelist (see its shdoc), so textlint receives
#   the options and a list of files, never a directory, a glob of the caller or a '!' argument.
#   TEXTLINT_VALUE_OPTIONS keeps values such as 'json' in '--format json' from being read as paths.
#   '-' (stdin) is passed through. With '--stdin' all arguments are passed through as given,
#   and no file is resolved. A file ignored by .textlintignore is still left out by textlint.
#   A file whose path contains '{' is an error (see _escape_lint_files).
#   Unsupported by decision: directories and globs outside the project root
#   (absolute, or containing '..'). A single file outside it can still be named, without exclusions.
# @stderr "Error: <not-found message>" when no config file is found
# @stderr "Error: path not found: <path>" when a path does not exist and is not a glob
# @stderr "Error: no files to lint" when no file is left
# @exitcode 0 All checks passed
# @exitcode 1 Lint error, or the arguments could not be resolved to at least one file
# @exitcode 78 (EXIT_CONFIG_NOT_FOUND) Config file not found
main() {
  _parse_args "$@"
  local configFile
  configFile="$(require_config_file "$CONFIG_GLOBAL_RELPATH" "$CONFIG_LOCAL_RELPATH")" || return $?

  local -a baseArgs=(--config "$configFile" --cache --cache-location .cache/textlint/textlintcache)
  if [[ " ${ARGS_REST[*]-} " == *' --stdin '* ]]; then
    textlint "${baseArgs[@]}" "${ARGS_REST[@]}"
    return
  fi

  resolve_lint_filelist "$TEXTLINT_VALUE_OPTIONS" ${ARGS_REST[@]+"${ARGS_REST[@]}"} || return 1
  _escape_lint_files || return 1
  textlint "${baseArgs[@]}" ${LINT_OPTIONS[@]+"${LINT_OPTIONS[@]}"} "${LINT_FILES[@]}"
}

if [[ ${BASH_SOURCE[0]} == "${0}" ]]; then
  main "$@"
  exit $?
fi
