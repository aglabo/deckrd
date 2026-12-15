#!/usr/bin/env bash
# skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/check-test-abbrs.unit.spec.sh
# @(#) : BDD unit tests for check-test-abbrs.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# --- Internal helpers ---

# Constants
# The script under test. Run as a subprocess
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/check-test-abbrs.sh"
# Usage output
_USAGE='Usage: check-test-abbrs.sh [-h|--help]'
# Path of the module declaration fixture
_P1='docs/.deckrd/a/m/workspaces/module/module.md'
_P2='docs/.deckrd/b/n/workspaces/module/module.md'
_P3='docs/.deckrd/c/o/workspaces/module/module.md'
# Legacy heading of the abbreviation table
_HEADING='## テスト対象の略語'
# English heading of the abbreviation table
_EN_HEADING='## Test target abbreviations'
# Row for abbreviation AA
_AA_ROW='| `AA` | x |'
# Content of a declaration whose table has only AA
_AA_TABLE="${_HEADING}"$'\n'"${_AA_ROW}"
# Success output for 1 abbreviation and 1 declaration
_ONE_EACH='OK: 1 abbreviations, 1 declarations'
# Start of the duplicate error line
_DUP='Error: duplicate abbreviation'
# Error output when AA in P1 is duplicated within P1
_DUP_P1="${_DUP} AA: ${_P1}"
# Error lines for unclosed code fences in P1 and P2
_UNCLOSED_P1="Error: ${_P1}: unclosed code fence"
_UNCLOSED_P2="Error: ${_P2}: unclosed code fence"
# Error output when there are no abbreviations
_NONE='Error: no abbreviation found'
# Read error line for a declaration that does not exist
_UNREADABLE='Error: docs/.deckrd/a/gone/workspaces/module/module.md: cannot read'
# Lines of a fake find that lists the missing declaration and P2. $1 is the docs directory find receives
_FIND_WITH_GONE='printf "%s\n" "$1/a/gone/workspaces/module/module.md" "$1/b/n/workspaces/module/module.md"'
# First line of the git message that rejects a repository with a different owner
_DUBIOUS="fatal: detected dubious ownership in repository at '/r'"
# git message for reading a broken repository
_BROKEN_REPO='fatal: not a git repository: /r/.git/worktrees/w'
# Lines of a fake git that answers "outside the repository" in English only when LC_ALL=C
_OUTSIDE_GIT=(
  '[[ ${LC_ALL-} == C ]] && echo "fatal: not a git repository (or any of the parent directories): .git" >&2'
  '[[ ${LC_ALL-} == C ]] || echo "fatal: translated message" >&2'
  'exit 128'
)

# Functions
# Creates an empty fixture directory outside git and clears the scan root and declaration location variables.
# Also clears git environment variables so the caller's repository is not read
_setup_fixture() {
  _FIXTURE="$(mktemp -d)"
  unset TEST_ID_CHECK_ROOT MODULE_DOCS_SUBDIR DECKRD_DOCS DECKRD_DOCS_DIR GIT_DIR GIT_WORK_TREE
}

# Removes the fixture directory
_teardown_fixture() {
  rm -rf "$_FIXTURE"
}

# Creates a file in the fixture. $1: path relative to the root, $2 and later: file lines
_write_file() {
  local path="${_FIXTURE}/$1"
  shift
  mkdir -p "${path%/*}"
  printf '%s\n' "$@" >"$path"
}

# Creates only the non-empty declarations, in order from P1. $@: contents of P1, P2, P3
_write_texts() {
  local -a paths=("$_P1" "$_P2" "$_P3")
  local i=0 text
  for text in "$@"; do
    [[ -z $text ]] || _write_file "${paths[i]}" "$text"
    i=$((i + 1))
  done
}

# Creates a declaration with an abbreviation table. $1: path relative to the root, $2 and later: abbreviations
_write_decl() {
  local path="$1" abbr
  local -a lines=("$_HEADING")
  shift
  for abbr in "$@"; do
    lines+=("| \`${abbr}\` | x |")
  done
  _write_file "$path" "${lines[@]}"
}

# Creates one declaration per argument, in order from P1. $@: space-separated abbreviations
_write_decls() {
  local -a paths=("$_P1" "$_P2" "$_P3") abbrs
  local i=0 arg
  for arg in "$@"; do
    read -r -a abbrs <<<"$arg"
    _write_decl "${paths[i]}" "${abbrs[@]}"
    i=$((i + 1))
  done
}

