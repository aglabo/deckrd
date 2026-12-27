#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.allow-dirs.unit.spec.sh
# @(#) : BDD unit tests for _path_is_plain, _path_under_dirs and _path_join_allow_dirs of path.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# The variables set here are read by the specs and the libraries
# shellcheck disable=SC2034

_LIB="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/path.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- helpers ---

# @description Make <fixture>/real and the link <fixture>/alias -> <fixture>/real.
setup_alias() {
  make_fixture_dir || return
  mkdir "${FIXTURE_DIR}/real"
  make_link "${FIXTURE_DIR}/real" "${FIXTURE_DIR}/alias"
}

# --- test body ---

Describe "T-LIB-PIPL: _path_is_plain"
  Include "${_LIB}"

  Describe "Given: a path"
    Describe "When: _path_is_plain is called with a path of allow-listed ASCII characters"
      Describe "Then: [T-03-01] - accepts it, printing nothing"
        It '[Normal] T-LIB-PIPL-01: accepts ASCII letters, digits, "+_.~:()@-" and "/"'
          When call _path_is_plain '/c/Az09+_.~:()@-/x'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: _path_is_plain is called with an empty string"
      Describe "Then: [T-03-01] - accepts it, printing nothing"
        It '[Edge] T-LIB-PIPL-15: accepts an empty string'
          When call _path_is_plain ''
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: _path_is_plain is called with a path holding a character outside the allow-list"
      Describe "Then: [T-03-02] - rejects it, printing nothing"
        Parameters
          "01" "a space" '/c/a b'
          "02" "Japanese characters" '/c/資料'
          "03" "an accented letter" $'/c/\xc3\xa9'
          "04" 'a "\"' '/c/a\b'
          "05" "a tab" $'/c/a\tb'
          "06" "DEL" $'/c/a\177'
        End

        It "[Error] T-LIB-PIPL-09-$1: rejects $2"
          When call _path_is_plain "$3"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-03-02] - rejects each glob character, printing nothing"
        Parameters
          "01" '*' '/c/a*'
          "02" '?' '/c/a?'
          "03" '[' '/c/a['
          "04" ']' '/c/a]'
        End

        It "[Error] T-LIB-PIPL-12-$1: rejects the glob character $2"
          When call _path_is_plain "$3"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-03-02] - rejects each shell operator, printing nothing"
        Parameters
          "01" ';' '/c/a;b'
          "02" '&' '/c/a&b'
          "03" '|' '/c/a|b'
          "04" '<' '/c/a<b'
          "05" '>' '/c/a>b'
        End

        It "[Error] T-LIB-PIPL-13-$1: rejects the shell operator $2"
          When call _path_is_plain "$3"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-03-02] - rejects each expansion and quote character, printing nothing"
        Parameters
          "01" '$' '/c/$a'
          "02" '`' '/c/a`b'
          "03" '"' '/c/a"b'
          "04" "'" "/c/a'b"
        End

        It "[Error] T-LIB-PIPL-14-$1: rejects the character $2"
          When call _path_is_plain "$3"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: _path_is_plain is called with a path holding a newline"
      Describe "Then: [T-03-02] - rejects it, printing nothing"
        It '[Error] T-LIB-PIPL-03: rejects a newline inside'
          When call _path_is_plain $'/c/a\nb'
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-LIB-PIPL-04: rejects a trailing newline'
          When call _path_is_plain $'/c/a\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: _path_is_plain is called with a \".\" or \"..\" segment"
      Describe "Then: [T-03-02] - rejects it, printing nothing"
        Parameters
          "01" "/./" '/c/./a'
          "02" "/../" '/c/../a'
          "03" "a trailing /." '/c/a/.'
          "04" "a trailing /.." '/c/a/..'
          "05" "a leading .." '../a'
        End

        It "[Error] T-LIB-PIPL-05-$1: rejects $2"
          When call _path_is_plain "$3"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: _path_is_plain is called with dots inside a name"
      Describe "Then: [T-03-03] - accepts it, printing nothing"
        It '[Edge] T-LIB-PIPL-06: accepts dots inside a name (".config", "...", "a..b")'
          When call _path_is_plain '/c/.config/.../a..b/c.'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

