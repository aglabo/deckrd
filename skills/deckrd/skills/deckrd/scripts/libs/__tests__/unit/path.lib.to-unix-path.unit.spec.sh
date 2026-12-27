#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.to-unix-path.unit.spec.sh
# @(#) : BDD unit tests for to_unix_path of path.lib.sh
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

# @description Make <fixture>/real/deep and the link <fixture>/link -> <fixture>/real/deep.
setup_shell_link() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/real/deep"
  make_link "${FIXTURE_DIR}/real/deep" "${FIXTURE_DIR}/link"
}

# @description Make a fixture directory that holds a.md.
setup_glob_dir() {
  make_fixture_dir || return
  : >"${FIXTURE_DIR}/a.md"
}

# @description Run to_unix_path with the fixture directory as the current directory.
to_unix_path_in_fixture() {
  (cd "${FIXTURE_DIR}" && to_unix_path "$@")
}

# @description Call to_unix_path where the realpath command cannot be found.
to_unix_path_without_realpath() {
  local PATH=/nonexistent
  to_unix_path "$@"
}

# --- test body ---

Describe "T-LIB-TUP: to_unix_path"
  Include "${_LIB}"

  BeforeEach 'setup_path_environ'

  Describe "Given: the uname values of Git Bash"
    Describe "When: to_unix_path is called with a drive letter path"
      Describe "Then: [T-01-01] - prints /<letter>/... with / only"
        Parameters
          "01" "backslashes under MINGW" 'C:\Users\u\a.md' "$_GITBASH_S" "/c/Users/u/a.md"
          "02" "forward slashes under MSYS" 'C:/Users/u/a.md' "MSYS_NT-10.0-26300" "/c/Users/u/a.md"
          "03" "mixed separators" 'C:\Users/u\a.md' "$_GITBASH_S" "/c/Users/u/a.md"
          "04" "a drive root" 'C:\' "$_GITBASH_S" "/c"
        End

        It "[Normal] T-LIB-TUP-01-$1: $2"
          When call to_unix_path "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: to_unix_path is called with a path without a drive letter prefix"
      Describe "Then: [T-01-01] - turns the separators and prints an absolute path"
        Parameters
          "01" "a relative path with .. starts at PROJECT_ROOT" '..\dir\a.md' "/c/dir/a.md"
          "02" "a POSIX absolute path" '/usr\local' "/usr/local"
          "03" "a bare drive" 'C:' "C:"
          "04" "a drive with no separator" 'C:x' "C:x"
          "05" "a digit before :/" '1:\x' "/c/proj/1:/x"
          "06" "a UNC path" '\\server\share' "//server/share"
        End

        It "[Edge] T-LIB-TUP-02-$1: $2"
          When call to_unix_path "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    Describe "When: to_unix_path is called with a drive letter path holding dots, unusual names or a missing directory"
      Describe "Then: [T-01-01] - resolves the path, keeps the names and accepts a missing one"
        Parameters
          "01" "each . .. // and trailing / is resolved" 'C:\a\.\..\\b\' "$_GITBASH_S" "/c/b"
          "02" "parentheses are kept" 'C:\Users\a(b)\x' "$_GITBASH_S" "/c/Users/a(b)/x"
          "03" "\"+\", \"_\", \".\" and \"~\" are kept" 'C:\a+b\_c.d~1' "$_GITBASH_S" "/c/a+b/_c.d~1"
          "04" "a path climbing out with .. under MSYS" 'C:\work\..\..\etc' "MSYS_NT-10.0-26300" "/etc"
          "05" "a directory that does not exist" 'C:\no-such-deckrd-dir\x' "$_GITBASH_S" "/c/no-such-deckrd-dir/x"
        End

        It "[Edge] T-LIB-TUP-03-$1: $2"
          When call to_unix_path "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a relative path that does not exist"
      Describe "Then: [T-01-01] - prints an absolute path"
        It "[Normal] T-LIB-TUP-15: puts the path under PROJECT_ROOT"
          When call to_unix_path 'no-such-deckrd-dir/x' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "/c/proj/no-such-deckrd-dir/x"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a relative path and a Windows PROJECT_ROOT"
      Describe "Then: [T-01-01] - puts the path under the converted PROJECT_ROOT"
        It "[Normal] T-LIB-TUP-25: prints /<letter>/... under Git Bash"
          PROJECT_ROOT='C:\proj'
          When call to_unix_path 'a' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "/c/proj/a"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of WSL"
    Describe "When: to_unix_path is called with a drive letter path"
      Describe "Then: [T-01-02] - prints the drive part under the mount root"
        It "[Normal] T-LIB-TUP-08: the default mount root is /mnt"
          When call to_unix_path 'C:\Users\u\a.md' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/Users/u/a.md"
        End

        It "[Normal] T-LIB-TUP-24: puts a relative path under a Windows PROJECT_ROOT"
          PROJECT_ROOT='C:\proj'
          When call to_unix_path 'a' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/proj/a"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-TUP-09: the fourth argument changes the mount root"
          When call to_unix_path 'C:/Users/u/a.md' "Linux" "$_WSL_R" "/win"
          The status should be success
          The output should eq "/win/c/Users/u/a.md"
        End

        It "[Edge] T-LIB-TUP-10: a drive root under the default mount root"
          When call to_unix_path 'C:\' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c"
        End
      End
    End
  End

  Describe "Given: the uname values of a shell without network share paths"
    Describe "When: to_unix_path is called with a // path"
      Describe "Then: [T-01-02] - resolves it as a local path"
        It "[Edge] T-LIB-TUP-30: resolves a // path on WSL"
          When call to_unix_path '\\server\share\..\x' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/server/x"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values are omitted or empty"
    BeforeEach 'stub_uname'

    Describe "When: to_unix_path is called with only a path"
      Describe "Then: [T-01-03] - takes the uname values from uname"
        Parameters
          "01" "Git Bash" "$_GITBASH_S" "$_GITBASH_R" "/c/Users/u/a.md"
          "02" "WSL" "Linux" "$_WSL_R" "/mnt/c/Users/u/a.md"
        End

        It "[Normal] T-LIB-TUP-11-$1: detects $2 by uname"
          STUB_UNAME_S="$3"
          STUB_UNAME_R="$4"
          When call to_unix_path 'C:\Users\u\a.md'
          The status should be success
          The output should eq "$5"
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL"
    Describe "When: to_unix_path is called with a drive letter path"
      Describe "Then: [T-01-03] - keeps the drive letter and turns \\ into /"
        Parameters
          "01" "plain Linux" "Linux" "$_PLAIN_R"
          "02" "Darwin" "Darwin" "23.6.0"
        End

        It "[Edge] T-LIB-TUP-13-$1: $2"
          When call to_unix_path 'C:\dir\a.md' "$3" "$4"
          The status should be success
          The output should eq "C:/dir/a.md"
        End
      End
    End

    Describe "When: to_unix_path is called with a mount root"
      Describe "Then: [T-01-03] - keeps the drive letter and turns \\ into /"
        It "[Edge] T-LIB-TUP-14: a mount root given on plain Linux"
          When call to_unix_path 'C:\dir\a.md' "Linux" "$_PLAIN_R" "/mnt"
          The status should be success
          The output should eq "C:/dir/a.md"
        End

        It "[Edge] T-LIB-TUP-32: keeps repeated and trailing / of an unconverted drive path"
          When call to_unix_path 'C:\a\\b\' "Linux" "$_PLAIN_R"
          The status should be success
          The output should eq "C:/a//b/"
          The stderr should eq ""
        End

        It "[Edge] T-LIB-TUP-26: keeps the drive letter of a Windows PROJECT_ROOT"
          PROJECT_ROOT='C:\proj'
          When call to_unix_path 'a' "Linux" "$_PLAIN_R"
          The status should be success
          The output should eq "C:/proj/a"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a directory link under a temporary directory"
    BeforeEach 'setup_shell_link'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: to_unix_path is called with a path through the link"
      Describe "Then: [T-01-04] - keeps the link name"
        It "[Normal] T-LIB-TUP-16: keeps a directory link in the path"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call to_unix_path "${FIXTURE_DIR}/link/a.md" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-TUP-18: applies ".." to the link name'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call to_unix_path "${FIXTURE_DIR}/link/../a.md" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "${FIXTURE_DIR}/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash and names to accept or reject by the allow-list"
    Describe "When: to_unix_path is called with a drive letter path"
      Describe "Then: [T-01-05] - converts an allow-listed path"
        It '[Normal] T-LIB-TUP-35: converts a path with "_" and "()"'
          When call to_unix_path 'C:\Users\a_b(1)\x' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '/c/Users/a_b(1)/x'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-01-05] - rejects a space or a non-ASCII character"
        Parameters
          "01" "a space" 'C:\Program Files\x'
          "02" "a Japanese name" 'C:\Users\ユーザー'
          "03" "a non-ASCII letter before :/" 'é:\x'
        End

        It "[Error] T-LIB-TUP-33-$1: rejects $2"
          When call to_unix_path "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a literal variable name that is set"
      Describe "Then: [T-01-05] - rejects it"
        It '[Error] T-LIB-TUP-05: rejects a literal ${HOME}'
          When call to_unix_path 'C:\a\${HOME}' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a glob pattern in a directory that has files"
      BeforeEach 'setup_glob_dir'
      AfterEach 'cleanup_fixture_dir'

      Describe "Then: [T-01-05] - rejects it"
        It '[Error] T-LIB-TUP-06: rejects a literal *'
          When call to_unix_path_in_fixture '*' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with shell special characters"
      Describe "Then: [T-01-05] - rejects them without running them"
        It "[Error] T-LIB-TUP-07: rejects ; & \$() '"
          When call to_unix_path 'C:\a;b&c$(d)'\''e' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: realpath prints a name holding \"\\\""
      Describe "Then: [T-01-05] - rejects the resolved name"
        It '[Error] T-LIB-TUP-28: rejects a "\" in the resolved name'
          realpath() { printf '%s\n' '/a\b'; }
          When call to_unix_path '/a' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash and a boundary value"
    Describe "When: to_unix_path is called with an empty path"
      Describe "Then: [T-01-06] - prints an empty line"
        It "[Edge] T-LIB-TUP-04: an empty path is not rejected"
          When call to_unix_path '' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The entire output should eq $'\n'
        End
      End
    End
  End

  Describe "Given: a path that to_unix_path cannot turn into an absolute one"
    Describe "When: to_unix_path is called with a path that stays relative"
      Describe "Then: [T-01-07] - fails and prints nothing"
        It '[Error] T-LIB-TUP-27: does not use a relative PROJECT_ROOT and fails'
          PROJECT_ROOT='rel/dir'
          When call to_unix_path 'a' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-LIB-TUP-31: fails for a leading ${NAME}, which is not expanded'
          PROJECT_ROOT=/c/proj
          When call to_unix_path '${HOME}/a' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called and realpath fails"
      Describe "Then: [T-01-07] - fails and prints nothing"
        It "[Error] T-LIB-TUP-17: returns 1 without a message when realpath fails"
          realpath() { return 1; }
          When call to_unix_path 'C:\dir\a.md' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        It "[Error] T-LIB-TUP-19: returns 1 without a message when realpath is missing"
          When call to_unix_path_without_realpath 'C:\dir\a.md' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a name holding a newline"
      Describe "Then: [T-01-07] - fails and prints nothing"
        It '[Error] T-LIB-TUP-29: returns 1 for a name that holds a newline'
          When call to_unix_path "/no-such-deckrd-dir/x"$'\n'"y" "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-LIB-TUP-34: fails for a path ending with a newline'
          When call to_unix_path $'/c/proj/a\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with \"..\" in a path it does not give to realpath"
      Describe "Then: [T-01-07] - fails on \"..\", which it cannot resolve"
        It '[Error] T-LIB-TUP-20: rejects ".." of a UNC path'
          When call to_unix_path '\\server\share\..\x\' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-LIB-TUP-21: rejects ".." of an unconverted drive path'
          When call to_unix_path 'C:\a\..\\b\' "Linux" "$_PLAIN_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End
