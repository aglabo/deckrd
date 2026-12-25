#!/usr/bin/env bash
# src: runners/libs/path.lib.sh
# @(#) : path utility library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# Public functions: normalize_path(), convert_drive_letter(), to_shell_path(), and
# init_path_environ() (called by init_vars()).
# Those starting with "_" are internal. Call order:
#
#   normalize_path
#     1. _parse_allow_options
#     2. _resolve_environ     -> _is_allowed_environ, _expand_environ
#     3. _anchor_path         -> _resolve_environ
#     4. _resolve_dots, _to_bash_path
#     5. _list_allowed_dirs   -> _resolve_environ, _to_bash_path, _is_safe_path
#     6. _is_under_dirs
#     7. _is_safe_path
#   init_path_environ         -> _to_bash_path

# Refuse to load before init-vars.lib.sh. Checked before the guard below, so that
# sourcing again after init-vars.lib.sh still loads this file
if [[ -z ${_AGLA_LIB_DIR:-} ]]; then
  echo "Error: path.lib.sh: source init-vars.lib.sh first" >&2
  return 1
fi

# Guard against double sourcing
[[ -n ${_LIB_PATH_LOADED:-} ]] && return 0
readonly _LIB_PATH_LOADED=1

# Allowed directory or file name: letters, digits, "_" and "-", optionally starting with ".",
# with single spaces or "." between them. "~" (Windows short names) is allowed too, except
# as the first character of a name or right after its leading "."
readonly _PATH_NAME_REGEX='^\.?[A-Za-z0-9_-][A-Za-z0-9_~-]*([ .][A-Za-z0-9_~-]+)*$'

# Path starting with ${NAME}: NAME, then the rest beginning with "/"
readonly _PATH_ENVIRON_REGEX='^\$\{([A-Za-z_][A-Za-z0-9_]*)\}(/.*)?$'

# Variables a path may embed as a leading ${NAME}, filled by init_path_environ().
# Values are absolute bash paths. -g keeps it global when this file is sourced inside a function
declare -gA PATH_ENVIRON=()

# -----------------------------------------------------------------------------
# Checks: return 0/1 only, print nothing
# -----------------------------------------------------------------------------

#
# @description Check that every name of a bash path is allow-listed. Prints nothing
# @arg $1 string Path in the bash form
# @exitcode 0 All names are allowed
# @exitcode 1 Path empty or holding a name that is not allowed
#
_is_safe_path() {
  # Keep the ranges of the regular expression ASCII-only in every locale
  local LC_ALL=C
  local __rest="$1" __name

  [[ -n $__rest ]] || return 1
  # Split by expansion: `read` would stop at a newline and leave the rest unchecked
  while [[ -n $__rest ]]; do
    __name="${__rest%%/*}"
    __rest="${__rest#"$__name"}"
    __rest="${__rest#/}"
    [[ -z $__name || $__name =~ $_PATH_NAME_REGEX ]] || return 1
  done
  return 0
}

#
# @description Check that a variable name is one of the allowed names. Prints nothing
# @arg $1 string Variable name
# @arg $@ string Allowed names
# @exitcode 0 Allowed
# @exitcode 1 Not allowed, or no name given
#
_is_allowed_environ() {
  local __name="$1" __allowed
  shift
  for __allowed in "$@"; do
    [[ $__name != "$__allowed" ]] || return 0
  done
  return 1
}

