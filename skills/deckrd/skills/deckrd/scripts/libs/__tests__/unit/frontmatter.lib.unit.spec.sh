#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/frontmatter.lib.unit.spec.sh
# @(#) : ShellSpec unit tests for frontmatter.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# --- Test base ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- Target under test ---
Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/doc.lib.sh"

# --- Internal helpers ---

# Create a temp directory and set _DOC to the path of the document each case reads
_setup_doc() {
  setup_tmpdir
  _DOC="${NAMING_TMPDIR}/module.md"
}

# Wrap the argument lines in a frontmatter block and write to _DOC
# @arg $@ lines of the frontmatter
_write_frontmatter() {
  printf '%s\n' '---' "$@" '---' > "$_DOC"
}

# Write a frontmatter that has only test_scope
# @arg $1 value of test_scope (written as is, including quotes)
_given_scope() {
  _write_frontmatter "test_scope: $1"
}

# Write a frontmatter whose owns has 2 items
_given_owns() {
  _write_frontmatter 'owns:' '  - src/alpha/**' '  - src/shared/*.sh'
}

# Write a frontmatter that has tags after owns
_given_owns_and_tags() {
  _write_frontmatter 'owns:' '  - a/**' 'tags:' '  - t1'
}

# Write a frontmatter whose owns has 2 short glob items
_given_two_globs() {
  _write_frontmatter 'owns:' '  - a/**' '  - b/*.sh'
}

# Write a frontmatter that has no owns but another list
_given_no_owns() {
  _write_frontmatter 'test_scope: ALP' 'tags:' '  - t1'
}

# Write a document whose first line is a heading and that has no frontmatter
_given_no_frontmatter() {
  printf '%s\n' '# heading' 'test_scope: ALP' > "$_DOC"
}

# Read once in the current shell to fill the cache, then delete the document
_given_cached_then_removed() {
  _given_scope 'ALP'
  fm_read_scalar "$_DOC" 'test_scope' > /dev/null
  rm -f "$_DOC"
}

# Write the argument to _DOC byte for byte
# @arg $1 string Document content; backslash escapes are expanded
_given_raw() {
  printf '%b' "$1" > "$_DOC"
}

# Read an unclosed document once in the current shell, leaving it unclosed
_given_unclosed_read_once() {
  _given_raw '---\ntest_scope: AB\n'
  fm_read_scalar "$_DOC" 'test_scope' > /dev/null 2>&1 || true
}

# Read an unclosed document once in the current shell, then rewrite it as closed
_given_unclosed_read_then_closed() {
  _given_unclosed_read_once
  _given_scope 'AB'
}

# Unset AWK and read under set -u (called in the `When run` subshell)
# @arg $@ arguments of fm_read_scalar
# @stdout output of fm_read_scalar
_read_scalar_without_awk() {
  unset AWK
  set -u
  fm_read_scalar "$@"
}

# Write a frontmatter where a non-item line is followed by another item line
_given_interrupted_list() {
  _write_frontmatter 'owns:' '  - a/**' 'title: x' '  - z/**'
}

# Read owns of the same document beforehand
_given_owns_loaded() {
  _given_owns_and_tags
  fm_load_list "$_DOC" 'owns'
}

# Write a frontmatter without owns and leave the previous output in place
_given_stale_list() {
  _given_no_owns
  _FM_LIST=(stale)
}

# Read a document with test_scope once in the current shell with awk failing, then restore awk
_given_scalar_read_failed() {
  _given_scope 'ALP'
  AWK='false' fm_read_scalar "$_DOC" 'test_scope' > /dev/null || true
}

# Read a document with owns once in the current shell with awk failing, then restore awk
_given_list_read_failed() {
  _given_two_globs
  AWK='false' fm_read_list "$_DOC" 'owns' > /dev/null || true
}

# Read owns of an unclosed document once in the current shell, leaving it unclosed
_given_unclosed_list_read_once() {
  _given_raw '---\nowns:\n  - a/**\n'
  fm_read_list "$_DOC" 'owns' > /dev/null 2>&1 || true
}

# Read test_scope once, rewrite the document, then empty the scalar cache
_given_cache_emptied_after_rewrite() {
  _given_scope 'ALP'
  fm_read_scalar "$_DOC" 'test_scope' > /dev/null
  _given_scope 'BET'
  _FM_SCALAR_CACHE=()
}

