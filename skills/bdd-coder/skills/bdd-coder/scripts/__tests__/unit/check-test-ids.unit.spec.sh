#!/usr/bin/env bash
# skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/check-test-ids.unit.spec.sh
# @(#) : BDD unit tests for check-test-ids.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC1003,SC2016

# --- Internal helpers ---

# Constants
# The script under test. Run as a subprocess
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/check-test-ids.sh"
# Usage output
_USAGE_LINE='Usage: check-test-ids.sh [--lang <lang>[,<lang>...]]'
# sh group declaration line
_GROUP_LINE="Describe 'T-ABC-AA: x'"
# sh case declaration line
_CASE_LINE="It 'T-ABC-AA-01: x'"
# ts and js group declaration line
_TS_GROUP_LINE="describe('T-ABC-AA: x', f)"
# ts and js case declaration line
_TS_CASE_LINE="it('T-ABC-AA-01: x', f)"
# go group declaration line
_GO_GROUP_LINE='t.Run("T-ABC-AA: x", f)'
# go case declaration line. Indented with a tab in gofmt style
_GO_CASE_LINE=$'\tt.Run("T-ABC-AA-01: x", f)'
# dart group declaration line
_DART_GROUP_LINE="group('T-ABC-AA: x', () {"
# Success output for 1 file, 1 group, 1 case
_ONE_EACH='OK: 1 files, 1 group IDs, 1 case IDs'
# Error output when line 2 of a.spec.sh has no case ID
_NO_CASE_ERROR='Error: a.spec.sh:2: no case ID'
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
# Lines of the plugin for language zz added by the tests
_ZZ_PLUGIN=(
  '. "${BASH_SOURCE[0]%/*}/../libs/report.lib.sh" || return 1'
  '. "${BASH_SOURCE[0]%/*}/../libs/test-id.lib.sh" || return 1'
  '. "${BASH_SOURCE[0]%/*}/../libs/declaration.lib.sh" || return 1'
  'declare -g _ZZ_GROUP_PATTERN="^(Describe) +${_QUOTE}(.*)"'
  'declare -g _ZZ_CASE_PATTERN="^(It) +${_QUOTE}(.*)"'
  "declare -g _ZZ_CASE_START_PATTERN='^(It)( |\$)'"
  'check_zz_line() {'
  '  count_line_declaration "$1" "$2" "$_ZZ_GROUP_PATTERN" "$_ZZ_CASE_PATTERN" "$_ZZ_CASE_START_PATTERN"'
  '}'
  "LANG_FILES[zz]='*.spec.zz'"
  'LANG_HANDLER[zz]=check_zz_line'
)

# Functions
# Creates an empty fixture directory outside git and clears the scan root override.
# Also clears git environment variables so the repository of the caller is neither read nor initialized
_setup_fixture() {
  _FIXTURE="$(mktemp -d)"
  unset TEST_ID_CHECK_ROOT GIT_DIR GIT_WORK_TREE DECKRD_NO_WSL
  export DECKRD_IN_WSL=1 # never reach the real wsl.exe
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

# Creates a.spec.sh with one argument per line. $@: file lines
_write_spec() {
  _write_file a.spec.sh "$@"
}

# Creates a.spec.sh with group 1 and case 1
_write_one_each() {
  _write_spec "$_GROUP_LINE" "$_CASE_LINE"
}

# Creates an a.spec.sh that reports "no case ID" if the check runs. Input for cases where the check must not run
_write_unchecked_spec() {
  _write_spec "$_GROUP_LINE" "It 'sample'"
}

# Creates one sh and one ts test file with non-overlapping IDs
_write_sh_and_ts() {
  _write_one_each
  _write_file b.spec.ts "describe('T-ABC-BB: x', f)" "it('T-ABC-BB-01: x', f)"
}

# Creates a test file with the language group declaration followed by one argument per line.
# $1: ts, go, or dart, $2 and later: lines from line 2 on
_write_lang_spec() {
  local lang="$1"
  shift
  case "$lang" in
    ts) _write_file a.spec.ts "$_TS_GROUP_LINE" "$@" ;;
    go) _write_file a_test.go "$_GO_GROUP_LINE" "$@" ;;
    dart) _write_file a.spec.dart "$_DART_GROUP_LINE" "$@" ;;
  esac
}

# Prints the languages of the bundled language table, comma-separated
_shipped_languages() (
  # shellcheck source=/dev/null
  . "${_SCRIPT%/*}/check-ids/languages.sh" || return 1
  IFS=,
  printf '%s' "${!LANG_PLUGIN[*]}"
)