# Creates P1 with an AA table and appends a string to the end without a newline. $1: the string to append
_write_aa_followed_by() {
  _write_texts "$_AA_TABLE"
  printf '%s' "$1" >>"${_FIXTURE}/${_P1}"
}

# Runs the checker with the fixture root as cwd. $@: checker arguments
# Arguments are passed only on the When run line, which shellcheck does not recognize as a call
# shellcheck disable=SC2120
_run_check() {
  cd "$_FIXTURE" && bash "$_SCRIPT" "$@"
}

# Creates an empty subdirectory in the fixture and runs the checker with it as cwd
_run_check_in_subdir() {
  mkdir -p "${_FIXTURE}/sub" && cd "${_FIXTURE}/sub" && bash "$_SCRIPT"
}

# Makes the fixture a git repository and runs the checker from a subdirectory.
# On a filesystem that does not record owners, git stops with "dubious ownership",
# so safe.directory is passed to this process only, without changing the user git config
_run_check_in_git_subdir() {
  git init -q "$_FIXTURE" &&
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0='*' _run_check_in_subdir
}

# Sets TEST_ID_CHECK_ROOT to the fixture and runs the checker from a subdirectory
_run_check_with_root() {
  TEST_ID_CHECK_ROOT="$_FIXTURE" _run_check_in_subdir
}

# Runs the checker with MODULE_DOCS_SUBDIR set to meta
_run_check_with_docs_subdir() {
  MODULE_DOCS_SUBDIR=meta _run_check
}

# Runs the checker with the fixture root as cwd and extra variables. $@: NAME=value
_run_check_with_env() {
  cd "$_FIXTURE" && env "$@" bash "$_SCRIPT"
}

# Runs the checker from a subdirectory with a relative DECKRD_DOCS, TEST_ID_CHECK_ROOT
# naming the fixture and PROJECT_ROOT naming another directory
_run_check_anchored_at_root() {
  DECKRD_DOCS=meta PROJECT_ROOT="${_FIXTURE}/sub" _run_check_with_root
}

# Runs the checker with --help while DECKRD_DOCS starts with ~
_run_help_with_tilde_docs() {
  DECKRD_DOCS='~/docs' _run_check --help
}

# Creates a command in the fixture .bin/. $1: command name, $2 and later: lines of the bash script
_write_command() {
  local name="$1"
  shift
  _write_file ".bin/${name}" "#!${BASH}" "$@"
  chmod +x "${_FIXTURE}/.bin/${name}"
}

# Puts a fake git at the front of PATH and runs the checker from a subdirectory.
# $@: lines of the fake git bash script
_run_check_in_subdir_with_git() {
  _write_command git "$@"
  PATH="${_FIXTURE}/.bin:${PATH}" _run_check_in_subdir
}

# Runs the checker while git fails with exit code 128. $1: git stderr
_run_check_with_failing_git() {
  _FAKE_GIT_STDERR="$1" _run_check_in_subdir_with_git 'printf "%s\n" "$_FAKE_GIT_STDERR" >&2' 'exit 128'
}

# Clears LC_ALL and runs the checker while git answers "outside the repository"
_run_check_outside_git() {
  unset LC_ALL
  _run_check_in_subdir_with_git "${_OUTSIDE_GIT[@]}"
}

# Runs the checker from a subdirectory with a PATH that has no git.
# .bin/ holds only scripts that call the commands the checker uses
_run_check_without_git() {
  local name
  for name in find sort dirname; do
    _write_command "$name" "exec '$(command -v "$name")' \"\$@\""
  done
  cd "${_FIXTURE}/sub" && PATH="${_FIXTURE}/.bin" "$BASH" "$_SCRIPT"
}

# Runs the checker by a path relative to the skill directory, with TEST_ID_CHECK_ROOT
# naming the fixture
_run_check_by_relative_path() {
  cd "${_SCRIPT%/scripts/*}" && TEST_ID_CHECK_ROOT="$_FIXTURE" bash "scripts/${_SCRIPT##*/}"
}

# Runs the checker by a relative path while CDPATH names a directory that has another
# scripts directory
_run_check_by_relative_path_with_cdpath() {
  mkdir -p "${_FIXTURE}/decoy/scripts" && CDPATH="${_FIXTURE}/decoy" _run_check_by_relative_path
}