# Read test_scope of another document, then write _DOC with a different value
_given_other_doc_cached() {
  printf '%s\n' '---' 'test_scope: OTH' '---' > "${NAMING_TMPDIR}/other.md"
  fm_read_scalar "${NAMING_TMPDIR}/other.md" 'test_scope' > /dev/null
  _given_scope 'ALP'
}

# Read owns once in the current shell to fill the cache, then delete the document
_given_list_cached_then_removed() {
  _given_two_globs
  fm_read_list "$_DOC" 'owns' > /dev/null
  rm -f "$_DOC"
}

# Stand in for an awk that writes output and then fails
_awk_partial_then_fail() {
  printf 'PARTIAL\n'
  return 2
}

# Read an unclosed document once in the current shell, then rewrite it as closed with another item
_given_unclosed_list_read_then_closed() {
  _given_unclosed_list_read_once
  _write_frontmatter 'owns:' '  - b/**'
}

# Read the absent document once in the current shell, then create it
_given_scalar_read_absent_then_created() {
  fm_read_scalar "$_DOC" 'test_scope' > /dev/null
  _given_scope 'ALP'
}

# Write a frontmatter whose owns has 1 glob item
_given_one_glob() {
  _write_frontmatter 'owns:' '  - a/**'
}

# Read owns as a list once in the current shell
_given_list_read_of_owns() {
  _given_one_glob
  fm_read_list "$_DOC" 'owns' > /dev/null
}

# Read owns of the absent document once in the current shell, then create it
_given_list_read_absent_then_created() {
  fm_read_list "$_DOC" 'owns' > /dev/null
  _given_one_glob
}

# Read owns as a scalar once in the current shell
_given_scalar_read_of_owns() {
  _given_one_glob
  fm_read_scalar "$_DOC" 'owns' > /dev/null
}

# --- Tests ---