Describe "T-LIB-PUD: _path_under_dirs"
  Include "${_LIB}"

  BeforeEach 'clear_path_environ'

  Describe "Given: allowed directories"
    Describe "When: _path_under_dirs is called"
      Describe "Then: [T-03-01] - accepts a path in one of them"
        It "[Normal] T-LIB-PUD-01: accepts an allowed directory itself"
          When call _path_under_dirs /w/proj $'/w/other\n/w/proj'
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It "[Normal] T-LIB-PUD-02: accepts a path under an allowed directory"
          When call _path_under_dirs /w/proj/sub/file /w/proj
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-03-01] - accepts a path under the root"
        It "[Edge] T-LIB-PUD-06: accepts a path under \"/\""
          When call _path_under_dirs /x /
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It "[Edge] T-LIB-PUD-07: accepts \"/\" itself"
          When call _path_under_dirs / /
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-03-02] - rejects a path outside"
        It "[Error] T-LIB-PUD-03: rejects a path that only starts with the name of an allowed directory"
          When call _path_under_dirs /w/project /w/proj
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End

        It "[Error] T-LIB-PUD-08: skips lines that do not start with \"/\""
          When call _path_under_dirs /a $'\nrel\nC:/x'
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-03-03] - allows nothing without a list"
        It "[Edge] T-LIB-PUD-04: allows nothing for an empty list"
          _PATH_ENVIRON=([ProjectRoot]=/w/proj)
          When call _path_under_dirs /w/proj ""
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End

        It "[Edge] T-LIB-PUD-05: does not add the default directories without a list"
          _PATH_ENVIRON=([ProjectRoot]=/w/proj)
          When call _path_under_dirs /w/proj/file
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

Describe "T-LIB-PJL: _path_join_allow_dirs"
  Include "${_LIB}"

  Describe "Given: directories as arguments"
    Describe "When: _path_join_allow_dirs is called"
      Describe "Then: [T-04-01] - prints one directory per line"
        It "[Normal] T-LIB-PJL-01: prints the values in the given order"
          When call _path_join_allow_dirs "/w/a" "/w/b"
          The status should be success
          The entire output should eq "/w/a"$'\n'"/w/b"$'\n'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-04-02] - fails on an unusable value"
        It '[Error] T-LIB-PJL-02: fails for a value holding ".."'
          When call _path_join_allow_dirs "/w/a" "/w/a/../b"
          The status should be failure
          The output should eq "/w/a"
          The stderr should eq "Error: invalid path: /w/a/../b"
        End

        It "[Error] T-LIB-PJL-03: fails for a value holding a newline"
          When call _path_join_allow_dirs $'/w/a\n'
          The status should be failure
          The stderr should eq "Error: invalid path: /w/a"
        End

        It "[Error] T-LIB-PJL-09: fails for a relative directory"
          PROJECT_ROOT=/w/proj
          When call _path_join_allow_dirs "sub"
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: sub"
        End

        It "[Error] T-LIB-PJL-10: fails for a variable that is not allowed"
          When call _path_join_allow_dirs '${NOPE}/a'
          The status should be failure
          The output should eq ""
          The stderr should eq 'Error: invalid path: ${NOPE}/a'
        End

        It "[Error] T-LIB-PJL-11: rejects a name holding a space before a Japanese name"
          When call _path_join_allow_dirs "/w/a b" "/w/一時"
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: /w/a b"
        End
      End

      Describe "Then: [T-04-03] - converts a value and leaves out an empty one"
        It '[Edge] T-LIB-PJL-04: converts "${NAME}" and "\", and leaves out an empty value'
          _PATH_ENVIRON=([TEMP]=/w/temp)
          When call _path_join_allow_dirs "" '${TEMP}\a'
          The status should be success
          The entire output should eq "/w/temp/a"$'\n'
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a link to a directory under a temporary directory"
    BeforeEach 'setup_alias'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: _path_join_allow_dirs is called"
      Describe "Then: [T-04-01] - prints the directories without following links"
        It "[Normal] T-LIB-PJL-05: keeps the name of a directory that is a link"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/alias"
          When call _path_join_allow_dirs "${FIXTURE_DIR}/alias"
          The status should be success
          The output should eq "${FIXTURE_DIR}/alias"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PJL-07: lists a directory whose name holds "@"'
          When call _path_join_allow_dirs "${FIXTURE_DIR}/node_modules/@types"
          The status should be success
          The entire output should eq "${FIXTURE_DIR}/node_modules/@types"$'\n'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-04-03] - skips a directory that fails and keeps a missing one"
        It "[Edge] T-LIB-PJL-06: leaves out a directory that realpath fails on"
          realpath() { return 1; }
          When call _path_join_allow_dirs "${FIXTURE_DIR}/none" "${FIXTURE_DIR}/real"
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It "[Edge] T-LIB-PJL-12: continues after a directory that realpath fails on"
          realpath() {
            [[ $4 != "${FIXTURE_DIR}/none" ]] || return 1
            command realpath "$@"
          }
          When call _path_join_allow_dirs "${FIXTURE_DIR}/none" "${FIXTURE_DIR}/real"
          The status should be success
          The entire output should eq "${FIXTURE_DIR}/real"$'\n'
          The stderr should eq ""
        End

        It "[Edge] T-LIB-PJL-08: lists a directory that does not exist"
          When call _path_join_allow_dirs "${FIXTURE_DIR}/none" "${FIXTURE_DIR}/real/"
          The status should be success
          The entire output should eq "${FIXTURE_DIR}/none"$'\n'"${FIXTURE_DIR}/real"$'\n'
          The stderr should eq ""
        End
      End
    End
  End
End
