#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/glob.lib.unit.spec.sh
# @(#) : ShellSpec tests for glob.lib.sh
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1091

# --- Test base ---

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- Target under test ---

. "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/glob.lib.sh"

# --- Internal helpers ---

# Constants

# _GLT_RECURSIVE_GLOB - glob that matches everything below with `**`. Used in cases of matching and not matching across levels
_GLT_RECURSIVE_GLOB='runners/**'

# _GLT_SHALLOW_GLOB - glob that matches only one level with `*`. Used in cases checking that `/` is not crossed
_GLT_SHALLOW_GLOB='scripts/*.sh'

# _GLT_SUFFIX_GLOB - glob that limits the extension. Used in cases of the end anchor and the cache
_GLT_SUFFIX_GLOB='runners/*.sh'

# Functions

# _glpm_matches_only_itself <text> - succeed when <text> matches itself as a glob and a longer path does not
#   Rejects an implementation that reads a character of <text> as an ERE operator and so matches too much
_glpm_matches_only_itself() {
  path_matches_glob "$1" "$1" && ! path_matches_glob "x$1" "$1"
}

# _glpm_run_errexit_empty_glob - call path_matches_glob '' '' in a `set -e` subshell and
#   print 'continued' if the caller can continue
_glpm_run_errexit_empty_glob() {
  (
    set -e
    path_matches_glob '' ''
    echo 'continued'
  )
}

# _glpm_preload_cache - put an ERE under the glob "x" that the glob itself would not produce
_glpm_preload_cache() {
  _GLOB_REGEX_CACHE=([x]='^y$')
}

# _flls_setup - create an empty scan root for each example
_flls_setup() {
  _FLLS_ROOT="$(make_spec_tmpdir)"
}

_flls_teardown() {
  # If an example cd's into the root, Windows cannot delete the root
  cd "$SHELLSPEC_PROJECT_ROOT" || return 1
  [[ -n ${_FLLS_ROOT:-} && -d $_FLLS_ROOT ]] && rm -rf "$_FLLS_ROOT"
  unset _FLLS_ROOT
}

# _flls_add <path>... - put empty files under the root
_flls_add() {
  local path
  for path in "$@"; do
    mkdir -p "$(dirname "${_FLLS_ROOT}/${path}")"
    : > "${_FLLS_ROOT}/${path}"
  done
}

# _flls_decoy_fixture - enter cwd/ that holds tree/real.spec.sh; decoyparent/ holds a same-named tree/decoy.spec.sh
_flls_decoy_fixture() {
  _flls_add 'cwd/tree/real.spec.sh' 'decoyparent/tree/decoy.spec.sh'
  cd "${_FLLS_ROOT}/cwd" || return 1
}

# _flls_with_cdpath <CDPATH> <file_list_by_globs args>... - call with CDPATH exported, in a subshell so the spec's shell keeps its own
_flls_with_cdpath() {
  (
    export CDPATH="$1"
    shift
    file_list_by_globs "$@"
  )
}

# _flls_caller_state <exported|plain> - set CDPATH to the decoy parent in this shell (exported or as a plain variable),
#   call file_list_by_globs, and print the CDPATH value, its export flag and pwd as the caller sees them afterwards
_flls_caller_state() {
  unset CDPATH
  if [[ $1 == exported ]]; then
    export CDPATH="${_FLLS_ROOT}/decoyparent"
  else
    CDPATH="${_FLLS_ROOT}/decoyparent"
  fi
  file_list_by_globs tree '*.spec.sh' > /dev/null || return
  local flag=no
  [[ "$(declare -p CDPATH)" == 'declare -x'* ]] && flag=yes
  echo "CDPATH=${CDPATH} exported=${flag} pwd=${PWD}"
}

# _flls_sorted <glob>... - output order is undefined, so sort before comparing
_flls_sorted() {
  file_list_by_globs "$_FLLS_ROOT" "$@" | sort
}

# _flls_hide_rg - make `command -v rg` fail to trigger the switch to find.
#   Also make rg itself fail so an implementation that calls rg without switching does not pass
_flls_hide_rg() {
  command() {
    [[ "$1" == '-v' && "$2" == 'rg' ]] && return 1
    builtin command "$@"
  }
  rg() { return 127; }
}
_flls_restore_rg() { unset -f command rg; }