#
# Read a scalar value of the frontmatter
#
Describe 'T-LIB-FMSC: fm_read_scalar()'
  BeforeEach '_setup_doc'
  AfterEach 'teardown_tmpdir'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-LIB-FMSC-01: returns the declared value'
      _given_scope 'ALP'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal 'ALP'
    End

    It 'Then: [Normal] T-LIB-FMSC-02: strips a matching pair of double quotes'
      _given_scope '"DQT"'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'DQT'
    End

    It 'Then: [Normal] T-LIB-FMSC-03: strips a matching pair of single quotes'
      _given_scope "'SQT'"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'SQT'
    End

    It 'Then: [Normal] T-LIB-FMSC-26: does not close the frontmatter on a delimiter followed by a space'
      _write_frontmatter 'title: x' '--- ' 'test_scope: AB'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal 'AB'
    End

    It 'Then: [Normal] T-LIB-FMSC-27: does not read a field declared only in the body after the closing delimiter'
      printf '%s\n' '---' 'title: x' '---' 'test_scope: XY' > "$_DOC"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Normal] T-LIB-FMSC-33: reads a closed frontmatter whose body ends without a newline'
      _given_raw '---\ntest_scope: AB\n---\nbody'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 0
      The output should equal 'AB'
      The stderr should equal ''
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-LIB-FMSC-04: returns empty for an undeclared field'
      _given_scope 'ALP'
      When call fm_read_scalar "$_DOC" 'nonexistent'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Error] T-LIB-FMSC-05: does not strip a quote only at the end'
      _given_scope 'TRL"'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'TRL"'
    End

    It 'Then: [Error] T-LIB-FMSC-06: does not strip a quote only at the start'
      _given_scope '"LED'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal '"LED'
    End

    It 'Then: [Error] T-LIB-FMSC-07: does not strip a pair of different quote kinds'
      _given_scope "'MIX\""
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal "'MIX\""
    End

    It 'Then: [Error] T-LIB-FMSC-08: returns empty for a nonexistent file'
      When call fm_read_scalar "${NAMING_TMPDIR}/absent.md" 'test_scope'
      The status should be success
      The output should equal ''
      The stderr should equal ''
    End

    It 'Then: [Error] T-LIB-FMSC-16: fails with no output when awk fails'
      _given_scope 'ALP'
      AWK='false'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be failure
      The output should equal ''
    End

    It 'Then: [Error] T-LIB-FMSC-17: fails when awk is not found'
      _given_scope 'ALP'
      AWK="${NAMING_TMPDIR}/no-such-awk"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be failure
      The output should equal ''
      The stderr should include 'no-such-awk'
    End

    It 'Then: [Error] T-LIB-FMSC-18: a failed read is not cached and the next read returns the value'
      _given_scalar_read_failed
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal 'ALP'
    End

    It 'Then: [Error] T-LIB-FMSC-28: rejects a declared field in a frontmatter without a closing delimiter'
      _given_raw '---\ntest_scope: AB\n'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMSC-29: rejects an undeclared field in a frontmatter without a closing delimiter'
      _given_raw '---\ntitle: x\n'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMSC-30: does not close the frontmatter on a delimiter followed by a space at the end of the file'
      _given_raw '---\ntest_scope: AB\n--- \n'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMSC-31: does not close the frontmatter on a final delimiter without a newline'
      _given_raw '---\ntest_scope: AB\n---'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMSC-32: does not close the frontmatter on a final delimiter followed by CR without LF'
      _given_raw '---\r\ntest_scope: AB\r\n---\r'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMSC-43: gives no result when awk writes output and then fails'
      _write_frontmatter 'test_scope: ALP'
      AWK='_awk_partial_then_fail'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 1
      The output should equal ''
      The stderr should equal ''
    End
  End

  Describe 'When: edge cases'
    It 'Then: [Edge] T-LIB-FMSC-09: returns an empty pair of double quotes as is without stripping'
      _given_scope '""'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal '""'
    End

    It 'Then: [Edge] T-LIB-FMSC-10: a single quote character is not a pair, so it is not stripped'
      _given_scope '"'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal '"'
    End

    It 'Then: [Edge] T-LIB-FMSC-11: returns an empty pair of single quotes as is without stripping'
      _given_scope "''"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal "''"
    End

    It 'Then: [Edge] T-LIB-FMSC-12: removes a trailing CR as whitespace and returns the same value as the module.sh reader'
      # Paired with T-CLI-CDS-15. A CR at the end of a line makes gawk on Windows crash,
      # so one space is put after the CR to avoid the line end.
      _given_scope "$(printf '"ALP"\r ')"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'ALP'
    End

    It 'Then: [Edge] T-LIB-FMSC-13: does not read a file whose first line is not a delimiter'
      _given_no_frontmatter
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal ''
      The stderr should equal ''
    End

    It 'Then: [Edge] T-LIB-FMSC-14: the second read returns from the cache'
      _given_cached_then_removed
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'ALP'
    End

    It 'Then: [Edge] T-LIB-FMSC-15: can read even with AWK unset and set -u'
      _given_scope 'ALP'
      When run _read_scalar_without_awk "$_DOC" 'test_scope'
      The status should be success
      The output should equal 'ALP'
      The stderr should equal ''
    End
  End

  Describe 'When: empty and whitespace boundaries'
    It 'Then: [Edge] T-LIB-FMSC-19: trims whitespace around an unquoted value'
      _write_frontmatter "test_scope: $(printf ' \t ')ALP   "
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'ALP'
    End

    It 'Then: [Edge] T-LIB-FMSC-20: keeps whitespace inside quotes'
      _given_scope '" ALP "'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal ' ALP '
    End

    It 'Then: [Edge] T-LIB-FMSC-21: returns empty for a field declared without a value'
      _write_frontmatter 'test_scope:'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Edge] T-LIB-FMSC-22: returns empty for a 0-byte file'
      : > "$_DOC"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Edge] T-LIB-FMSC-23: reads the value without CR from a file whose lines all end in CRLF'
      printf '%s\r\n' '---' 'test_scope: AB' '---' > "$_DOC"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal 'AB'
    End

    It 'Then: [Edge] T-LIB-FMSC-24: keeps an empty pair of double quotes from a file whose lines all end in CRLF'
      printf '%s\r\n' '---' 'test_scope: ""' '---' > "$_DOC"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal '""'
    End

    It 'Then: [Edge] T-LIB-FMSC-25: does not read a field declared only in the body of a file whose lines all end in CRLF'
      printf '%s\r\n' '---' 'title: x' '---' 'test_scope: XY' > "$_DOC"
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Edge] T-LIB-FMSC-34: rejects a file that has only the opening delimiter'
      _given_raw '---\n'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Edge] T-LIB-FMSC-35: accepts a closing delimiter on line 2'
      _given_raw '---\n---\n'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 0
      The output should equal ''
      The stderr should equal ''
    End

    It 'Then: [Edge] T-LIB-FMSC-36: a failed read of an unclosed frontmatter is not cached and fails again'
      _given_unclosed_read_once
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Edge] T-LIB-FMSC-37: returns the value after an unclosed frontmatter is closed'
      _given_unclosed_read_then_closed
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should equal 0
      The output should equal 'AB'
      The stderr should equal ''
    End
  End

  Describe 'When: cache and field matching'
    It 'Then: [Edge] T-LIB-FMSC-38: reads the file again after the cache array is emptied'
      _given_cache_emptied_after_rewrite
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'BET'
    End

    It 'Then: [Edge] T-LIB-FMSC-39: the same field of two files does not collide in the cache'
      _given_other_doc_cached
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'ALP'
    End

    It 'Then: [Edge] T-LIB-FMSC-40: does not read a field whose name only starts with the key'
      _write_frontmatter 'test_scope_x: A'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Edge] T-LIB-FMSC-41: returns the first value of a duplicated key'
      _write_frontmatter 'test_scope: ONE' 'test_scope: TWO'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'ONE'
    End

    It 'Then: [Edge] T-LIB-FMSC-42: keeps a value containing a colon whole'
      _given_scope 'a: b'
      When call fm_read_scalar "$_DOC" 'test_scope'
      The output should equal 'a: b'
    End

    It 'Then: [Edge] T-LIB-FMSC-44: answers an absent file from the cache after the file is created'
      _given_scalar_read_absent_then_created
      When call fm_read_scalar "$_DOC" 'test_scope'
      The status should be success
      The output should equal ''
      The stderr should equal ''
    End

    It 'Then: [Edge] T-LIB-FMSC-45: does not return the list cached for the same field and file'
      _given_list_read_of_owns
      When call fm_read_scalar "$_DOC" 'owns'
      The status should be success
      The output should equal ''
      The stderr should equal ''
    End
  End