#
# @description Check that a path is one of the directories or under one of them.
#              The comparison is case-sensitive and lexical; symbolic links are not followed.
#              Prints nothing
# @arg $1 string Path in the bash form (see _to_bash_path())
# @arg $@ string Directories in the bash form; a relative one matches nothing
# @exitcode 0 Under one of the directories
# @exitcode 1 Outside all of them, or no directory given
#
_is_under_dirs() {
  local __path="$1" __dir
  shift

  for __dir in "$@"; do
    [[ $__dir == /* ]] || continue
    [[ $__path != "$__dir" && $__path != "${__dir%/}"/* ]] || return 0
  done
  return 1
}

# -----------------------------------------------------------------------------
# Conversions: string in, string out; the file system is not looked at
# -----------------------------------------------------------------------------

#
# @description Convert a path to the bash form: "Z:\tmp\" to "/z/tmp".
#              A drive letter is lowercased ("/C/dir" too); the case of the rest is kept.
#              Repeated and trailing "/" are removed, keeping a leading "//" (UNC) and "/".
#              String conversion only; the path does not have to exist
# @arg $1 string Path
# @stdout Absolute bash path; nothing when the path is rejected
# @exitcode 0 Path accepted
# @exitcode 1 Path empty, relative or holding "." or ".."
#
_to_bash_path() {
  # Keep the drive letter range ASCII-only in every locale
  local LC_ALL=C
  local __path="${1//\\//}" __prefix='/'

  if [[ $__path =~ ^([A-Za-z]):(/.*)$ ]]; then
    __path="/${BASH_REMATCH[1]}${BASH_REMATCH[2]}"
  fi
  [[ $__path == /* ]] || return 1
  if [[ $__path =~ ^/([A-Za-z])(/.*)?$ ]]; then
    __path="/${BASH_REMATCH[1],,}${BASH_REMATCH[2]}"
  fi
  [[ ! "${__path}/" =~ /\.\.?/ ]] || return 1

  [[ $__path != //[!/]* ]] || __prefix='//'
  while [[ $__path == *//* ]]; do
    __path="${__path//\/\///}"
  done
  __path="${__path#/}"
  printf '%s\n' "${__prefix}${__path%/}"
}

#
# @description Resolve "." and ".." of an absolute path. String processing only:
#              the file system is not looked at, and symbolic links are not followed
# @arg $1 string Absolute path with "/" separators ("/", "//server/share" or "C:/" form)
# @stdout The resolved path; nothing on error
# @exitcode 0 Resolved
# @exitcode 1 Path relative, or ".." goes above the root (above the share of a UNC path)
#
_resolve_dots() {
  local LC_ALL=C
  local __path="$1" __prefix='/' __rest __name
  local -a __name_list=()
  local __floor=0

  case $__path in
    [A-Za-z]:/*) __prefix="${__path:0:3}" ;;
    //[!/]*) __prefix='//' __floor=2 ;;
    /*) ;;
    *) return 1 ;;
  esac
  __rest="${__path#"$__prefix"}"

  while [[ -n $__rest ]]; do
    __name="${__rest%%/*}"
    __rest="${__rest#"$__name"}"
    __rest="${__rest#/}"
    case $__name in
      '' | .) ;;
      ..)
        ((${#__name_list[@]} > __floor)) || return 1
        unset '__name_list[-1]'
        ;;
      *) __name_list+=("$__name") ;;
    esac
  done

  local IFS=/
  printf '%s%s\n' "$__prefix" "${__name_list[*]-}"
}

#
# @description Replace a leading ${NAME} of a path with a value
# @arg $1 string Path with "/" separators
# @arg $2 string Value of NAME
# @stdout The expanded path; the path as it is when it has no leading ${NAME}
# @exitcode 0 Always
#
_expand_environ() {
  local LC_ALL=C
  local __path="$1" __value="$2" __rest

  if [[ $__path =~ $_PATH_ENVIRON_REGEX ]]; then
    __rest="${BASH_REMATCH[2]}"
    # Drop the value's trailing "/" so that "/" does not turn into a UNC "//"
    [[ -z $__rest ]] || __value="${__value%/}"
    __path="${__value}${__rest}"
  fi
  printf '%s\n' "$__path"
}

#
# @description Print a drive letter path in the form of the current shell.
#              Only "X:" at the head is replaced; everything after it is kept as is.
#              A path that does not start with an ASCII drive letter and ":/" or ":\" is
#              printed unchanged.
#              Git Bash (uname -s starts with "MINGW" or "MSYS"): "/<lowercased x>"
#              WSL (uname -r contains "microsoft", ignoring case): "<mount root>/<lowercased x>"
#              Other shells: the path is printed unchanged.
#              uname is run for each value that is omitted or empty
# @arg $1 string Path; converted only when it starts with "X:/" or "X:\"
# @arg $2 string Value of "uname -s" (default: output of "uname -s")
# @arg $3 string Value of "uname -r" (default: output of "uname -r")
# @arg $4 string WSL mount root; one trailing "/" is dropped (default: "/mnt")
# @stdout The converted path
# @exitcode 0 Always
#
convert_drive_letter() {
  # Keep the drive letter range ASCII-only in every locale
  local LC_ALL=C
  local __drive="${1:0:1}" __os="${2:-$(uname -s)}" __release="${3:-$(uname -r)}" __root=''
  if [[ $1 != [A-Za-z]:[/\\]* ]]; then
    printf '%s\n' "$1"
    return 0
  fi
  if [[ $__os != MINGW* && $__os != MSYS* ]]; then
    if [[ ${__release,,} != *microsoft* ]]; then
      printf '%s\n' "$1"
      return 0
    fi
    __root="${4:-/mnt}"
    __root="${__root%/}"
  fi
  printf '%s/%s%s\n' "$__root" "${__drive,,}" "${1:2}"
}

#
# @description Print a path with "/" only, its drive letter in the form of the current shell.
#              Every "\" is turned into "/", then the leading drive letter is converted by
#              convert_drive_letter(). Everything else is kept: ".", "..", repeated and trailing
#              "/", relative paths and an empty path. Only strings are processed: nothing is
#              expanded and the file system is not read.
#              No path is rejected: this is not a safety check and does not replace
#              normalize_path()
# @arg $1 string Path
# @arg $2 string Value of "uname -s" (default: output of "uname -s")
# @arg $3 string Value of "uname -r" (default: output of "uname -r")
# @arg $4 string WSL mount root (default: "/mnt")
# @stdout The converted path
# @exitcode 0 Always
#
to_shell_path() {
  convert_drive_letter "${1//\\//}" "${2:-}" "${3:-}" "${4:-}"
}

# -----------------------------------------------------------------------------
# PATH_ENVIRON: register the embeddable variables and resolve ${NAME}
# -----------------------------------------------------------------------------

#
# @description Store the current values of the embeddable variables in PATH_ENVIRON, in the
#              bash form. A variable whose value _to_bash_path() rejects is not stored.
#              Called by init_vars(); call it again after changing one of the variables
# @noargs
# @set PATH_ENVIRON Name to value; ProjectRoot and ScriptRoot hold PROJECT_ROOT and SCRIPT_ROOT
# @exitcode 0 Always
#
init_path_environ() {
  local __entry __source __value
  PATH_ENVIRON=()
  for __entry in XDG_CONFIG_HOME HOME TEMP TMP ProjectRoot=PROJECT_ROOT ScriptRoot=SCRIPT_ROOT; do
    __source="${__entry#*=}"
    __value="$(_to_bash_path "${!__source:-}")" || continue
    PATH_ENVIRON[${__entry%%=*}]="$__value"
  done
}

#
# @description Unify separators to "/" and expand a leading ${NAME} from PATH_ENVIRON
# @arg $1 string Path
# @stdout The expanded path; NAME when it is not allowed
# @exitcode 0 Expanded, or no leading ${NAME}
# @exitcode 1 NAME is not in PATH_ENVIRON
#
_resolve_environ() {
  local LC_ALL=C
  local __path="${1//\\//}" __name

  if [[ $__path =~ $_PATH_ENVIRON_REGEX ]]; then
    __name="${BASH_REMATCH[1]}"
    if ! _is_allowed_environ "$__name" "${!PATH_ENVIRON[@]}"; then
      printf '%s\n' "$__name"
      return 1
    fi
    __path="$(_expand_environ "$__path" "${PATH_ENVIRON[$__name]}")"
  fi
  printf '%s\n' "$__path"
}

# -----------------------------------------------------------------------------
# Steps of normalize_path()
# -----------------------------------------------------------------------------

#
# @description Put a relative path under ProjectRoot
# @arg $1 string Non-empty path with "/" separators
# @stdout The path, under ProjectRoot when relative; "ProjectRoot" when that is not available
# @exitcode 0 Absolute path printed
# @exitcode 1 Relative path without ProjectRoot
#
_anchor_path() {
  if [[ $1 == /* || $1 == [A-Za-z]:/* ]]; then
    printf '%s\n' "$1"
    return 0
  fi
  _resolve_environ "\${ProjectRoot}/$1"
}

#
# @description Collect the directories of the --allow options of normalize_path() into the
#              caller's array __allow_list, which the caller declares empty
# @arg $@ string Arguments after the path: "--allow <dir>" pairs
# @set __allow_list The <dir> values in the given order
# @stderr "Error: invalid argument: <arg>" for --allow without a value or any other argument
# @exitcode 0 All arguments are pairs, or none given
# @exitcode 1 Invalid argument
#
_parse_allow_options() {
  while (($#)); do
    if [[ $1 != --allow ]] || (($# < 2)); then
      echo "Error: invalid argument: $1" >&2
      return 1
    fi
    __allow_list+=("$2")
    shift 2
  done
}

#
# @description List the directories normalize_path() accepts paths under
# @arg $@ string Directories, may start with ${NAME}; the directories in PATH_ENVIRON when omitted
#             (only the .config directory for HOME). An empty string counts as given
# @stdout Absolute bash paths, one per line. A directory that holds a variable that is not
#         allowed, is relative, or is rejected by _to_bash_path() or _is_safe_path() is left out
# @exitcode 0 Always
#
_list_allowed_dirs() {
  local -a __root_list=("$@")
  local __root __name __dir

  if ((${#__root_list[@]} == 0)); then
    for __name in "${!PATH_ENVIRON[@]}"; do
      # Only the config directory of HOME is accessible, not the whole of it
      if [[ $__name == HOME ]]; then
        __root_list+=("${PATH_ENVIRON[HOME]%/}/.config")
      else
        __root_list+=("${PATH_ENVIRON[$__name]}")
      fi
    done
  fi

  for __root in ${__root_list[@]+"${__root_list[@]}"}; do
    __dir="$(_resolve_environ "$__root")" || continue
    __dir="$(_to_bash_path "$__dir")" || continue
    _is_safe_path "$__dir" || continue
    printf '%s\n' "$__dir"
  done
}

# -----------------------------------------------------------------------------
# Entry point
# -----------------------------------------------------------------------------

#
# @description Expand a leading ${NAME} from PATH_ENVIRON, make the path absolute in the bash
#              form with "." and ".." resolved, and accept it only when it is one of the allowed
#              directories or under one of them, and every name of it is allow-listed.
#              The allowed directories are those given by --allow, which replace the default ones
#              of _list_allowed_dirs(); an empty --allow value allows nothing and does not bring
#              the default ones back. The arguments are checked before the path
# @arg $1 string Path; a relative path is relative to ProjectRoot
# @option --allow <dir> Allowed directory, may start with ${NAME}; may be repeated
# @stdout Absolute bash path ("C:/dir" as "/c/dir"); nothing on error
# @stderr "Error: invalid argument: <arg>" for --allow without a value or any other extra argument
# @stderr "Error: invalid environ: <NAME>" when NAME is not in PATH_ENVIRON
# @stderr "Error: invalid path: <path>" when the path is rejected
# @stderr "Error: path not accessible: <path>" when the path is outside the accessible directories
# @exitcode 0 Path accepted
# @exitcode 1 Path rejected
#
normalize_path() {
  local LC_ALL=C
  local __input="$1"
  shift
  local __path
  local -a __allow_list=() __dir_list=()

  _parse_allow_options "$@" || return 1

  # Checked first, so that an empty path does not become ProjectRoot
  if [[ -z $__input ]]; then
    echo "Error: invalid path: ${__input}" >&2
    return 1
  fi
  # On failure the captured text is the name of the variable
  if ! __path="$(_resolve_environ "$__input")"; then
    echo "Error: invalid environ: ${__path}" >&2
    return 1
  fi
  if ! __path="$(_anchor_path "$__path")"; then
    echo "Error: invalid environ: ${__path}" >&2
    return 1
  fi
  # ".." must be gone before the directory check, which compares strings
  if ! __path="$(_resolve_dots "$__path")" || ! __path="$(_to_bash_path "$__path")"; then
    echo "Error: invalid path: ${__input}" >&2
    return 1
  fi

  mapfile -t __dir_list < <(_list_allowed_dirs ${__allow_list[@]+"${__allow_list[@]}"})
  if ! _is_under_dirs "$__path" ${__dir_list[@]+"${__dir_list[@]}"}; then
    echo "Error: path not accessible: ${__input}" >&2
    return 1
  fi
  if ! _is_safe_path "$__path"; then
    echo "Error: invalid path: ${__input}" >&2
    return 1
  fi

  printf '%s\n' "$__path"
  return 0
}