# _flls_rg_missing - succeeds when rg is missing. Used to decide Skip for examples that take the real rg path
_flls_rg_missing() { ! command -v rg > /dev/null 2>&1; }

# _flls_fail_rg - make rg a stub that prints part of the output and then exits with code 2 (enumeration failure)
_flls_fail_rg() {
  rg() {
    echo 'partial.spec.sh'
    echo 'rg: stub failure' >&2
    return 2
  }
}

# _flls_fail_find - hide rg and make find a stub that prints part of the output and then fails
_flls_fail_find() {
  _flls_hide_rg
  find() {
    echo './partial.spec.sh'
    echo 'find: stub failure' >&2
    return 1
  }
}
_flls_restore_find() {
  _flls_restore_rg
  unset -f find
}

# _flls_run_errexit <-o|+o> - call with a non-empty glob in a `set -e` shell and
#   print 'continued' if the caller can continue. $1 enables or disables pipefail
_flls_run_errexit() {
  (
    set -e "$1" pipefail
    file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
    echo 'continued'
  )
}

# _flls_options_after_failure - compare shell options before and after a failing enumeration and
#   print 'unchanged' if they do not change, 'changed' otherwise
_flls_options_after_failure() {
  local before after
  before="$(set +o && shopt -p || :)"
  file_list_by_globs "${_FLLS_ROOT}/absent" '*.spec.sh' || :
  after="$(set +o && shopt -p || :)"
  if [[ $before == "$after" ]]; then
    echo 'unchanged'
  else
    echo 'changed'
  fi
}

# --- Tests ---

#
# Convert a glob to an ERE anchored at the start and the end
#
Describe 'T-LIB-GLRE: glob_to_regex()'
  Describe 'When: normal cases'
    It "Then: [Normal] T-LIB-GLRE-01: a single * becomes an ERE that does not cross /"
      When call glob_to_regex "$_GLT_SHALLOW_GLOB"
      The status should be success
      The output should equal '^scripts/[^/]*[.]sh$'
    End

    It "Then: [Normal] T-LIB-GLRE-02: ** becomes an ERE that matches any string"
      When call glob_to_regex "$_GLT_RECURSIVE_GLOB"
      The status should be success
      The output should equal '^runners/.*$'
    End
  End

  Describe 'When: edge cases'
    It "Then: [Edge] T-LIB-GLRE-03: an empty glob becomes ^$"
      When call glob_to_regex ''
      The status should be success
      The output should equal '^$'
    End
  End

  Describe 'When: edge cases (surrounding whitespace)'
    It "Then: [Edge] T-LIB-GLRE-04: whitespace around the glob is kept in the ERE"
      When call glob_to_regex ' a '
      The output should equal '^ a $'
    End
  End
End