End

#
# Read a block-style list of the frontmatter
#
Describe 'T-LIB-FMLS: fm_read_list()'
  BeforeEach '_setup_doc'
  AfterEach 'teardown_tmpdir'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-LIB-FMLS-01: returns the list in declaration order'
      _given_owns
      When call fm_read_list "$_DOC" 'owns'
      The lines of output should equal 2
      The line 1 of output should equal 'src/alpha/**'
      The line 2 of output should equal 'src/shared/*.sh'
    End

    It 'Then: [Normal] T-LIB-FMLS-02: returns only the list named by the key argument'
      _given_owns_and_tags
      When call fm_read_list "$_DOC" 'tags'
      The output should equal 't1'
    End

    It 'Then: [Normal] T-LIB-FMLS-11: returns the items without CR from a file whose lines all end in CRLF'
      _given_raw '---\r\nowns:\r\n  - src/alpha/**\r\n  - src/shared/*.sh\r\n---\r\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The output should equal $'src/alpha/**\nsrc/shared/*.sh'
    End

    It 'Then: [Normal] T-LIB-FMLS-15: a file without an opening delimiter is not reported as unclosed'
      _given_raw '# heading\nowns:\n  - a/**\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 0
      The output should equal ''
      The stderr should equal ''
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-LIB-FMLS-03: returns empty for an undeclared list key'
      _given_no_owns
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Error] T-LIB-FMLS-06: fails with no output when awk fails'
      _given_two_globs
      AWK='false'
      When call fm_read_list "$_DOC" 'owns'
      The status should be failure
      The output should equal ''
    End

    It 'Then: [Error] T-LIB-FMLS-07: a failed read is not cached and the next read returns the items'
      _given_list_read_failed
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The lines of output should equal 2
    End

    It 'Then: [Error] T-LIB-FMLS-16: rejects a list in a frontmatter without a closing delimiter'
      _given_raw '---\nowns:\n  - a/**\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMLS-17: does not close the frontmatter on a delimiter followed by a space at the end of the file'
      _given_raw '---\nowns:\n  - a/**\n--- \n'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMLS-18: does not close the frontmatter on a final delimiter without a newline'
      _given_raw '---\nowns:\n  - a/**\n---'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMLS-19: rejects a list that ended before the end of an unclosed frontmatter'
      _given_raw '---\nowns:\n  - a/**\ntitle: x\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMLS-27: gives no result when awk writes output and then fails'
      _given_two_globs
      AWK='_awk_partial_then_fail'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal ''
    End

    It 'Then: [Error] T-LIB-FMLS-28: fails and reports the awk that is not found'
      _given_two_globs
      AWK="${NAMING_TMPDIR}/no-such-awk"
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should include 'no-such-awk'
    End

    It 'Then: [Error] T-LIB-FMLS-29: rejects a file holding only the opening delimiter'
      _given_raw '---\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMLS-30: rejects an unclosed frontmatter that does not declare the field'
      _given_raw '---\ntitle: x\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Error] T-LIB-FMLS-31: reads the items once the file is closed after a failed read'
      _given_unclosed_list_read_then_closed
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 0
      The output should equal 'b/**'
      The stderr should equal ''
    End
  End

  Describe 'When: edge cases'
    It 'Then: [Edge] T-LIB-FMLS-04: the list ends at the next non-item line'
      _given_interrupted_list
      When call fm_read_list "$_DOC" 'owns'
      The output should equal 'a/**'
    End

    It 'Then: [Edge] T-LIB-FMLS-05: different keys of the same file do not collide in the cache'
      _given_owns_loaded
      When call fm_read_list "$_DOC" 'tags'
      The output should equal 't1'
    End
  End

  Describe 'When: empty and whitespace boundaries'
    It 'Then: [Edge] T-LIB-FMLS-08: returns empty for a list key without items'
      _write_frontmatter 'owns:'
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Edge] T-LIB-FMLS-09: trims whitespace around an item and strips its quotes'
      _write_frontmatter 'owns:' '  -   "a/**"   '
      When call fm_read_list "$_DOC" 'owns'
      The output should equal 'a/**'
    End

    It 'Then: [Edge] T-LIB-FMLS-10: a key line with trailing whitespace still starts the list'
      _write_frontmatter 'owns:   ' '  - a/**'
      When call fm_read_list "$_DOC" 'owns'
      The output should equal 'a/**'
    End

    It 'Then: [Edge] T-LIB-FMLS-13: does not read a list declared only in the body of a file whose lines all end in CRLF'
      _given_raw '---\r\ntitle: x\r\n---\r\nowns:\r\n  - body/**\r\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Edge] T-LIB-FMLS-14: does not close the frontmatter on a delimiter followed by a space'
      _given_raw '---\r\ntitle: x\r\n--- \r\nowns:\r\n  - a/**\r\n---\r\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The output should equal 'a/**'
    End

    It 'Then: [Edge] T-LIB-FMLS-20: does not close the frontmatter on a final delimiter followed by CR without LF'
      _given_raw '---\r\nowns:\r\n  - a/**\r\n---\r'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Edge] T-LIB-FMLS-21: accepts a closing delimiter on line 2'
      _given_raw '---\n---\n'
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 0
      The output should equal ''
      The stderr should equal ''
    End

    It 'Then: [Edge] T-LIB-FMLS-22: a failed read of an unclosed frontmatter is not cached and fails again'
      _given_unclosed_list_read_once
      When call fm_read_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End

    It 'Then: [Edge] T-LIB-FMLS-32: returns empty without an error for an absent file'
      When call fm_read_list "${NAMING_TMPDIR}/absent.md" 'owns'
      The status should be success
      The output should equal ''
      The stderr should equal ''
    End
  End

  Describe 'When: cache and item boundaries'
    It 'Then: [Edge] T-LIB-FMLS-23: the second read returns from the cache'
      _given_list_cached_then_removed
      When call fm_read_list "$_DOC" 'owns'
      The output should equal $'a/**\nb/*.sh'
    End

    It 'Then: [Edge] T-LIB-FMLS-24: a blank line ends the list'
      _write_frontmatter 'owns:' '  - a/**' '' '  - b/**'
      When call fm_read_list "$_DOC" 'owns'
      The output should equal 'a/**'
    End

    It 'Then: [Edge] T-LIB-FMLS-25: does not read an inline list'
      _write_frontmatter 'owns: [a]'
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The output should equal ''
    End

    It 'Then: [Edge] T-LIB-FMLS-26: strips an unbalanced quote of an item'
      _write_frontmatter 'owns:' '  - "a'
      When call fm_read_list "$_DOC" 'owns'
      The output should equal 'a'
    End

    It 'Then: [Edge] T-LIB-FMLS-33: answers an absent file from the cache after the file is created'
      _given_list_read_absent_then_created
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The output should equal ''
      The stderr should equal ''
    End

    It 'Then: [Edge] T-LIB-FMLS-34: does not return the scalar cached for the same field and file'
      _given_scalar_read_of_owns
      When call fm_read_list "$_DOC" 'owns'
      The status should be success
      The output should equal 'a/**'
      The stderr should equal ''
    End
  End
End

#
# Push the list into the output variable _FM_LIST without forking
#
Describe 'T-LIB-FMLL: fm_load_list()'
  BeforeEach '_setup_doc'
  AfterEach 'teardown_tmpdir'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-LIB-FMLL-01: pushes the list into _FM_LIST and prints nothing to stdout'
      _given_two_globs
      When call fm_load_list "$_DOC" 'owns'
      The output should equal ''
      The value "${#_FM_LIST[@]}" should equal 2
      The value "${_FM_LIST[0]}" should equal 'a/**'
      The value "${_FM_LIST[1]}" should equal 'b/*.sh'
    End
  End

  Describe 'When: error cases'
    It 'Then: [Error] T-LIB-FMLL-03: empties _FM_LIST and fails when awk fails'
      _given_two_globs
      _FM_LIST=(stale)
      AWK='false'
      When call fm_load_list "$_DOC" 'owns'
      The status should be failure
      The value "${#_FM_LIST[@]}" should equal 0
    End

    It 'Then: [Error] T-LIB-FMLL-06: empties _FM_LIST and fails on a frontmatter without a closing delimiter'
      _given_raw '---\nowns:\n  - a/**\n'
      _FM_LIST=(stale)
      When call fm_load_list "$_DOC" 'owns'
      The status should equal 1
      The output should equal ''
      The value "${#_FM_LIST[@]}" should equal 0
      The stderr should equal "Error: unclosed frontmatter in ${_DOC}"
    End
  End

  Describe 'When: edge cases'
    It 'Then: [Edge] T-LIB-FMLL-04: a nonexistent file succeeds with an empty list without starting awk'
      AWK='false'
      When call fm_load_list "${NAMING_TMPDIR}/absent.md" 'owns'
      The status should be success
      The value "${#_FM_LIST[@]}" should equal 0
    End

    It 'Then: [Edge] T-LIB-FMLL-02: an undeclared key empties the previous output'
      _given_stale_list
      When call fm_load_list "$_DOC" 'owns'
      The status should be success
      The value "${#_FM_LIST[@]}" should equal 0
    End
  End

  Describe 'When: item boundaries'
    It 'Then: [Edge] T-LIB-FMLL-05: an item containing spaces stays one element'
      _write_frontmatter 'owns:' '  - a b/**'
      When call fm_load_list "$_DOC" 'owns'
      The value "${#_FM_LIST[@]}" should equal 1
      The value "${_FM_LIST[0]}" should equal 'a b/**'
    End

    It 'Then: [Edge] T-LIB-FMLL-07: an item line without a value becomes one empty element'
      _write_frontmatter 'owns:' '  - '
      When call fm_load_list "$_DOC" 'owns'
      The value "${#_FM_LIST[@]}" should equal 1
      The value "${_FM_LIST[0]}" should equal ''
    End
  End
End

#
# The cached reader shared by fm_read_scalar and fm_read_list
#
Describe 'T-LIB-FMRC: _fm_read_cached()'
  BeforeEach '_setup_doc'
  AfterEach 'teardown_tmpdir'

  Describe 'When: normal cases'
    It 'Then: [Normal] T-LIB-FMRC-01: reads with the scalar parser and stores it in _FM_SCALAR_CACHE'
      _given_scope 'unit'
      When call _fm_read_cached _FM_SCALAR_CACHE "$_DOC" 'test_scope' "$_FM_SCALAR_AWK"
      The status should be success
      The entire output should equal $'unit\n'
      The value "${_FM_SCALAR_CACHE[test_scope$'\037'$_DOC]}" should equal $'unit\n'
    End

    It 'Then: [Normal] T-LIB-FMRC-02: reads with the list parser and stores it in _FM_LIST_CACHE'
      _write_frontmatter 'owns:' '  - alpha' '  - beta'
      When call _fm_read_cached _FM_LIST_CACHE "$_DOC" 'owns' "$_FM_LIST_AWK"
      The status should be success
      The entire output should equal $'alpha\nbeta\n'
      The value "${_FM_LIST_CACHE[owns$'\037'$_DOC]}" should equal $'alpha\nbeta\n'
    End
  End
End
