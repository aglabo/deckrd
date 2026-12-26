#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/path.lib.to-unix-path.unit.spec.sh
# @(#) : BDD unit tests for to_unix_path of path.lib.sh
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- helpers ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- internal helpers ---
# @description Make <fixture>/real/deep and the link <fixture>/link -> <fixture>/real/deep.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_shell_link() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/real/deep"
  make_link "${FIXTURE_DIR}/real/deep" "${FIXTURE_DIR}/link"
}

# @description Call to_unix_path where the realpath command cannot be found.
# @arg $@ string Arguments of to_unix_path
# @stdout Output of to_unix_path
# @exitcode * Exit status of to_unix_path
to_unix_path_without_realpath() {
  local PATH=/nonexistent
  to_unix_path "$@"
}

# @description Make a fixture directory holding a file, for a glob pattern to match.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_glob_dir() {
  make_fixture_dir || return
  : >"${FIXTURE_DIR}/a.md"
}

# @description Run to_unix_path with the fixture directory as the current directory.
# @arg $@ string Arguments of to_unix_path
# @stdout Output of to_unix_path
# @exitcode * Exit status of to_unix_path
to_unix_path_in_fixture() {
  (cd "${FIXTURE_DIR}" && to_unix_path "$@")
}

# --- test body ---
# @description to_unix_path prints an absolute path with "/" only, its drive letter in the form of the current
#              shell. A relative path is based on PROJECT_ROOT and fails without an absolute one. It resolves
#              the path with "realpath -m -s", and fails when that does or prints a name that cannot be passed
#              on. Scenarios: per shell, with uname values omitted, and values ending with a newline.
Describe "T-RUN-TSP: to_unix_path"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  # ProjectRoot is /c/proj, so that no expectation depends on the checkout location
  BeforeEach 'setup_path_environ'

  Describe "Given: the uname values of Git Bash"
    Describe "When: to_unix_path is called with a drive letter path"
      Describe "Then: [T-04-01] - prints /<letter>/... with / only"
        Parameters
          "01" "backslashes under MINGW" 'C:\Users\u\a.md' "$_GITBASH_S" "/c/Users/u/a.md"
          "02" "forward slashes under MSYS" 'C:/Users/u/a.md' "MSYS_NT-10.0-26300" "/c/Users/u/a.md"
          "03" "mixed separators" 'C:\Users/u\a.md' "$_GITBASH_S" "/c/Users/u/a.md"
          "04" "a drive root" 'C:\' "$_GITBASH_S" "/c"
        End

        It "[Normal] T-RUN-TSP-01-$1: $2"
          When call to_unix_path "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: to_unix_path is called with a path without a drive letter prefix"
      Describe "Then: [T-04-02] - turns the separators and prints an absolute path"
        Parameters
          "01" "a relative path with .. starts at ProjectRoot" '..\dir\a.md' "/c/dir/a.md"
          "02" "a POSIX absolute path" '/usr\local' "/usr/local"
          "03" "a bare drive" 'C:' "C:"
          "04" "a drive with no separator" 'C:x' "C:x"
          "05" "a digit before :/" '1:\x' "/c/proj/1:/x"
          "06" "a UNC path" '\\server\share' "//server/share"
        End

        It "[Edge] T-RUN-TSP-02-$1: $2"
          When call to_unix_path "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    Describe "When: to_unix_path is called with a drive letter path holding dots, unusual names or a missing directory"
      Describe "Then: [T-04-03] - resolves the path, keeps the names and accepts a missing one"
        Parameters
          "01" "each . .. // and trailing / is resolved" 'C:\a\.\..\\b\' "$_GITBASH_S" "/c/b"
          "02" "parentheses are kept" 'C:\Users\a(b)\x' "$_GITBASH_S" "/c/Users/a(b)/x"
          "03" "\"+\", \"_\", \".\" and \"~\" are kept" 'C:\a+b\_c.d~1' "$_GITBASH_S" "/c/a+b/_c.d~1"
          "04" "a path climbing out with .. under MSYS" 'C:\work\..\..\etc' "MSYS_NT-10.0-26300" "/etc"
          "05" "a directory that does not exist" 'C:\no-such-deckrd-dir\x' "$_GITBASH_S" "/c/no-such-deckrd-dir/x"
        End

        It "[Edge] T-RUN-TSP-03-$1: $2"
          When call to_unix_path "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a relative path that does not exist"
      Describe "Then: [T-04-09] - prints an absolute path"
        It "[Normal] T-RUN-TSP-15: puts the path under ProjectRoot"
          When call to_unix_path 'no-such-deckrd-dir/x' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "/c/proj/no-such-deckrd-dir/x"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a path that stays relative"
      Describe "Then: [T-04-13] - fails and prints nothing"
        It '[Edge] T-RUN-TSP-27: does not use a relative PROJECT_ROOT and fails'
          PROJECT_ROOT='rel/dir'
          When call to_unix_path 'a' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        It '[Edge] T-RUN-TSP-31: fails for a leading ${NAME}, which is not expanded'
          PROJECT_ROOT=/c/proj
          When call to_unix_path '${HOME}/a' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a relative path and a Windows ProjectRoot"
      Describe "Then: [T-04-14] - puts the path under the converted ProjectRoot"
        It "[Normal] T-RUN-TSP-25: prints /<letter>/... under Git Bash"
          PROJECT_ROOT='C:\proj'
          When call to_unix_path 'a' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "/c/proj/a"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a path through a link"
      BeforeEach 'setup_shell_link'
      AfterEach 'cleanup_fixture_dir'

      Describe "Then: [T-04-10] - keeps the link name"
        It "[Normal] T-RUN-TSP-16: keeps a directory link in the path"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call to_unix_path "${FIXTURE_DIR}/link/a.md" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/a.md"
          The stderr should eq ""
        End

        It "[Edge] T-RUN-TSP-18: applies \"..\" to the link name"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call to_unix_path "${FIXTURE_DIR}/link/../a.md" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "${FIXTURE_DIR}/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with an empty path"
      Describe "Then: [T-04-04] - prints an empty line"
        It "[Error] T-RUN-TSP-04: an empty path is not rejected"
          When call to_unix_path '' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The entire output should eq $'\n'
        End
      End
    End

    Describe "When: to_unix_path is called and realpath fails"
      Describe "Then: [T-04-11] - fails and prints nothing"
        It "[Error] T-RUN-TSP-17: returns 1 without a message when realpath fails"
          realpath() { return 1; }
          When call to_unix_path 'C:\dir\a.md' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        It "[Error] T-RUN-TSP-23: returns 1 without a message for a relative path"
          realpath() { return 1; }
          When call to_unix_path 'a.md' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        Describe "a resolved name that cannot be passed on"
          It '[Error] T-RUN-TSP-28: returns 1 when the resolved name holds "\"'
            realpath() { printf '%s\n' '/a\b'; }
            When call to_unix_path '/a' "$_GITBASH_S" "$_GITBASH_R"
            The status should eq 1
            The output should eq ""
            The stderr should eq ""
          End

          It '[Error] T-RUN-TSP-29: returns 1 for a name that holds a newline'
            When call to_unix_path "/no-such-deckrd-dir/x"$'\n'"y" "$_GITBASH_S" "$_GITBASH_R"
            The status should eq 1
            The output should eq ""
            The stderr should eq ""
          End
        End

        It "[Error] T-RUN-TSP-19: returns 1 without a message when realpath is missing"
          When call to_unix_path_without_realpath 'C:\dir\a.md' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a UNC path holding \"..\" and a trailing \"/\""
      Describe "Then: [T-04-12] - fails on "..", which it cannot resolve"
        It "[Error] T-RUN-TSP-20: rejects \"..\" of a UNC path"
          When call to_unix_path '\\server\share\..\x\' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a space or a non-ASCII character"
      Describe "Then: [T-04-16] - fails and prints nothing"
        Parameters
          "01" "a space" 'C:\Program Files\x'
          "02" "a Japanese name" 'C:\Users\ユーザー'
          "03" "a non-ASCII letter before :/" 'é:\x'
        End

        It "[Error] T-RUN-TSP-33-$1: rejects $2"
          When call to_unix_path "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a literal variable name that is set"
      Describe "Then: [T-04-05] - rejects the characters without expanding them"
        It '[Error] T-RUN-TSP-05: rejects a literal ${HOME}'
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

      Describe "Then: [T-04-05] - rejects the characters without expanding them"
        It '[Error] T-RUN-TSP-06: rejects a literal *'
          When call to_unix_path_in_fixture '*' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with shell special characters"
      Describe "Then: [T-04-05] - rejects the characters without expanding them"
        It "[Error] T-RUN-TSP-07: rejects ; & $() '"
          When call to_unix_path 'C:\a;b&c$(d)'\''e' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of WSL"
    Describe "When: to_unix_path is called with a drive letter path"
      Describe "Then: [T-04-06] - prints the drive part under the mount root"
        It "[Normal] T-RUN-TSP-08: the default mount root is /mnt"
          When call to_unix_path 'C:\Users\u\a.md' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/Users/u/a.md"
        End

        It "[Normal] T-RUN-TSP-24: puts a relative path under a Windows ProjectRoot"
          PROJECT_ROOT='C:\proj'
          When call to_unix_path 'a' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/proj/a"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-TSP-09: the fourth argument changes the mount root"
          When call to_unix_path 'C:/Users/u/a.md' "Linux" "$_WSL_R" "/win"
          The status should be success
          The output should eq "/win/c/Users/u/a.md"
        End

        It "[Edge] T-RUN-TSP-10: a drive root under the default mount root"
          When call to_unix_path 'C:\' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c"
        End
      End
    End
  End

  Describe "Given: the uname values of a shell without network share paths"
    Describe "When: to_unix_path is called with a // path"
      Describe "Then: [T-04-15] - resolves it as a local path"
        It "[Edge] T-RUN-TSP-30: resolves a // path on WSL"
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
      Describe "Then: [T-04-07] - takes the uname values from uname"
        Parameters
          "01" "Git Bash" "$_GITBASH_S" "$_GITBASH_R" "/c/Users/u/a.md"
          "02" "WSL" "Linux" "$_WSL_R" "/mnt/c/Users/u/a.md"
        End

        It "[Normal] T-RUN-TSP-11-$1: detects $2 by uname"
          STUB_UNAME_S="$3"
          STUB_UNAME_R="$4"
          When call to_unix_path 'C:\Users\u\a.md'
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: to_unix_path is called with empty uname values"
      Describe "Then: [T-04-07] - takes the uname values from uname"
        It "[Edge] T-RUN-TSP-12: both empty, uname reports WSL"
          use_wsl_uname
          When call to_unix_path 'C:\Users\u\a.md' "" ""
          The status should be success
          The output should eq "/mnt/c/Users/u/a.md"
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL"
    Describe "When: to_unix_path is called with a drive letter path"
      Describe "Then: [T-04-08] - keeps the drive letter and turns \\ into /"
        Parameters
          "01" "plain Linux" "Linux" "$_PLAIN_R"
          "02" "Darwin" "Darwin" "23.6.0"
        End

        It "[Edge] T-RUN-TSP-13-$1: $2"
          When call to_unix_path 'C:\dir\a.md' "$3" "$4"
          The status should be success
          The output should eq "C:/dir/a.md"
        End
      End
    End

    Describe "When: to_unix_path is called with a mount root"
      Describe "Then: [T-04-08] - keeps the drive letter and turns \\ into /"
        It "[Edge] T-RUN-TSP-14: a mount root given on plain Linux"
          When call to_unix_path 'C:\dir\a.md' "Linux" "$_PLAIN_R" "/mnt"
          The status should be success
          The output should eq "C:/dir/a.md"
        End

        It "[Error] T-RUN-TSP-21: rejects \"..\" of an unconverted drive path"
          When call to_unix_path 'C:\a\..\\b\' "Linux" "$_PLAIN_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        It "[Edge] T-RUN-TSP-32: keeps repeated and trailing / of an unconverted drive path"
          When call to_unix_path 'C:\a\\b\' "Linux" "$_PLAIN_R"
          The status should be success
          The output should eq "C:/a//b/"
          The stderr should eq ""
        End

        It "[Edge] T-RUN-TSP-26: keeps the drive letter of a Windows ProjectRoot"
          PROJECT_ROOT='C:\proj'
          When call to_unix_path 'a' "Linux" "$_PLAIN_R"
          The status should be success
          The output should eq "C:/proj/a"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a value ending with a newline"
    Describe "When: to_unix_path is called"
      Describe "Then: [T-06-15] - fails on it"
        It '[Error] T-RUN-TSP-34: fails for a path ending with a newline'
          When call to_unix_path $'/c/proj/a\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End