#
# Return by exit code whether a path matches a glob, and cache the conversion result
#
Describe 'T-LIB-GLPM: path_matches_glob()'
  Describe 'When: normal cases'
    It "Then: [Normal] T-LIB-GLPM-01-01: ** matches a deeply nested path"
      When call path_matches_glob 'runners/__tests__/unit/a.spec.sh' "$_GLT_RECURSIVE_GLOB"
      The status should be success
    End

    It "Then: [Normal] T-LIB-GLPM-01-02: ** matches a path directly below"
      When call path_matches_glob 'runners/a.spec.sh' "$_GLT_RECURSIVE_GLOB"
      The status should be success
    End

    It "Then: [Normal] T-LIB-GLPM-01-03: * matches a path at the same level"
      When call path_matches_glob 'scripts/a.sh' "$_GLT_SHALLOW_GLOB"
      The status should be success
    End

    # Column 1 is the test case ID branch, column 2 the glob, column 3 the character under test.
    # Each glob must match itself and nothing longer (see _glpm_matches_only_itself)
    Describe 'an ERE operator in the glob matches itself'
      Parameters
        '01' 'a+b'    '+'
        '02' 'a?b'    '?'
        '03' 'a(b)c'  '( and )'
        '04' 'a{2}b'  '{ and }'
        '05' 'a|b'    '|'
        '06' 'a^b'    '^'
        '07' 'a$b'    '$'
        '08' 'a[b]c'  '[ and ]'
        '09' 'a\b'    '\'
      End

      It "Then: [Normal] T-LIB-GLPM-08-${1}: ${3} matches itself"
        When call _glpm_matches_only_itself "$2"
        The status should be success
        The stderr should equal ""
      End
    End
  End

  Describe 'When: error cases'
    It "Then: [Error] T-LIB-GLPM-03: an empty path does not match"
      When call path_matches_glob '' "$_GLT_RECURSIVE_GLOB"
      The status should be failure
    End

    It "Then: [Error] T-LIB-GLPM-02-01: * does not match across /"
      When call path_matches_glob 'scripts/libs/a.sh' "$_GLT_SHALLOW_GLOB"
      The status should be failure
    End

    It "Then: [Error] T-LIB-GLPM-02-02: does not match from the middle of a path"
      When call path_matches_glob 'other/runners/a.spec.sh' "$_GLT_RECURSIVE_GLOB"
      The status should be failure
    End

    # Column 1 is the test case ID branch, column 2 the path, column 3 the glob, column 4 what the glob must not mean
    Describe 'an ERE operator in the glob is not read as an operator'
      Parameters
        '01' 'aab' 'a+b'    '+ is not a quantifier'
        '02' 'ab'  'a?b'    '? is not optional'
        '03' 'abd' 'a[bc]d' '[bc] is not a character class'
        '04' 'a'   'a|b'    '| is not an alternation'
      End

      It "Then: [Error] T-LIB-GLPM-09-${1}: ${4}"
        When call path_matches_glob "$2" "$3"
        The status should be failure
        The stderr should equal ""
      End
    End
  End

  Describe 'When: edge cases'
    It "Then: [Edge] T-LIB-GLPM-05-01: a path with extra trailing characters does not match"
      When call path_matches_glob 'runners/a.sh.bak' "$_GLT_SUFFIX_GLOB"
      The status should be failure
    End

    It "Then: [Edge] T-LIB-GLPM-05-02: does not match a directory name by prefix"
      When call path_matches_glob 'runnersX/a.spec.sh' "$_GLT_RECURSIVE_GLOB"
      The status should be failure
    End

    It "Then: [Edge] T-LIB-GLPM-05-03: . does not match any single character"
      When call path_matches_glob 'runners/aXsh' 'runners/a.sh'
      The status should be failure
    End

    # When call runs in the current shell, so the cache filled by the call can be read right after
    It "Then: [Edge] T-LIB-GLPM-04: leaves the converted ERE in the cache of the current shell"
      BeforeCall '_GLOB_REGEX_CACHE=()'
      When call path_matches_glob 'runners/a.sh' "$_GLT_SUFFIX_GLOB"
      The status should be success
      The value "${_GLOB_REGEX_CACHE[$_GLT_SUFFIX_GLOB]:-}" should equal '^runners/[^/]*[.]sh$'
    End

    # Column 1 is the test case ID branch, column 2 the path, column 3 the glob, column 4 the expected status,
    # column 5 the behavior
    Describe 'wildcards and anchoring beside a literal operator'
      Parameters
        '01' 'src/a+b.sh'   'src/a+*.sh' 0 '* beside a literal matches within a segment'
        '02' 'src/a+b/c.sh' 'src/a+*.sh' 1 '* beside a literal does not cross /'
        '03' 'src/a+b/c.sh' 'src/a+**'   0 '** beside a literal crosses /'
      End

      It "Then: [Edge] T-LIB-GLPM-10-${1}: ${5}"
        When call path_matches_glob "$2" "$3"
        The status should equal "$4"
        The stderr should equal ""
      End
    End

    # Same columns. A glob that is an invalid ERE when unescaped must not print an ERE error
    Describe 'an operator in the glob is a literal and never an ERE error'
      Parameters
        '01' 'a('  'a('    0 'an unbalanced ( matches itself and prints nothing to stderr'
      End

      It "Then: [Edge] T-LIB-GLPM-11-${1}: ${5}"
        When call path_matches_glob "$2" "$3"
        The status should equal "$4"
        The stderr should equal ""
      End
    End

    It "Then: [Edge] T-LIB-GLPM-12-01: an empty path matches an empty glob, prints nothing to stderr and caches nothing"
      BeforeCall '_GLOB_REGEX_CACHE=()'
      When call path_matches_glob '' ''
      The status should be success
      The stderr should equal ""
      The value "${#_GLOB_REGEX_CACHE[@]}" should equal 0
    End

    It "Then: [Error] T-LIB-GLPM-12-02: a non-empty path does not match an empty glob and nothing is printed to stderr"
      When call path_matches_glob 'a' ''
      The status should be failure
      The stderr should equal ""
    End

    It "Then: [Edge] T-LIB-GLPM-12-03: a set -e caller continues after an empty path and an empty glob"
      When call _glpm_run_errexit_empty_glob
      The status should be success
      The output should equal 'continued'
      The stderr should equal ""
    End

    It "Then: [Normal] T-LIB-GLPM-13: matches with the cached ERE of the glob"
      BeforeCall '_glpm_preload_cache'
      When call path_matches_glob 'y' 'x'
      The status should be success
    End

    It "Then: [Normal] T-LIB-GLPM-14: ** between two / matches several directories"
      When call path_matches_glob 'a/x/y/b.sh' 'a/**/b.sh'
      The status should be success
    End
  End

  Describe 'When: edge cases (surrounding whitespace)'
    It "Then: [Edge] T-LIB-GLPM-06: a path with surrounding whitespace does not match"
      When call path_matches_glob ' runners/a.sh ' "$_GLT_SUFFIX_GLOB"
      The status should be failure
    End

    It "Then: [Edge] T-LIB-GLPM-07: a glob with leading whitespace does not match the bare path"
      When call path_matches_glob 'runners/a.sh' " $_GLT_SUFFIX_GLOB"
      The status should be failure
    End
  End