# Puts a fake find at the front of PATH and runs the checker. $1: body of the fake find
_run_check_with_find() {
  _write_command find "$1"
  PATH="${_FIXTURE}/.bin:${PATH}" _run_check
}

# --- Tests ---

# Duplicate abbreviation check. Table reading, code fences, and reporting of duplicates and read failures
Describe 'T-ABR-ABCK: check_abbrs()'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'When: normal cases'
    Describe 'the table of a declaration'
      # Branch number, description, abbreviation count, declaration count, content of P1, content of P2
      Parameters
        '01' 'a declaration without a table' 1 2 "$_AA_TABLE" '## 概要'
        '02' 'only the first column' 2 1 "${_HEADING}"$'\n| `AA` | `main` |\n| `BB` | `main` |'
        '03' 'a heading with a trailing tab' 1 1 "${_HEADING}"$'\t\n'"$_AA_ROW"
        '04' 'a CRLF declaration' 1 1 "${_HEADING}"$'\r\n'"${_AA_ROW}"$'\r'
        '05' 'no heading with trailing text' 1 2 "${_HEADING} (旧)"$'\n'"$_AA_ROW" "$_AA_TABLE"
        '06' 'a table under the English heading' 1 1 "${_EN_HEADING}"$'\n'"$_AA_ROW"
        '07' 'a table under either heading' 2 2 "${_EN_HEADING}"$'\n'"$_AA_ROW" "${_HEADING}"$'\n| `BB` | x |'
        '08' 'an English heading with a trailing space and tab' 1 1 "${_EN_HEADING}"$' \t\n'"$_AA_ROW"
        '09' 'a CRLF declaration with an English heading' 1 1 "${_EN_HEADING}"$'\r\n'"${_AA_ROW}"$'\r'
        '10' 'no English heading with trailing text' 1 2 "${_EN_HEADING} (old)"$'\n'"$_AA_ROW" "$_AA_TABLE"
        '11' 'no blank or a tab before an abbreviation' 2 1 "${_HEADING}"$'\n|`AA` | x |\n|\t`BB` | x |'
        '12' 'an indented row' 1 1 "${_HEADING}"$'\n  | `AA` | x |'
        '13' 'a name padded inside the backquotes' 1 1 "${_HEADING}"$'\n| ` AA ` | x |'
        '14' 'a table of indented rows' 2 1 "${_HEADING}"$'\n  | `AA` | x |\n\t| `BB` | x |'
      End

      It "Then: [Normal] T-ABR-ABCK-01-$1: reads $2"
        _write_texts "${@:5}"
        When run _run_check
        The status should be success
        The output should equal "OK: $3 abbreviations, $4 declarations"
      End
    End

    Describe 'lines after the table that are not read'
      # Branch number, description, line to append after the AA table. Reading the following AA row would cause a duplicate error
      Parameters
        '01' 'a row after a heading with a tab' $'\n##\t別の表\n| `AA` | x |'
        '02' 'a row in a fence with a language name' $'```markdown\n| `AA` | x |\n```'
        '03' 'a row in an indented fence' $'  ```\n| `AA` | x |\n  ```'
        '04' 'a row after a tilde line in a backtick fence' $'```\n~~~\n| `AA` | x |\n```'
        '05' 'a row in a tilde fence opened with backquotes' $'~~~ `x`\n| `AA` | x |\n~~~'
        '06' 'a row after a level one heading' $'# 別の章\n| `AA` | x |'
        '07' 'backquotes outside the first column' '| x | `AA` |'
        '08' 'rows with empty backquotes' $'| `` | x |\n| `` | x |'
        '09' 'an indented row in an indented fence' $'  ```\n  | `AA` | x |\n  ```'
        '10' 'an indented row after a level one heading' $'# 別の章\n  | `AA` | x |'
        '11' 'indented backquotes outside the first column' $'  | x | `AA` |'
        '12' 'a row with only spaces in the backquotes' $'|   `   ` | x |'
        '13' 'a row with only a tab in the backquotes' $'| `\t` | x |'
        '14' 'two rows with only blanks in the backquotes' $'| `  ` | x |\n| `\t` | x |\n|   `  ` | x |'
      End

      It "Then: [Normal] T-ABR-ABCK-02-$1: ignores $2"
        _write_aa_followed_by "$3"
        When run _run_check
        The status should be success
        The output should equal "$_ONE_EACH"
        The stderr should equal ''
      End
    End

    It 'Then: [Normal] T-ABR-ABCK-11: ignores a markdown file that is not a declaration'
      _write_decls AA
      _write_decl docs/.deckrd/a/m/module.md AA
      When run _run_check
      The status should be success
      The output should equal "$_ONE_EACH"
    End

    It 'Then: [Normal] T-ABR-ABCK-13: counts an empty declaration without an abbreviation'
      _write_texts '' "$_AA_TABLE"
      mkdir -p "${_FIXTURE}/${_P1%/*}"
      : >"${_FIXTURE}/${_P1}"
      When run _run_check
      The status should be success
      The output should equal 'OK: 1 abbreviations, 2 declarations'
      The stderr should equal ''
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-ABR-ABCK-14: fails when the only declaration is empty'
      mkdir -p "${_FIXTURE}/${_P1%/*}"
      : >"${_FIXTURE}/${_P1}"
      When run _run_check
      The status should be failure
      The output should equal ''
      The stderr should equal "$_NONE"
    End

    Describe 'a duplicate'
      # Branch number, description, expected error output, abbreviations per declaration
      Parameters
        '01' 'in one table' "$_DUP_P1" 'AA AA'
        '02' 'in three declarations, in one line' "${_DUP} AA: ${_P1}, ${_P2}, ${_P3}" AA AA AA
      End

      It "Then: [Error] T-ABR-ABCK-03-$1: reports a duplicate $2"
        _write_decls "${@:4}"
        When run _run_check
        The status should be failure
        The output should equal ''
        The stderr should equal "$3"
      End
    End

    Describe 'a duplicate across the headings, or that differs in blanks'
      # Branch number, description, expected error output, content of P1, content of P2
      Parameters
        '01' 'in two declarations' "${_DUP} AA: ${_P1}, ${_P2}" "${_EN_HEADING}"$'\n'"$_AA_ROW" "$_AA_TABLE"
        '02' 'in one declaration' "$_DUP_P1" "${_AA_TABLE}"$'\n'"${_EN_HEADING}"$'\n'"$_AA_ROW"
        '03' 'of a padded name and the same name unpadded' "${_DUP} AA: ${_P1}, ${_P2}" "${_HEADING}"$'\n| ` AA ` | x |' "$_AA_TABLE"
        '04' 'of an indented row in one declaration' "$_DUP_P1" "${_HEADING}"$'\n| `AA` | x |\n  | `AA` | x |'
        '05' 'of an indented row across declarations' "${_DUP} AA: ${_P1}, ${_P2}" "$_AA_TABLE" "${_HEADING}"$'\n  | `AA` | x |'
        '06' 'of a padded name in one declaration' "$_DUP_P1" "${_HEADING}"$'\n| `AA` | x |\n| ` AA ` | x |'
        '07' 'of an indented and padded row across declarations' "${_DUP} AA: ${_P1}, ${_P2}" "$_AA_TABLE" "${_HEADING}"$'\n  | ` AA ` | x |'
      End

      It "Then: [Error] T-ABR-ABCK-12-$1: reports a duplicate $2"
        _write_texts "${@:4}"
        When run _run_check
        The status should be failure
        The output should equal ''
        The stderr should equal "$3"
      End
    End

    It 'Then: [Error] T-ABR-ABCK-04: reports every duplicate'
      _write_decls 'AA BB' 'AA BB'
      When run _run_check
      The status should be failure
      The output should equal ''
      The lines of stderr should equal 2
      The stderr should include "${_DUP} AA: ${_P1}, ${_P2}"
      The stderr should include "${_DUP} BB: ${_P1}, ${_P2}"
    End

    Describe 'an unclosed code fence'
      # Branch number, description, expected error output (all lines), content per declaration
      Parameters
        '01' 'that hides the table, and nothing else' "$_UNCLOSED_P1" "${_HEADING}"$'\n```\n'"$_AA_ROW"
        '02' 'in every declaration' "${_UNCLOSED_P1}"$'\n'"${_UNCLOSED_P2}" "${_AA_TABLE}"$'\n```' $'~~~'
      End

      It "Then: [Error] T-ABR-ABCK-05-$1: reports an unclosed fence $2"
        _write_texts "${@:4}"
        When run _run_check
        The status should be failure
        The output should equal ''
        The stderr should equal "$3"
      End
    End

    It 'Then: [Error] T-ABR-ABCK-06: fails without the docs directory'
      When run _run_check
      The status should be failure
      The output should equal ''
      The stderr should equal "$_NONE"
    End

    It 'Then: [Error] T-ABR-ABCK-07: reports a failed listing'
      _write_decls AA
      When run _run_check_with_find 'exit 2'
      The status should be failure
      The output should equal ''
      The stderr should equal 'Error: cannot list the module declarations under docs/.deckrd'
    End

    It 'Then: [Error] T-ABR-ABCK-08: fails for an unreadable declaration'
      _write_texts '' "$_AA_TABLE"
      When run _run_check_with_find "$_FIND_WITH_GONE"
      The status should be failure
      The output should equal ''
      The stderr should include "$_UNREADABLE"
    End

    It 'Then: [Error] T-ABR-ABCK-09: reports the duplicates after an unreadable declaration'
      _write_texts '' "${_AA_TABLE}"$'\n'"$_AA_ROW"
      When run _run_check_with_find "$_FIND_WITH_GONE"
      The status should be failure
      The output should equal ''
      The stderr should include "$_UNREADABLE"
      The stderr should include "${_DUP} AA: ${_P2}"
    End
  End

  Describe 'When: edge cases'
    # Branch number, description, string to append after the AA table. Reading the following AA row causes a duplicate error
    Parameters
      '01' 'after a line starting with # without a blank' $'#123 note\n| `AA` | x |'
      '02' 'after a # comment in a fence' $'```\n# comment\n```\n| `AA` | x |'
      '03' 'after a line of inline code' $'```x```\n| `AA` | x |'
      '04' 'after a block closed by a line of inline code' $'```\n```x```\n| `AA` | x |'
      '05' 'after a backquote apart from the fence' $'``` a`b\n| `AA` | x |'
    End

    It "Then: [Edge] T-ABR-ABCK-10-$1: reads a row $2"
      _write_aa_followed_by "$3"
      When run _run_check
      The status should be failure
      The output should equal ''
      The stderr should equal "$_DUP_P1"
    End
  End