# Creates files from path and content pairs. $@: repeated path, content
_write_pairs() {
  while [[ $# -gt 0 ]]; do
    _write_file "$1" "$2"
    shift 2
  done
}

# Runs the checker with the given directory as cwd. $1: cwd, $2 and later: checker arguments
_run_check_in() {
  cd "$1" && shift && bash "$_SCRIPT" "$@"
}

# Runs the checker with the fixture root as cwd. $@: checker arguments
_run_check() {
  _run_check_in "$_FIXTURE" "$@"
}

# Creates a command in the fixture .bin/. $1: command name, $2 and later: lines of the bash script
_write_command() {
  local name="$1"
  shift
  _write_file ".bin/${name}" "#!${BASH}" "$@"
  chmod +x "${_FIXTURE}/.bin/${name}"
}

# Puts the fake commands in .bin/ at the front of PATH and runs the checker. $@: checker arguments
_run_check_with_fakes() {
  PATH="${_FIXTURE}/.bin:${PATH}" _run_check "$@"
}

# Runs the checker with a PATH that has no rg or git, so the find enumeration is used.
# .bin/ holds only scripts that call the commands the checker uses
_run_check_with_find() {
  local name
  for name in sed sort find; do
    _write_command "$name" "exec '$(command -v "$name")' \"\$@\""
  done
  cd "$_FIXTURE" && PATH="${_FIXTURE}/.bin" "$BASH" "$_SCRIPT"
}

# Makes git treat the fixture as the toplevel and runs the checker from the subdirectory sub.
# On a filesystem that does not record owners, git stops with "dubious ownership",
# so safe.directory is passed to this process only, without changing the user git config
_run_check_in_git_sub() {
  GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0='*' \
    _run_check_in "${_FIXTURE}/sub"
}

# Puts a fake git at the front of PATH and runs the checker from the subdirectory sub.
# $@: lines of the fake git bash script
_run_check_in_sub_with_git() {
  _write_command git "$@"
  PATH="${_FIXTURE}/.bin:${PATH}" _run_check_in "${_FIXTURE}/sub"
}

# Runs the checker while git fails with exit code 128. $1: git stderr
_run_check_with_failing_git() {
  _FAKE_GIT_STDERR="$1" _run_check_in_sub_with_git 'printf "%s\n" "$_FAKE_GIT_STDERR" >&2' 'exit 128'
}

# Clears LC_ALL and runs the checker while git answers "outside the repository"
_run_check_outside_git() {
  unset LC_ALL
  _run_check_in_sub_with_git "${_OUTSIDE_GIT[@]}"
}

# Succeeds when rg is not on PATH. Skip condition for cases that verify the rg enumeration
_rg_missing() {
  ! command -v rg >/dev/null 2>&1
}

# Points the config location at the fixture so rg does not read the user git ignore settings
_isolate_ignore_config() {
  export HOME="$_FIXTURE" XDG_CONFIG_HOME="$_FIXTURE"
}

# Creates a copy of the whole checker outside the fixture. Test plugins are added to the copy only
_setup_tool() {
  _TOOL="$(mktemp -d)"
  mkdir -p "${_TOOL}/libs" "${_TOOL}/check-ids/libs" "${_TOOL}/check-ids/plugins"
  cp "$_SCRIPT" "$_TOOL"
  cp "${_SCRIPT%/*}"/libs/*.lib.sh "${_TOOL}/libs"
  cp "${_SCRIPT%/*}"/check-ids/*.sh "${_TOOL}/check-ids"
  cp "${_SCRIPT%/*}"/check-ids/plugins/*.plugin.sh "${_TOOL}/check-ids/plugins"
  cp "${_SCRIPT%/*}"/check-ids/libs/*.lib.sh "${_TOOL}/check-ids/libs"
}

# Removes the copy of the checker
_teardown_tool() {
  rm -rf "$_TOOL"
}

# Creates only the zz plugin file in the copy. $@: lines to add after the _ZZ_PLUGIN lines
_write_zz_plugin() {
  printf '%s\n' "${_ZZ_PLUGIN[@]}" "$@" >"${_TOOL}/check-ids/plugins/zz-id-checker.plugin.sh"
}

# Adds a zz row to the language table of the copy. $1: ID in the plugin file name
_add_zz_row() {
  printf 'LANG_PLUGIN[zz]=%s\n' "$1" >>"${_TOOL}/check-ids/languages.sh"
}

# Adds the zz plugin and table row to the copy. $@: lines to add after the _ZZ_PLUGIN lines
_add_zz_plugin() {
  _write_zz_plugin "$@"
  _add_zz_row zz
}

# Runs the copied checker with the fixture root as cwd. $@: checker arguments
_run_tool_check() {
  cd "$_FIXTURE" && bash "${_TOOL}/check-test-ids.sh" "$@"
}

# Runs the checker with the copy directory as cwd, using a path with no directory part
_run_tool_in_own_dir() {
  export TEST_ID_CHECK_ROOT="$_FIXTURE"
  cd "$_TOOL" && bash check-test-ids.sh
}

# Creates the fixture of a run through a fake wsl.exe: fakes in .bin, a private TMPDIR, and the marker
# DECKRD_IN_WSL removed so that the run reaches the WSL re-run (the only place that removes it).
# $_ORIG_TMPDIR keeps the caller TMPDIR for _teardown_wsi_fixture
_setup_wsi_fixture() {
  _ORIG_TMPDIR="${TMPDIR-}"
  _setup_fixture
  unset DECKRD_IN_WSL DECKRD_NO_WSL
  mkdir -p "${_FIXTURE}/tmp"
  export TMPDIR="${_FIXTURE}/tmp" FAKE_DIR="$_FIXTURE"
  export FAKE_UNAME=MINGW64_NT-10.0-26300 FAKE_WSL_STATUS=0 FAKE_WSL_OUT='' FAKE_WSL_ERR=''
  _write_wsl_fakes
}

# Removes the fixture directory and restores TMPDIR
_teardown_wsi_fixture() {
  _teardown_fixture
  if [[ -n $_ORIG_TMPDIR ]]; then export TMPDIR="$_ORIG_TMPDIR"; else unset TMPDIR; fi
}

# Writes the fake uname, cygpath and wsl.exe in .bin/. The fake wsl.exe that works creates the sentinel,
# logs the elements of the call from the sentinel on to wsl.log (one per line, the sentinel as <sentinel>,
# the call ends with a -- line), prints FAKE_WSL_OUT and FAKE_WSL_ERR and exits with FAKE_WSL_STATUS
_write_wsl_fakes() {
  _write_command uname 'if [[ ${1:-} == -s ]]; then echo "$FAKE_UNAME"; else exec "$FAKE_REAL_UNAME" "$@"; fi'
  FAKE_REAL_UNAME="$(command -v uname)"
  export FAKE_REAL_UNAME
  _write_command cygpath 'case "$1" in -w) echo "WIN-W:$2" ;; -m) echo "WIN-M:$2" ;; esac'
  _write_command wsl.exe \
    'args=("$@")' \
    'for i in "${!args[@]}"; do' \
    '  if [[ ${args[i]} == -c ]]; then' \
    '    : >"${args[i + 3]#WIN-M:}"' \
    '    { printf "%s\n" "<sentinel>" "${args[@]:i + 4}"; echo --; } >>"$FAKE_DIR/wsl.log"' \
    '    break' \
    '  fi' \
    'done' \
    '[[ -z $FAKE_WSL_OUT ]] || printf "%s\n" "$FAKE_WSL_OUT"' \
    '[[ -z $FAKE_WSL_ERR ]] || printf "%s\n" "$FAKE_WSL_ERR" >&2' \
    'exit "$FAKE_WSL_STATUS"'
}

# Creates two spec files that declare the same group, so the check really fails with a duplicate ID
_write_dup_ids() {
  _write_file a.spec.sh "$_GROUP_LINE"
  _write_file b.spec.sh "$_GROUP_LINE"
}

# Replaces the fake wsl.exe with one that runs the command after -e like WSL does (the real wrapper and
# the real script, with the marker from the argv), and writes a fake wslpath that drops the WIN-M: prefix.
# It logs one -- line per call and stops with status 99 without running anything after the 3rd call,
# so a broken marker gives a failing example and never an endless recursion
_write_wsl_runner() {
  _write_command wslpath '[[ $1 == -u ]] && echo "${2#WIN-M:}"'
  _write_command wsl.exe \
    'echo -- >>"$FAKE_DIR/wsl.log"' \
    '(($(grep -c "^--$" "$FAKE_DIR/wsl.log") <= 3)) || exit 99' \
    'args=("$@")' \
    'for i in "${!args[@]}"; do' \
    '  if [[ ${args[i]} == -e ]]; then' \
    '    exec "${args[@]:i + 1}"' \
    '  fi' \
    'done' \
    'exit 98'
}

# Runs the checker with the fakes of _write_wsl_fakes first on PATH. $@: checker arguments
_run_check_wsi() {
  PATH="${_FIXTURE}/.bin:${PATH}" _run_check "$@"
}

# Prints a PATH without wsl.exe: the fixture .bin (fake uname and cygpath only) first, then every entry
# of the current PATH that holds no wsl.exe. A real wsl.exe is on PATH under Git Bash and under WSL interop
_path_without_wsl() {
  local dir path="${_FIXTURE}/.bin"
  rm -f "${_FIXTURE}/.bin/wsl.exe"
  while IFS= read -r -d: dir || [[ -n $dir ]]; do
    [[ -e ${dir}/wsl.exe ]] || path+=":${dir}"
  done <<<"${PATH}"
  printf '%s' "$path"
}

# Runs the checker with a PATH that has no wsl.exe. $@: checker arguments
_run_check_without_wsl() {
  PATH="$(_path_without_wsl)" _run_check "$@"
}

# Runs the checker with the marker DECKRD_IN_WSL set (no WSL re-run) on the same PATH. $@: checker arguments
_run_check_with_marker() {
  DECKRD_IN_WSL=1 PATH="$(_path_without_wsl)" _run_check "$@"
}

# Prints what command -v wsl.exe finds on the PATH of _path_without_wsl (nothing when none)
_wsl_found_without_wsl() {
  PATH="$(_path_without_wsl)" command -v wsl.exe || true
}

# Prints the number of wsl.exe calls that the fake recorded (0 when it was never called)
_wsl_calls() {
  [[ -f ${_FIXTURE}/wsl.log ]] || { echo 0 && return 0; }
  grep -c '^--$' "${_FIXTURE}/wsl.log"
}

# Prints the script path and the script arguments of the first recorded call. The elements are
# <sentinel>, the script, N, the N commands, the arguments, and the closing --
_wsl_script_and_args() {
  local -a argv
  mapfile -t argv <"${_FIXTURE}/wsl.log"
  printf '%s\n' "${argv[1]}" "${argv[@]:$((3 + argv[2])):$((${#argv[@]} - 4 - argv[2]))}"
}

# Prints the number N and the N commands of the first recorded call, one per line
_wsl_commands() {
  local -a argv
  mapfile -t argv <"${_FIXTURE}/wsl.log"
  printf '%s\n' "${argv[@]:2:$((1 + argv[2]))}"
}

# --- Tests ---

# Command line of check-test-ids.sh: usage, language selection, argument rejection
Describe 'T-RUN-CLI: check-test-ids.sh command line'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'When: normal cases'
    Describe 'usage'
      Parameters
        '01' -h
        '02' --help
      End

      It "Then: [Normal] T-RUN-CLI-01-$1: $2 prints the usage"
        When run command bash "$_SCRIPT" "$2"
        The status should be success
        The output should equal "$_USAGE_LINE"
      End
    End

    Describe 'selected languages'
      BeforeEach '_write_sh_and_ts'

      # Branch number, description, expected output, checker arguments
      Parameters
        '01' 'checks only sh without --lang' "$_ONE_EACH"
        '02' 'counts a language repeated in --lang= once' "$_ONE_EACH" --lang=sh,sh
        '03' 'reads only the files of the selected language' "$_ONE_EACH" --lang=ts
      End

      It "Then: [Normal] T-RUN-CLI-02-$1: $2"
        When run _run_check "${@:4}"
        The status should be success
        The output should equal "$3"
      End
    End
  End

  Describe 'When: error cases'
    BeforeEach '_write_unchecked_spec'

    # Branch number, description, expected error output, checker arguments. The empty language name error ends with a space
    Parameters
      '01' 'an unknown option' 'Error: Unknown option: --scopes' --scopes
      '02' 'an extra argument' 'Error: Unexpected argument: extra' extra
      '03' 'an unknown language' 'Error: Unknown language: zz' --lang zz
      '04' 'the empty language after a trailing comma' 'Error: Unknown language: ' --lang sh,
      '05' 'the empty language before a leading comma' 'Error: Unknown language: ' --lang ,sh
      '06' 'a language with surrounding blanks' 'Error: Unknown language:  sh ' --lang ' sh '
      '07' 'an empty --lang value' 'Error: --lang requires a value' --lang ''
      '08' 'an empty --lang= value' 'Error: --lang requires a value' --lang=
      '09' '--lang without a value' 'Error: --lang requires a value' --lang
    End

    It "Then: [Error] T-RUN-CLI-03-$1: rejects $2 and runs no check"
      When run _run_check "${@:4}"
      The status should equal 1
      The output should equal ''
      The stderr should equal "$3"
    End
  End
End

# Detection of sh declaration lines and error reporting in check-test-ids.sh. Details of declaration reading and counting are verified in the
# declaration.lib.sh spec, and details of ID detection and the membership and duplicate checks in the
# test-id.lib.sh spec
Describe 'T-RUN-DCL: check-test-ids.sh declarations'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'When: normal cases'
    Describe 'a group line and a case line'
      # Branch number, description, group declaration line, case declaration line
      Parameters
        '01' 'tabs and spaces mixed before a keyword' $' \t '"$_GROUP_LINE" $'\t  \t'"$_CASE_LINE"
        '03' 'a tab before a title' "$_GROUP_LINE" $'It\t\'T-ABC-AA-01: x\''
      End

      It "Then: [Normal] T-RUN-DCL-01-$1: reads $2"
        _write_spec "$3" "$4"
        When run _run_check
        The status should be success
        The output should equal "$_ONE_EACH"
      End
    End

    Describe 'a line between a group and its case'
      # Branch number, description, line placed between the group and case declarations. Not counted, and does not change the preceding group
      Parameters
        '04' 'a derived keyword' "xIt 'T-ABC-AA-01: x'"
        '05' 'a keyword that a quote follows directly' "It'T-ABC-AA-01: x'"
        '06' 'a keyword that = follows' 'It=1'
      End

      It "Then: [Normal] T-RUN-DCL-02-$1: adds nothing for $2"
        _write_spec "$_GROUP_LINE" "$3" "$_CASE_LINE"
        When run _run_check
        The status should be success
        The output should equal "$_ONE_EACH"
      End
    End
  End

  Describe 'When: error cases'
    Describe 'a case declaration without a case ID'
      # Branch number, description, lines after the group declaration (a wrapped line is 2 lines)
      Parameters
        '02' 'a wrapped declaration' $'It \\\n  \'T-ABC-AA-01: x\''
        '04' 'a keyword that the line end follows' 'It'
        '05' 'a keyword that a CRLF line end follows' $'It\r'
      End

      It "Then: [Error] T-RUN-DCL-04-$1: reports $2"
        _write_spec "$_GROUP_LINE" "$3"
        When run _run_check
        The status should equal 1
        The output should equal ''
        The stderr should equal "$_NO_CASE_ERROR"
      End
    End

    It 'Then: [Error] T-RUN-DCL-05-04: reports a heredoc body line read as a declaration'
      _write_spec "$_GROUP_LINE" "cat <<'EOF'" "It 'sample'" 'EOF'
      When run _run_check
      The status should equal 1
      The output should equal ''
      The stderr should equal 'Error: a.spec.sh:3: no case ID'
    End

    It 'Then: [Error] T-RUN-DCL-06-01: reports a group ID not carried over to the next file'
      _write_spec "$_GROUP_LINE"
      _write_file sub/b.spec.sh "$_CASE_LINE"
      When run _run_check
      The status should equal 1
      The output should equal ''
      The stderr should equal 'Error: sub/b.spec.sh:1: case ID outside the group: T-ABC-AA-01'
    End
  End
End

# File names and line reading per language plugin of check-test-ids.sh
Describe 'T-RUN-LNG: check-test-ids.sh languages'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'When: normal cases'
    Describe 'file names and keywords'
      # Branch number, language, file name, group declaration line, case declaration line
      Parameters
        '01' sh a.spec.sh "Context 'T-ABC-AA: x'" "Example 'T-ABC-AA-01: x'"
        '02' sh a.spec.sh "ExampleGroup 'T-ABC-AA: x'" "Specify 'T-ABC-AA-01: x'"
        '03' ts a.spec.tsx "$_TS_GROUP_LINE" "test('T-ABC-AA-01: x', f)"
        '04' js a.spec.jsx "$_TS_GROUP_LINE" "test('T-ABC-AA-01: x', f)"
        '05' js a.spec.mjs "$_TS_GROUP_LINE" "$_TS_CASE_LINE"
        '06' js a.spec.cjs "$_TS_GROUP_LINE" "$_TS_CASE_LINE"
        '07' dart a.spec.dart "$_DART_GROUP_LINE" "  test('T-ABC-AA-01: x', f);"
        '08' dart a.spec.dart "$_DART_GROUP_LINE" "testWidgets('T-ABC-AA-01: x', f);"
        '09' ts a.test.ts "$_TS_GROUP_LINE" "$_TS_CASE_LINE"
      End

      It "Then: [Normal] T-RUN-LNG-01-$1: counts a $2 group and case in $3"
        _write_file "$3" "$4" "$5"
        When run _run_check --lang "$2"
        The status should be success
        The output should equal "$_ONE_EACH"
      End
    End

    Describe 'go ID forms'
      # Branch number, description, expected output, t.Run line after the group declaration. Groups and cases are told apart by the ID form
      Parameters
        '01' 'a table-driven ID as a case' "$_ONE_EACH" $'\tt.Run("T-ABC-AA-03-"+tc.name, f)'
        '02' 'an ID that is not a case ID as a group' 'OK: 1 files, 2 group IDs, 0 case IDs' $'\tt.Run("T-ABC-AA-5: x", f)'
      End

      It "Then: [Normal] T-RUN-LNG-02-$1: counts $2"
        _write_lang_spec go "$4"
        When run _run_check --lang go
        The status should be success
        The output should equal "$3"
      End
    End

    Describe 'lines that are not declarations'
      # Branch number, language, description, case declaration line, line not read
      Parameters
        '01' ts 'the derived keyword fit(' "$_TS_CASE_LINE" "fit('T-ABC-AA-01: x', f)"
        '02' ts 'the modified call it.skip(' "$_TS_CASE_LINE" "it.skip('T-ABC-AA-02: x', f)"
        '03' ts 'a call that does not start its line' "$_TS_CASE_LINE" "await it('T-ABC-AA-02: x', f)"
        '04' ts 'a keyword that the line end follows' "$_TS_CASE_LINE" 'it'
        '05' go 'a word that differs from t.Run at the dot' "$_GO_CASE_LINE" $'\ttXRun(name, f)'
      End

      It "Then: [Normal] T-RUN-LNG-03-$1: does not read $3"
        _write_lang_spec "$2" "$4" "$5"
        When run _run_check --lang "$2"
        The status should be success
        The output should equal "$_ONE_EACH"
      End
    End

    # When a language is added to the table, add its file here
    It 'Then: [Normal] T-RUN-LNG-06: counts every language of the shipped table loaded together'
      _write_one_each
      _write_file b.spec.ts "describe('T-ABC-BB: x', f)" "it('T-ABC-BB-01: x', f)"
      _write_file c.spec.js "describe('T-ABC-CC: x', f)" "it('T-ABC-CC-01: x', f)"
      _write_file d.spec.dart "group('T-ABC-DD: x', () {" "test('T-ABC-DD-01: x', f);"
      _write_file e_test.go 't.Run("T-ABC-EE: x", f)' $'\tt.Run("T-ABC-EE-01: x", f)'
      When run _run_check --lang "$(_shipped_languages)"
      The status should be success
      The output should equal 'OK: 5 files, 5 group IDs, 5 case IDs'
    End
  End

  Describe 'When: error cases'
    Describe 'a case declaration without a case ID'
      # Branch number, language, description, line after the group declaration, expected error output
      Parameters
        '01' ts 'a variable title' 'it(title, f)' 'Error: a.spec.ts:2: no case ID'
        '02' ts 'a space before the quote' "it( 'T-ABC-AA-01: x', f)" 'Error: a.spec.ts:2: no case ID'
        '03' go 'a title without an ID' $'\tt.Run("sample", f)' 'Error: a_test.go:2: no case ID'
        '04' go 'a call without a title literal' $'\tt.Run(name, f)' 'Error: a_test.go:2: no case ID'
        '06' dart 'a variable title' 'test(title, f);' 'Error: a.spec.dart:2: no case ID'
      End

      It "Then: [Error] T-RUN-LNG-04-$1: reports $2 $3"
        _write_lang_spec "$2" "$4"
        When run _run_check --lang "$2"
        The status should equal 1
        The output should equal ''
        The stderr should equal "$5"
      End
    End

    Describe 'other file names'
      # Branch number, language, file name not enumerated
      Parameters
        '01' sh a.sh
        '02' ts a.test.js
        '03' js a.test.ts
        '04' dart a_test.dart
        '05' go a.go
        '06' sh a.test.sh
      End

      It "Then: [Error] T-RUN-LNG-05-$1: does not list $3 for $2"
        _write_file "$3" 'x'
        When run _run_check --lang "$2"
        The status should equal 1
        The output should equal ''
        The stderr should equal "Error: $2: no test file"
      End
    End

    It 'Then: [Error] T-RUN-LNG-08: reports an ID duplicated between a *.spec.ts and a *.test.ts file'
      _write_file a.spec.ts "$_TS_GROUP_LINE"
      _write_file b.test.ts "$_TS_GROUP_LINE"
      When run _run_check --lang ts
      The status should equal 1
      The output should equal ''
      The stderr should equal 'Error: b.test.ts:1: duplicate ID: T-ABC-AA'
    End
  End
End

# Scan root of check-test-ids.sh and files not enumerated
Describe 'T-RUN-LST: check-test-ids.sh file listing and scan root'
  BeforeEach '_setup_fixture' '_write_one_each'
  AfterEach '_teardown_fixture'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-RUN-LST-01: TEST_ID_CHECK_ROOT overrides the scan root'
      mkdir "${_FIXTURE}/empty"
      export TEST_ID_CHECK_ROOT="$_FIXTURE"
      When run _run_check_in "${_FIXTURE}/empty"
      The status should be success
      The output should equal "$_ONE_EACH"
    End

    It 'Then: [Normal] T-RUN-LST-02: scans the toplevel inside a git repository'
      git init -q "$_FIXTURE"
      mkdir "${_FIXTURE}/sub"
      When run _run_check_in_git_sub
      The status should be success
      The output should equal "$_ONE_EACH"
    End

    It 'Then: [Normal] T-RUN-LST-06: scans the current directory outside git, whatever the locale'
      _write_file sub/b.spec.sh "$_GROUP_LINE" "$_CASE_LINE"
      When run _run_check_outside_git
      The status should be success
      The output should equal "$_ONE_EACH"
      The stderr should equal ''
    End

    It 'Then: [Normal] T-RUN-LST-07: treats an empty TEST_ID_CHECK_ROOT as unset'
      export TEST_ID_CHECK_ROOT=''
      When run _run_check
      The status should be success
      The output should equal "$_ONE_EACH"
    End

    It 'Then: [Normal] T-RUN-LST-08: reads a file whose path has leading and inner spaces'
      _write_file 'a dir/ b c.spec.sh' "Describe 'T-ABC-BB: x'" "It 'T-ABC-BB-01: x'"
      When run _run_check
      The status should be success
      The output should equal 'OK: 2 files, 2 group IDs, 2 case IDs'
    End

    It 'Then: [Normal] T-RUN-LST-09: scans a relative TEST_ID_CHECK_ROOT from the cwd even with CDPATH exported'
      _write_file sub/b.spec.sh "$_GROUP_LINE" "$_CASE_LINE"
      _write_pairs decoy/sub/c.spec.sh "Describe 'T-ABC-CC: x'" decoy/sub/d.spec.sh "Describe 'T-ABC-DD: x'"
      export TEST_ID_CHECK_ROOT=sub CDPATH="${_FIXTURE}/decoy"
      When run _run_check
      The status should be success
      The output should equal "$_ONE_EACH"
      The stderr should equal ''
    End
  End

  Describe 'When: error cases'
    Describe 'a git failure'
      # The file in sub passes the check, so scanning sub succeeds
      BeforeEach '_write_file sub/a.spec.sh "$_GROUP_LINE" "$_CASE_LINE"'

      # Branch number, description, git stderr, its first line
      Parameters
        '01' 'dubious ownership, with its first line only' "${_DUBIOUS}"$'\nTo add an exception, call:' "$_DUBIOUS"
        '02' 'a broken repository' "$_BROKEN_REPO" "$_BROKEN_REPO"
      End

      It "Then: [Error] T-RUN-LST-05-$1: runs no check and reports $2"
        When run _run_check_with_failing_git "$3"
        The status should equal 1
        The output should equal ''
        The stderr should equal "Error: cannot find the git toplevel: $4"
      End
    End
  End

  Describe 'When: edge cases'
    # The files excluded from the list declare the same case ID. Reading them would cause a duplicate error
    Describe 'with rg'
      BeforeEach '_isolate_ignore_config'

      # Branch number, description, file excluded from the list
      Parameters
        '01' 'a hidden directory' .hidden/b.spec.sh
        '02' 'an ignored file' ignored/b.spec.sh
        '03' 'node_modules without an ignore rule' node_modules/p/b.spec.sh
      End

      It "Then: [Edge] T-RUN-LST-03-$1: does not read $2 with rg"
        Skip if 'rg is not installed' _rg_missing
        _write_file .ignore 'ignored/'
        _write_file "$3" "$_CASE_LINE"
        When run _run_check
        The status should be success
        The output should equal "$_ONE_EACH"
      End
    End

    Describe 'with find'
      # Branch number, description, file excluded from the list
      Parameters
        '01' 'a hidden directory' .hidden/b.spec.sh
        '02' 'node_modules' node_modules/p/b.spec.sh
      End

      It "Then: [Edge] T-RUN-LST-04-$1: does not read $2 without rg and git"
        _write_file "$3" "$_CASE_LINE"
        When run _run_check_with_find
        The status should be success
        The output should equal "$_ONE_EACH"
      End
    End
  End
End

# check-test-ids.sh: zero test files and zero group IDs per language, and listing and reading failures
Describe 'T-RUN-FLR: check-test-ids.sh failures of a language and a file'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-RUN-FLR-01: accepts a group ID only in another file of the language'
      _write_spec "Describe 'When: x'"
      _write_file b.spec.sh "$_GROUP_LINE"
      When run _run_check
      The status should be success
      The output should equal 'OK: 2 files, 1 group IDs, 0 case IDs'
    End
  End

  Describe 'When: error cases'
    Describe 'the checked languages'
      # Branch number, description, language, expected error output, pairs of file path and content
      Parameters
        '01' 'a second language with no test file' ts,js 'Error: js: no test file' a.spec.ts "$_TS_GROUP_LINE"
        '02' 'a second language with no group ID' ts,js 'Error: js: no group ID' a.spec.ts "$_TS_GROUP_LINE" b.spec.js "describe('When: x', f)"
        '03' 'an ID declared in two languages' ts,js 'Error: b.spec.js:1: duplicate ID: T-ABC-AA' a.spec.ts "$_TS_GROUP_LINE" b.spec.js "$_TS_GROUP_LINE"
      End

      It "Then: [Error] T-RUN-FLR-02-$1: reports $2"
        _write_pairs "${@:5}"
        When run _run_check --lang "$3"
        The status should equal 1
        The output should equal ''
        The stderr should equal "$4"
      End
    End

    It 'Then: [Error] T-RUN-FLR-03: reports a failed listing of every language, not as no test file'
      export TEST_ID_CHECK_ROOT="${_FIXTURE}/missing"
      When run _run_check --lang sh,ts
      The status should equal 1
      The output should equal ''
      The stderr should include "Error: sh: cannot list the test files under ${_FIXTURE}/missing"
      The stderr should include "Error: ts: cannot list the test files under ${_FIXTURE}/missing"
      The stderr should not include 'no test file'
    End

    It 'Then: [Error] T-RUN-FLR-04: reports an unreadable file and checks the next one'
      _write_file b.spec.sh "$_GROUP_LINE" "It 'sample'"
      _write_command rg "printf '%s\n' a-gone.spec.sh b.spec.sh"
      When run _run_check_with_fakes
      The status should equal 1
      The output should equal ''
      The stderr should include 'Error: a-gone.spec.sh: cannot read'
      The stderr should include 'Error: b.spec.sh:2: no case ID'
    End
  End
End

# Selection and loading of language plugins in check-test-ids.sh. Verified by adding plugins to a copy of the checker
Describe 'T-RUN-PLG: check-test-ids.sh language plugins'
  BeforeEach '_setup_fixture' '_setup_tool'
  AfterEach '_teardown_fixture' '_teardown_tool'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-RUN-PLG-01: selects an added plugin whose keyword pattern has parentheses'
      _add_zz_plugin '_ZZ_CASE_PATTERN="^(It(em)?) +${_QUOTE}(.*)"'
      _write_file a.spec.zz "$_GROUP_LINE" "Item 'T-ABC-AA-01: x'"
      When run _run_tool_check --lang zz
      The status should be success
      The output should equal "$_ONE_EACH"
    End

    It 'Then: [Normal] T-RUN-PLG-02: finds its files when run without a directory part'
      _write_one_each
      When run _run_tool_in_own_dir
      The status should be success
      The output should equal "$_ONE_EACH"
    End
  End

  Describe 'When: error cases'
    Describe 'a broken plugin'
      BeforeEach '_write_unchecked_spec'

      # Branch number, description, lines to add to the plugin, expected error output
      Parameters
        '01' 'fails to load' 'return 1' 'Error: zz: cannot load the plugin'
        '02' 'leaves LANG_FILES empty' "LANG_FILES[zz]=''" 'Error: zz: empty value: LANG_FILES'
        '03' 'does not set LANG_HANDLER' "unset 'LANG_HANDLER[zz]'" 'Error: zz: empty value: LANG_HANDLER'
        '04' 'registers an undefined handler' 'LANG_HANDLER[zz]=zz_undefined' 'Error: zz: empty value: LANG_HANDLER'
      End

      It "Then: [Error] T-RUN-PLG-03-$1: runs no check when a plugin $2"
        _add_zz_plugin "$3"
        When run _run_tool_check --lang sh,zz
        The status should equal 1
        The output should equal ''
        The stderr should equal "$4"
      End
    End

    Describe 'a name without a table row'
      BeforeEach '_write_zz_plugin'

      # Branch number, description, language name
      Parameters
        '03' 'the all-elements subscript' '@'
        '04' 'a plugin file without a table row' zz
      End

      It "Then: [Error] T-RUN-PLG-04-$1: does not select $2"
        When run _run_tool_check --lang "$3"
        The status should equal 1
        The output should equal ''
        The stderr should equal "Error: Unknown language: $3"
      End
    End
  End

  Describe 'When: edge cases'
    BeforeEach '_write_one_each'

    It 'Then: [Edge] T-RUN-PLG-05: does not source a file of the checked repository'
      _write_file check-ids/languages.sh 'exit 9'
      _write_file check-ids/plugins/sh-id-checker.plugin.sh 'exit 9'
      When run _run_tool_check
      The status should be success
      The output should equal "$_ONE_EACH"
    End

    It 'Then: [Edge] T-RUN-PLG-06: does not load a plugin of a language that is not selected'
      _add_zz_plugin 'echo LOADED >&2' 'return 1'
      When run _run_tool_check --lang sh
      The status should be success
      The output should equal "$_ONE_EACH"
      The stderr should equal ''
    End
  End
End

# check-test-ids.sh runs itself inside WSL on a Windows host (fake uname, cygpath and wsl.exe, no real WSL)
Describe 'T-RUN-WSI: check-test-ids.sh runs in WSL on Windows'
  BeforeEach '_setup_wsi_fixture'
  AfterEach '_teardown_wsi_fixture'

  Describe 'Given: a Windows uname and a working wsl.exe'
    Describe 'When: check-test-ids.sh --lang sh,dart is run'
      It 'Then: [Normal] T-RUN-WSI-01: calls wsl.exe once with its own arguments and returns its status and output'
        FAKE_WSL_STATUS=2
        FAKE_WSL_OUT='OK: 3 files, 4 group IDs, 5 case IDs'
        When run _run_check_wsi --lang sh,dart
        The status should equal 2
        The output should equal 'OK: 3 files, 4 group IDs, 5 case IDs'
        The result of function _wsl_calls should equal 1
        The result of function _wsl_script_and_args should equal "$(printf '%s\n' "WIN-M:${_SCRIPT}" --lang sh,dart)"
      End
    End

    Describe 'When: the commands that the script needs are passed'
      It 'Then: [Normal] T-RUN-WSI-02: asks for bash, git, sort and sed in this order'
        When run _run_check_wsi
        The status should be success
        The result of function _wsl_commands should equal "$(printf '%s\n' 4 bash git sort sed)"
      End
    End
  End

  Describe 'Given: a Windows uname and no wsl.exe on PATH'
    BeforeEach '_write_one_each'

    Describe 'When: check-test-ids.sh is run'
      It 'Then: [Normal] T-RUN-WSI-03: runs the check in the current shell with one notice on stderr'
        When run _run_check_without_wsl
        The status should equal "$(_run_check_with_marker >/dev/null 2>&1; echo $?)"
        The output should equal "$(_run_check_with_marker 2>/dev/null)"
        The stderr should equal '[progress] wsl: WSL is unavailable (wsl.exe not found on PATH), running in the current shell'
        The result of function _wsl_found_without_wsl should equal ''
        The result of function _wsl_calls should equal 0
      End
    End
  End

  Describe 'Given: a Windows uname, a working wsl.exe and DECKRD_NO_WSL=1'
    BeforeEach '_write_one_each'

    Describe 'When: check-test-ids.sh is run'
      It 'Then: [Normal] T-RUN-WSI-04: runs in the current shell, never calls wsl.exe and prints no notice'
        export DECKRD_NO_WSL=1
        When run _run_check_wsi
        The status should equal "$(_run_check_with_marker >/dev/null 2>&1; echo $?)"
        The output should equal "$(_run_check_with_marker 2>/dev/null)"
        The stderr should equal ''
        The result of function _wsl_calls should equal 0
      End
    End
  End

  Describe 'Given: a Windows uname, a working wsl.exe and DECKRD_IN_WSL set'
    BeforeEach '_write_one_each'

    Describe 'When: check-test-ids.sh is run'
      It 'Then: [Normal] T-RUN-WSI-05: does not try WSL again and runs in the current shell without a notice'
        export DECKRD_IN_WSL=1
        When run _run_check_wsi
        The status should be success
        The output should equal "$_ONE_EACH"
        The stderr should equal ''
        The result of function _wsl_calls should equal 0
      End
    End
  End

  Describe 'Given: a Windows uname, a wsl.exe that exits 1 after the check started and a real problem in the fixture'
    BeforeEach '_write_dup_ids'

    Describe 'When: check-test-ids.sh is run'
      It 'Then: [Error] T-RUN-WSI-06: returns status 1 without a re-run in the current shell and without a notice'
        FAKE_WSL_STATUS=1
        When run _run_check_wsi
        The status should equal 1
        The output should equal ''
        The stderr should equal ''
        The result of function _wsl_calls should equal 1
      End
    End
  End

  Describe 'Given: a Windows uname and a wsl.exe that runs the check like WSL'
    BeforeEach '_write_one_each' '_write_wsl_runner'

    Describe 'When: check-test-ids.sh is run'
      It 'Then: [Normal] T-RUN-WSI-07: the run inside WSL does not call WSL again and returns 0 with its output'
        When run _run_check_wsi
        The status should be success
        The output should equal "$_ONE_EACH"
        The stderr should equal ''
        The result of function _wsl_calls should equal 1
      End
    End
  End

  Describe 'Given: a Windows uname, a wsl.exe that runs the check like WSL and a real problem in the fixture'
    BeforeEach '_write_dup_ids' '_write_wsl_runner'

    Describe 'When: check-test-ids.sh is run'
      It 'Then: [Error] T-RUN-WSI-08: passes the exit code 1 and the error of the run inside WSL through once'
        When run _run_check_wsi
        The status should equal 1
        The output should equal ''
        The stderr should equal 'Error: b.spec.sh:1: duplicate ID: T-ABC-AA'
        The result of function _wsl_calls should equal 1
      End
    End
  End
End