End

#
# List files matching any of the file-name globs as root-relative paths
#
Describe 'T-LIB-FLLS: file_list_by_globs()'
  BeforeEach '_flls_setup'
  AfterEach '_flls_teardown'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-LIB-FLLS-01: prints only matching files as root-relative paths'
      _flls_add 'alpha/a.spec.sh' 'alpha/helper.sh'
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should be success
      The output should equal 'alpha/a.spec.sh'
    End

    It 'Then: [Normal] T-LIB-FLLS-02: prints all files matching any of several globs'
      _flls_add 'alpha/a.spec.sh' 'alpha/b_spec.sh' 'alpha/helper.sh'
      When call _flls_sorted '*.spec.sh' '*_spec.sh'
      The status should be success
      The output should equal "alpha/a.spec.sh"$'\n'"alpha/b_spec.sh"
    End
  End

  Describe 'When: normal cases (rg is missing and find enumerates)'
    BeforeEach '_flls_hide_rg'
    AfterEach '_flls_restore_rg'

    It 'Then: [Normal] T-LIB-FLLS-03: prints the same root-relative paths as the rg path'
      _flls_add 'alpha/a.spec.sh' 'alpha/helper.sh'
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should be success
      The output should equal 'alpha/a.spec.sh'
    End

    It 'Then: [Normal] T-LIB-FLLS-25: prints all files matching any of several globs'
      _flls_add 'alpha/a.spec.sh' 'alpha/b_spec.sh' 'alpha/helper.sh'
      When call _flls_sorted '*.spec.sh' '*_spec.sh'
      The status should be success
      The output should equal "alpha/a.spec.sh"$'\n'"alpha/b_spec.sh"
    End

    It 'Then: [Edge] T-LIB-FLLS-26: skips nested node_modules and hidden directories and lists a hidden file'
      _flls_add 'alpha/a.spec.sh' 'alpha/.a.spec.sh' 'alpha/node_modules/p/e.spec.sh' 'alpha/.hidden/c.spec.sh'
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should be success
      The lines of output should equal 2
      The output should include 'alpha/a.spec.sh'
      The output should include 'alpha/.a.spec.sh'
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-LIB-FLLS-04: a nonexistent root fails and prints the cd error to stderr'
      When call file_list_by_globs "${_FLLS_ROOT}/absent" '*.spec.sh'
      The status should be failure
      The output should equal ''
      The stderr should include 'absent'
    End

    It 'Then: [Error] T-LIB-FLLS-11: when rg exits with code 2, fails with the same code and leaves the cause on stderr'
      _flls_fail_rg
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should equal 2
      The output should equal ''
      The stderr should include 'rg: stub failure'
    End

    It 'Then: [Error] T-LIB-FLLS-05: does not print names that only resemble the glob'
      _flls_add 'alpha/a.spec.sh.bak'
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Error] T-LIB-FLLS-06: without a glob, prints nothing instead of listing all files'
      _flls_add 'alpha/a.spec.sh'
      When call file_list_by_globs "$_FLLS_ROOT"
      The status should be success
      The output should equal ''
    End
  End

  Describe 'When: error cases (set -e caller)'
    BeforeEach '_flls_fail_rg'
    AfterEach 'unset -f rg'

    # Column 1 is the test case ID branch, column 2 is the pipefail setting
    Parameters
      '01' '-o'
      '02' '+o'
    End

    It "Then: [Error] T-LIB-FLLS-14-${1}: with set ${2} pipefail, an enumeration failure still stops the caller"
      When run _flls_run_errexit "$2"
      The status should equal 2
      The output should equal ''
      The stderr should include 'rg: stub failure'
    End
  End

  Describe 'When: error cases (caller shell options)'
    It 'Then: [Error] T-LIB-FLLS-15: does not change the shell options of the caller even if enumeration fails'
      When call _flls_options_after_failure
      The output should equal 'unchanged'
      The stderr should include 'absent'
    End
  End

  Describe 'When: error cases (rg is missing and find enumerates)'
    BeforeEach '_flls_fail_find'
    AfterEach '_flls_restore_find'

    It 'Then: [Error] T-LIB-FLLS-13: fails when find fails and leaves the cause on stderr'
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should be failure
      The output should equal ''
      The stderr should include 'find: stub failure'
    End
  End

  Describe 'When: edge cases'
    Describe 'rg is missing and find enumerates'
      BeforeEach '_flls_hide_rg'
      AfterEach '_flls_restore_rg'

      It 'Then: [Edge] T-LIB-FLLS-07: does not print files under hidden directories'
        _flls_add '.hidden/c.spec.sh'
        When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
        The status should be success
        The output should equal ''
      End

      It 'Then: [Edge] T-LIB-FLLS-08: does not print files under node_modules'
        _flls_add 'node_modules/d.spec.sh'
        When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
        The status should be success
        The output should equal ''
      End
    End

    # Column 1 is the test case ID branch, column 2 is the pipefail setting
    Describe 'set -e caller, no matching file (rg exit code 1)'
      Parameters
        '01' '-o'
        '02' '+o'
      End

      It "Then: [Edge] T-LIB-FLLS-12-${1}: with set ${2} pipefail, prints no empty line and continues"
        When call _flls_run_errexit "$2"
        The status should be success
        The entire output should equal 'continued'$'