End

# Command line and scan root
Describe 'T-ABR-ABMN: main()'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'When: normal cases'
    Describe 'usage'
      Parameters
        '01' -h
        '02' --help
      End

      It "Then: [Normal] T-ABR-ABMN-01-$1: $2 prints the usage"
        When run _run_check "$2"
        The status should be success
        The output should equal "$_USAGE"
        The stderr should equal ''
      End
    End

    Describe 'the current directory as the scan root'
      # Branch number, description, function to run
      Parameters
        '01' 'outside git, whatever the locale' _run_check_outside_git
        '02' 'without git' _run_check_without_git
      End

      It "Then: [Normal] T-ABR-ABMN-05-$1: scans it $2"
        _write_decl "sub/${_P1}" AA
        When run "$3"
        The status should be success
        The output should equal "$_ONE_EACH"
        The stderr should equal ''
      End
    End

    Describe 'the scan root'
      # Branch number, description, function to run, declaration path
      Parameters
        '01' 'the git toplevel from a subdirectory' _run_check_in_git_subdir "$_P1"
        '02' 'TEST_ID_CHECK_ROOT' _run_check_with_root "$_P1"
        '03' 'MODULE_DOCS_SUBDIR' _run_check_with_docs_subdir meta/a/m/workspaces/module/module.md
        '04' 'a relative DECKRD_DOCS of the scan root, not of PROJECT_ROOT' _run_check_anchored_at_root meta/a/m/workspaces/module/module.md
      End

      It "Then: [Normal] T-ABR-ABMN-02-$1: reads the declarations under $2"
        _write_decl "$4" AA
        When run "$3"
        The status should be success
        The output should equal "$_ONE_EACH"
      End
    End

    Describe 'the docs directory variables'
      # Branch number, description, declaration path, variables
      Parameters
        '01' 'DECKRD_DOCS' meta/a/m/workspaces/module/module.md DECKRD_DOCS=meta
        '02' 'DECKRD_DOCS_DIR' meta/a/m/workspaces/module/module.md DECKRD_DOCS_DIR=meta
        '03' 'DECKRD_DOCS before DECKRD_DOCS_DIR' meta/a/m/workspaces/module/module.md DECKRD_DOCS=meta DECKRD_DOCS_DIR=other
        '04' 'DECKRD_DOCS_DIR when DECKRD_DOCS is empty' meta/a/m/workspaces/module/module.md DECKRD_DOCS= DECKRD_DOCS_DIR=meta
        '05' 'docs/.deckrd when both are empty' "$_P1" DECKRD_DOCS= DECKRD_DOCS_DIR=
        '06' 'docs/.deckrd when MODULE_DOCS_SUBDIR is empty' "$_P1" MODULE_DOCS_SUBDIR=
        '07' 'the current directory when TEST_ID_CHECK_ROOT is empty' "$_P1" TEST_ID_CHECK_ROOT=
      End

      It "Then: [Normal] T-ABR-ABMN-06-$1: reads the declarations under $2"
        _write_decl "$3" AA
        When run _run_check_with_env "${@:4}"
        The status should be success
        The output should equal "$_ONE_EACH"
        The stderr should equal ''
      End
    End

    It 'Then: [Normal] T-ABR-ABMN-08: uses an absolute DECKRD_DOCS as is'
      _write_decl meta/a/m/workspaces/module/module.md AA
      mkdir "${_FIXTURE}/sub"
      When run _run_check_with_env "TEST_ID_CHECK_ROOT=${_FIXTURE}/sub" "DECKRD_DOCS=${_FIXTURE}/meta"
      The status should be success
      The output should equal "$_ONE_EACH"
      The stderr should equal ''
    End

    It 'Then: [Normal] T-ABR-ABMN-09: reads MODULE_DOCS_SUBDIR before the other variables, even with ~'
      _write_decl meta/a/m/workspaces/module/module.md AA
      When run _run_check_with_env MODULE_DOCS_SUBDIR=meta 'DECKRD_DOCS=~/docs' 'DECKRD_DOCS_DIR=~/docs'
      The status should be success
      The output should equal "$_ONE_EACH"
      The stderr should equal ''
    End

    It 'Then: [Normal] T-ABR-ABMN-10: prints the usage even with a rejected docs directory'
      When run _run_help_with_tilde_docs
      The status should be success
      The output should equal "$_USAGE"
      The stderr should equal ''
    End

    It 'Then: [Normal] T-ABR-ABMN-11: runs by a relative path from outside the scan root'
      _write_decls AA
      When run _run_check_by_relative_path
      The status should be success
      The output should equal "$_ONE_EACH"
      The stderr should equal ''
    End

    It 'Then: [Normal] T-ABR-ABMN-12: ignores CDPATH when run by a relative path'
      _write_decls AA
      When run _run_check_by_relative_path_with_cdpath
      The status should be success
      The output should equal "$_ONE_EACH"
      The stderr should equal ''
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-ABR-ABMN-03: rejects an argument and runs no check'
      _write_decls 'AA AA'
      When run _run_check extra
      The status should be failure
      The output should equal ''
      The stderr should equal 'Error: Unexpected argument: extra'
    End

    Describe 'an empty or padded argument'
      # Branch number, description, argument
      Parameters
        '01' 'an empty argument' ''
        '02' 'an option with surrounding blanks' ' --help '
      End

      It "Then: [Error] T-ABR-ABMN-13-$1: rejects $2"
        When run _run_check "$3"
        The status should equal 1
        The output should equal ''
        The stderr should equal "Error: Unexpected argument: $3"
      End
    End

    Describe 'a docs directory starting with ~'
      # Branch number, variable
      Parameters
        '01' DECKRD_DOCS
        '02' DECKRD_DOCS_DIR
      End

      It "Then: [Error] T-ABR-ABMN-07-$1: rejects it in $2 and runs no check"
        _write_decls AA
        When run _run_check_with_env "$2=~/docs"
        The status should equal 1
        The output should equal ''
        The stderr should equal 'Error: the docs directory starts with an unexpanded ~: ~/docs'
      End
    End

    Describe 'a git failure'
      # The declaration in sub passes the check, so scanning sub succeeds
      BeforeEach '_write_decl "sub/${_P1}" AA'

      # Branch number, description, git stderr, its first line
      Parameters
        '01' 'dubious ownership, with its first line only' "${_DUBIOUS}"$'\nTo add an exception, call:' "$_DUBIOUS"
        '02' 'a broken repository' "$_BROKEN_REPO" "$_BROKEN_REPO"
      End

      It "Then: [Error] T-ABR-ABMN-04-$1: runs no check and reports $2"
        When run _run_check_with_failing_git "$3"
        The status should equal 1
        The output should equal ''
        The stderr should equal "Error: cannot find the git toplevel: $4"
      End
    End
  End
End