'
      End
    End

    It 'Then: [Edge] T-LIB-FLLS-16: even without .gitignore, the rg path does not print files under top-level and nested node_modules'
      Skip if 'rg is not installed' _flls_rg_missing
      _flls_add 'alpha/a.spec.sh' 'node_modules/d.spec.sh' 'alpha/node_modules/p/e.spec.sh'
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should be success
      The output should equal 'alpha/a.spec.sh'
    End

    It 'Then: [Edge] T-LIB-FLLS-27: the rg path does not print files under hidden directories'
      Skip if 'rg is not installed' _flls_rg_missing
      _flls_add 'alpha/a.spec.sh' '.hidden/c.spec.sh' 'alpha/.hidden/d.spec.sh'
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should be success
      The output should equal 'alpha/a.spec.sh'
    End

    It 'Then: [Edge] T-LIB-FLLS-10: does not expand the glob to file names in the current directory'
      _flls_add 'tree/alpha/a.spec.sh' 'cwd/cwd.spec.sh'
      cd "${_FLLS_ROOT}/cwd"
      When call file_list_by_globs "${_FLLS_ROOT}/tree" '*.spec.sh'
      The status should be success
      The output should equal 'alpha/a.spec.sh'
    End
  End

  Describe 'When: edge cases (paths with spaces and trailing slash)'
    It 'Then: [Edge] T-LIB-FLLS-17: a file name with spaces is printed unchanged'
      _flls_add 'al pha/a b.spec.sh'
      When call file_list_by_globs "$_FLLS_ROOT" '*.spec.sh'
      The status should be success
      The output should equal 'al pha/a b.spec.sh'
    End

    It 'Then: [Edge] T-LIB-FLLS-18: a root with a trailing slash gives the same root-relative paths'
      _flls_add 'alpha/a.spec.sh'
      When call file_list_by_globs "${_FLLS_ROOT}/" '*.spec.sh'
      The status should be success
      The output should equal 'alpha/a.spec.sh'
    End
  End

  Describe 'When: a relative root with CDPATH exported'
    # Column 1 is the test case ID branch, column 2 is the description, column 3 is the CDPATH, where @ROOT@ stands for the scan tmp root
    Parameters
      '01' 'a CDPATH entry that has a same-named directory' '@ROOT@/decoyparent'
      '02' '"." first and the decoy parent second' '.:@ROOT@/decoyparent'
    End

    It "Then: [Normal] T-LIB-FLLS-19-${1}: lists the cwd-relative root with CDPATH set to ${2}"
      _flls_decoy_fixture
      When call _flls_with_cdpath "${3//@ROOT@/$_FLLS_ROOT}" tree '*.spec.sh'
      The status should be success
      The output should equal 'real.spec.sh'
      The stderr should equal ''
    End
  End

  Describe 'When: guards, behavior that must not change'
    It 'Then: [Normal] T-LIB-FLLS-20-01: without CDPATH, lists the cwd-relative root'
      _flls_decoy_fixture
      unset CDPATH
      When call file_list_by_globs tree '*.spec.sh'
      The status should be success
      The output should equal 'real.spec.sh'
    End

    It 'Then: [Normal] T-LIB-FLLS-20-02: an absolute root is not affected by CDPATH'
      _flls_decoy_fixture
      When call _flls_with_cdpath "${_FLLS_ROOT}/decoyparent" "${_FLLS_ROOT}/cwd/tree" '*.spec.sh'
      The status should be success
      The output should equal 'real.spec.sh'
    End
  End

  Describe 'When: a root that cannot be entered, with CDPATH exported'
    It 'Then: [Error] T-LIB-FLLS-21: a nonexistent relative root fails and prints the cd error to stderr'
      _flls_decoy_fixture
      When call _flls_with_cdpath "${_FLLS_ROOT}/decoyparent" absent '*.spec.sh'
      The status should be failure
      The output should equal ''
      The stderr should include 'absent'
    End
  End

  Describe 'When: edge cases (root and CDPATH values)'
    It 'Then: [Edge] T-LIB-FLLS-22: a relative root beginning with "-" is entered, not read as an option'
      _flls_add 'cwd/-dir/a.spec.sh'
      cd "${_FLLS_ROOT}/cwd" || return 1
      When call file_list_by_globs -dir '*.spec.sh'
      The status should be success
      The output should equal 'a.spec.sh'
      The stderr should equal ''
    End

    It 'Then: [Edge] T-LIB-FLLS-23: with an empty first entry in CDPATH, lists the cwd-relative root'
      _flls_decoy_fixture
      When call _flls_with_cdpath ":${_FLLS_ROOT}/decoyparent" tree '*.spec.sh'
      The status should be success
      The output should equal 'real.spec.sh'
      The stderr should equal ''
    End
  End

  Describe 'When: the caller shell state'
    It 'Then: [State] T-LIB-FLLS-24-01: an exported CDPATH and the pwd are unchanged after the call'
      _flls_decoy_fixture
      When call _flls_caller_state exported
      The output should equal "CDPATH=${_FLLS_ROOT}/decoyparent exported=yes pwd=${PWD}"
    End

    It 'Then: [State] T-LIB-FLLS-24-02: a non-exported CDPATH stays non-exported and the pwd is unchanged after the call'
      _flls_decoy_fixture
      When call _flls_caller_state plain
      The output should equal "CDPATH=${_FLLS_ROOT}/decoyparent exported=no pwd=${PWD}"
    End
  End
End
