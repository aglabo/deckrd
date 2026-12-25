#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/path.lib.unit.spec.sh
# @(#) : BDD unit tests for the path.lib.sh path utility library
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Register fixed values in PATH_ENVIRON, so that no example depends on the machine.
# The paths are only processed as strings and do not have to exist.
setup_path_environ() {
  PROJECT_ROOT=/c/proj
  SCRIPT_ROOT=/c/proj/runners
  HOME=/c/home/u
  TEMP='W:\temp'
  unset TMP XDG_CONFIG_HOME
  init_path_environ
}

# Emptied after the setup, so that each example sees only what its own call stores
clear_path_environ() {
  PATH_ENVIRON=()
}

# uname values shared by the convert_drive_letter and to_shell_path cases
_GITBASH_S='MINGW64_NT-10.0-26300'
_GITBASH_R='3.6.5-1.x86_64'
_WSL_R='5.15.167.4-microsoft-standard-WSL2'
_PLAIN_R='6.8.0-45-generic'

# Define a stub of uname that answers -s and -r from STUB_UNAME_S and STUB_UNAME_R
stub_uname() {
  uname() {
    case $1 in
      -s) printf '%s\n' "$STUB_UNAME_S" ;;
      -r) printf '%s\n' "$STUB_UNAME_R" ;;
    esac
  }
}

Describe "T-RUN-PTH: path.lib.sh"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'setup_path_environ'

  Describe "Given: PATH_ENVIRON holds fixed directories"
    Describe "When: normalize_path is called"
      Describe "Then: [T-01-01] - returns an accessible path in the bash form"
        It "[Normal] T-RUN-PTH-01: puts a relative path under ProjectRoot"
          When call normalize_path 'scripts/libs'
          The status should be success
          The output should eq "/c/proj/scripts/libs"
        End

        It "[Normal] T-RUN-PTH-02: converts a Windows path into a bash path"
          When call normalize_path 'W:\temp'
          The status should be success
          The output should eq "/w/temp"
        End

        It '[Normal] T-RUN-PTH-03: resolves "." and ".."'
          When call normalize_path 'a/./b/../c'
          The status should be success
          The output should eq "/c/proj/a/c"
        End

        It '[Normal] T-RUN-PTH-04: expands a leading ${NAME}'
          When call normalize_path '${ScriptRoot}/x'
          The status should be success
          The output should eq "/c/proj/runners/x"
        End
      End

      Describe "Then: [T-01-02] - rejects the path with a message and prints no path"
        It "[Error] T-RUN-PTH-05: rejects an empty path"
          When call normalize_path ''
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: "
        End

        It '[Error] T-RUN-PTH-06: rejects an unregistered ${NAME}'
          When call normalize_path '${NOPE}/x'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid environ: NOPE"
        End

        It "[Error] T-RUN-PTH-07: rejects a path outside the allowed directories"
          When call normalize_path '/etc'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /etc"
        End

        It "[Error] T-RUN-PTH-08: rejects a name with a character that is not allowed"
          When call normalize_path 'a/b*c'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: a/b*c"
        End
      End

      Describe "Then: [T-01-03] - holds at the boundaries of the directory tree"
        It '[Edge] T-RUN-PTH-09: returns ProjectRoot itself for "."'
          When call normalize_path '.'
          The status should be success
          The output should eq "/c/proj"
        End

        It '[Edge] T-RUN-PTH-10: rejects ".." above the root'
          When call normalize_path '/..'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: /.."
        End
      End

      Describe "Then: [T-01-04] - accepts a path under a directory given by --allow"
        It "[Normal] T-RUN-PTH-16: accepts a path under the --allow directory"
          When call normalize_path '/etc/x' --allow '/etc'
          The status should be success
          The output should eq "/etc/x"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-PTH-17: accepts a path under the first of several --allow directories"
          When call normalize_path '/etc/x' --allow '/etc' --allow '/opt'
          The status should be success
          The output should eq "/etc/x"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-PTH-18: accepts a path under the second of several --allow directories"
          When call normalize_path '/opt/x' --allow '/etc' --allow '/opt'
          The status should be success
          The output should eq "/opt/x"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-19: expands a ${NAME} at the start of an --allow directory'
          When call normalize_path '/c/home/u/data/f' --allow '${HOME}/data'
          The status should be success
          The output should eq "/c/home/u/data/f"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-01-05] - allows the .config directory of HOME by default"
        It '[Normal] T-RUN-PTH-20: accepts a path under HOME/.config'
          When call normalize_path '${HOME}/.config/x'
          The status should be success
          The output should eq "/c/home/u/.config/x"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-01-06] - rejects a path outside the allowed directories"
        It '[Error] T-RUN-PTH-21: rejects a path directly under HOME other than .config'
          When call normalize_path '${HOME}/.ssh'
          The status should be failure
          The output should eq ""
          The stderr should eq 'Error: path not accessible: ${HOME}/.ssh'
        End

        It "[Error] T-RUN-PTH-22: --allow replaces the default directories"
          When call normalize_path 'scripts' --allow '/etc'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: scripts"
        End
      End

      Describe "Then: [T-01-07] - rejects invalid arguments"
        It "[Error] T-RUN-PTH-23: rejects --allow without a value"
          When call normalize_path 'scripts' --allow
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid argument: --allow"
        End

        It "[Error] T-RUN-PTH-24: rejects a directory given without --allow"
          When call normalize_path '/etc/x' '/etc'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid argument: /etc"
        End

        It "[Error] T-RUN-PTH-25: rejects an extra argument after --allow and its directory"
          When call normalize_path '/etc/x' --allow '/etc' '/opt'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid argument: /opt"
        End
      End

      Describe "Then: [T-01-08] - holds at the limits of the allowed directories"
        It "[Edge] T-RUN-PTH-26: allows nothing for an empty --allow value"
          When call normalize_path 'scripts' --allow ''
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: scripts"
        End

        It "[Edge] T-RUN-PTH-27: rejects a sibling directory sharing the first part of the name"
          When call normalize_path '/c/projX' --allow '/c/proj'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/projX"
        End
      End

      Describe 'Then: [T-01-09] - accepts a Windows short name with "~" in the middle of a name'
        It '[Normal] T-RUN-PTH-28: accepts a short directory name in a Windows path'
          When call normalize_path 'W:\temp\RUNNER~1\x'
          The status should be success
          The output should eq "/w/temp/RUNNER~1/x"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-29: accepts a short file name with an extension'
          When call normalize_path 'ABCDEF~1.TXT'
          The status should be success
          The output should eq "/c/proj/ABCDEF~1.TXT"
          The stderr should eq ""
        End
      End

      Describe 'Then: [T-01-10] - accepts "~" as the last character of a name'
        It '[Edge] T-RUN-PTH-30: accepts a name ending with "~"'
          When call normalize_path 'backup~'
          The status should be success
          The output should eq "/c/proj/backup~"
          The stderr should eq ""
        End
      End

      Describe 'Then: [T-01-11] - rejects a name starting with "~"'
        It '[Error] T-RUN-PTH-31: rejects "~" alone'
          When call normalize_path '~'
          The status should be failure
          The output should eq ""
          The stderr should eq 'Error: invalid path: ~'
        End

        It '[Error] T-RUN-PTH-32: rejects "~user" as a directory name'
          When call normalize_path '~user/x'
          The status should be failure
          The output should eq ""
          The stderr should eq 'Error: invalid path: ~user/x'
        End

        It '[Error] T-RUN-PTH-33: rejects "~" at the start of a later name'
          When call normalize_path 'a/~b'
          The status should be failure
          The output should eq ""
          The stderr should eq 'Error: invalid path: a/~b'
        End
      End

      Describe 'Then: [T-01-12] - rejects a non-ASCII name holding "~"'
        It '[Edge] T-RUN-PTH-34: rejects a non-ASCII letter before "~"'
          When call normalize_path $'a/\xc3\xa9~1'
          The status should be failure
          The output should eq ""
          The stderr should eq $'Error: invalid path: a/\xc3\xa9~1'
        End
      End
    End
  End

  Describe "Given: PATH_ENVIRON is empty"
    BeforeEach 'clear_path_environ'

    Describe "When: init_path_environ is called"
      Describe "Then: [T-02-01] - stores the values in the bash form"
        It "[Normal] T-RUN-PTH-11: stores a variable under its own name"
          TEMP='W:\temp'
          When call init_path_environ
          The status should be success
          The value "${PATH_ENVIRON[TEMP]}" should eq "/w/temp"
        End

        It "[Normal] T-RUN-PTH-12: stores PROJECT_ROOT as ProjectRoot"
          PROJECT_ROOT='C:\proj'
          When call init_path_environ
          The status should be success
          The value "${PATH_ENVIRON[ProjectRoot]}" should eq "/c/proj"
        End
      End

      Describe "Then: [T-02-02] - leaves out a value that is not usable"
        It "[Error] T-RUN-PTH-13: does not store a relative value"
          TEMP='rel/dir'
          When call init_path_environ
          The status should be success
          The value "${PATH_ENVIRON[TEMP]+set}" should eq ""
        End
      End

      Describe "Then: [T-02-03] - leaves out an empty value"
        It "[Edge] T-RUN-PTH-14: does not store an empty value"
          TEMP=''
          When call init_path_environ
          The status should be success
          The value "${PATH_ENVIRON[TEMP]+set}" should eq ""
        End
      End
    End
  End

  Describe "Given: an earlier call has stored TEMP"
    Describe "When: init_path_environ is called again with TEMP empty"
      Describe "Then: [T-02-04] - keeps no entry of the earlier call"
        It "[Edge] T-RUN-PTH-15: removes the TEMP entry"
          TEMP='/w/temp'
          init_path_environ
          TEMP=''
          When call init_path_environ
          The status should be success
          The value "${PATH_ENVIRON[TEMP]+set}" should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash"
    Describe "When: convert_drive_letter is called with a drive letter path"
      Describe "Then: [T-03-01] - prints the drive part as /<letter>"
        Parameters
          "01" "uppercase drive under MINGW" 'C:/x' "$_GITBASH_S" "/c/x"
          "02" "lowercase drive under MINGW" 'c:/x' "$_GITBASH_S" "/c/x"
          "03" "uppercase drive under MSYS" 'D:/x' 'MSYS_NT-10.0-26300' "/d/x"
        End

        It "[Normal] T-RUN-PTH-35-$1: $2"
          When call convert_drive_letter "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a path that is not normalized"
      Describe "Then: [T-03-02] - keeps everything after X: as is"
        Parameters
          "01" "backslash after the drive" 'C:\x' '/c\x'
          "02" "case, repeated and trailing /" 'C:/Dir//a/' '/c/Dir//a/'
        End

        It "[Edge] T-RUN-PTH-36-$1: $2"
          When call convert_drive_letter "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a path without a drive letter prefix"
      Describe "Then: [T-03-09] - prints the path unchanged"
        Parameters
          "01" "a bare drive" 'C:'
          "02" "a drive with no separator" 'C:x'
          "03" "a POSIX absolute path" '/c/x'
          "04" "a relative path" 'sub/a.md'
          "05" "a non-ASCII letter before :/" 'é:/x'
        End

        It "[Edge] T-RUN-PTH-46-$1: $2"
          When call convert_drive_letter "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$3"
        End
      End
    End

    Describe "When: convert_drive_letter is called with an empty path"
      Describe "Then: [T-03-11] - prints an empty string"
        It "[Error] T-RUN-PTH-48: empty path"
          When call convert_drive_letter "" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: convert_drive_letter is called with a drive root"
      Describe "Then: [T-03-12] - converts the drive root"
        It "[Edge] T-RUN-PTH-49: C:/ becomes /c/"
          When call convert_drive_letter 'C:/' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "/c/"
        End
      End
    End
  End

  Describe "Given: the uname values of WSL"
    Describe "When: convert_drive_letter is called with a drive letter path"
      Describe "Then: [T-03-03] - prints the drive part under the mount root"
        Parameters
          "01" "default mount root" 'C:/x' "/mnt/c/x"
          "02" "keeps the backslash" 'C:\x' '/mnt/c\x'
        End

        It "[Normal] T-RUN-PTH-37-$1: $2"
          When call convert_drive_letter "$3" "Linux" "$_WSL_R"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    # Kept apart from the table above: Parameters repeat every example of their block
    Describe "When: convert_drive_letter is called with a mount root"
      Describe "Then: [T-03-03] - prints the drive part under the mount root"
        It "[Normal] T-RUN-PTH-38: puts the drive part under the given mount root"
          When call convert_drive_letter 'C:/x' "Linux" "$_WSL_R" '/win'
          The status should be success
          The output should eq "/win/c/x"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a path without a drive letter prefix"
      Describe "Then: [T-03-10] - prints the path unchanged"
        Parameters
          "01" "a bare drive" 'C:'
          "02" "a drive with no separator" 'C:x'
          "03" "a POSIX absolute path" '/c/x'
          "04" "a relative path" 'sub/a.md'
        End

        It "[Edge] T-RUN-PTH-47-$1: $2"
          When call convert_drive_letter "$3" "Linux" "$_WSL_R"
          The status should be success
          The output should eq "$3"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a drive root"
      Describe "Then: [T-03-12] - converts the drive root"
        It "[Edge] T-RUN-PTH-50: C:/ becomes /mnt/c/"
          When call convert_drive_letter 'C:/' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a boundary value of the mount root"
      Describe "Then: [T-03-13] - joins the mount root and the drive with one /"
        Parameters
          "01" "drops the trailing / of the mount root" "/mnt/" "/mnt/c/x"
          "02" "mount root /" "/" "/c/x"
          "03" "an empty mount root means /mnt" "" "/mnt/c/x"
        End

        It "[Edge] T-RUN-PTH-51-$1: $2"
          When call convert_drive_letter 'C:/x' "Linux" "$_WSL_R" "$3"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    Describe "When: convert_drive_letter is called with another letter case"
      Describe "Then: [T-03-04] - ignores the case of the drive letter and of the WSL marker"
        Parameters
          "01" "lowercase drive letter" 'c:/x' "$_WSL_R"
          "02" "Microsoft with a capital M" 'C:/x' '4.4.0-19041-Microsoft'
        End

        It "[Edge] T-RUN-PTH-39-$1: $2"
          When call convert_drive_letter "$3" "Linux" "$4"
          The status should be success
          The output should eq "/mnt/c/x"
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL"
    Describe "When: convert_drive_letter is called with a drive letter path"
      Describe "Then: [T-03-07] - prints the path unchanged"
        Parameters
          "01" "plain Linux"
          "02" "plain Linux with a mount root" '/mnt'
        End

        It "[Normal] T-RUN-PTH-44-$1: $2"
          When call convert_drive_letter 'C:/x' "Linux" "$_PLAIN_R" "${3:-}"
          The status should be success
          The output should eq "C:/x"
        End
      End
    End

    Describe "When: convert_drive_letter is called at the limits of the shell detection"
      Describe "Then: [T-03-08] - does not treat Cygwin as Git Bash"
        It "[Edge] T-RUN-PTH-45: prints the path unchanged under Cygwin"
          When call convert_drive_letter 'C:/x' 'CYGWIN_NT-10.0' '3.5.4-1.x86_64'
          The status should be success
          The output should eq "C:/x"
        End
      End
    End
  End

  Describe "Given: the uname values are omitted or empty"
    BeforeEach 'stub_uname'

    Describe "When: convert_drive_letter is called with only a path"
      Describe "Then: [T-03-05] - converts for the shell that uname reports"
        Parameters
          "01" "Git Bash" "$_GITBASH_S" "$_GITBASH_R" "/c/x"
          "02" "WSL" "Linux" "$_WSL_R" "/mnt/c/x"
          "03" "another shell" "Linux" "$_PLAIN_R" "C:/x"
        End

        It "[Normal] T-RUN-PTH-40-$1: detects $2 by uname"
          STUB_UNAME_S="$3"
          STUB_UNAME_R="$4"
          When call convert_drive_letter 'C:/x'
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: convert_drive_letter is called without the uname -r value"
      Describe "Then: [T-03-05] - takes only uname -r from uname"
        It "[Normal] T-RUN-PTH-41: keeps the given uname -s and asks uname -r"
          STUB_UNAME_S="$_GITBASH_S"
          STUB_UNAME_R="$_WSL_R"
          When call convert_drive_letter 'C:/x' "Linux"
          The status should be success
          The output should eq "/mnt/c/x"
        End
      End
    End

    Describe "When: convert_drive_letter is called with empty uname values"
      Describe "Then: [T-03-06] - takes the empty values from uname"
        Parameters
          "01" "Git Bash" "$_GITBASH_S" "$_GITBASH_R" "/c/x"
          "02" "WSL" "Linux" "$_WSL_R" "/mnt/c/x"
        End

        It "[Edge] T-RUN-PTH-42-$1: both empty, uname reports $2"
          STUB_UNAME_S="$3"
          STUB_UNAME_R="$4"
          When call convert_drive_letter 'C:/x' "" ""
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: convert_drive_letter is called with one empty uname value"
      Describe "Then: [T-03-06] - takes only the empty value from uname"
        Parameters
          "01" "empty uname -s is asked" "" "$_WSL_R" "$_GITBASH_S" "$_PLAIN_R" "/c/x"
          "02" "the given uname -r is used" "" "$_WSL_R" "Linux" "$_PLAIN_R" "/mnt/c/x"
          "03" "empty uname -r is asked" "Linux" "" "$_GITBASH_S" "$_WSL_R" "/mnt/c/x"
        End

        It "[Edge] T-RUN-PTH-43-$1: $2"
          STUB_UNAME_S="$5"
          STUB_UNAME_R="$6"
          When call convert_drive_letter 'C:/x' "$3" "$4"
          The status should be success
          The output should eq "$7"
        End
      End
    End
  End
End

# to_shell_path prints a path with "/" only, its drive letter in the form of the current shell.
# It rejects nothing and processes strings only.
Describe "T-RUN-TSP: to_shell_path"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  Describe "Given: the uname values of Git Bash"
    Describe "When: to_shell_path is called with a drive letter path"
      Describe "Then: [T-04-01] - prints /<letter>/... with / only"
        Parameters
          "01" "backslashes under MINGW" 'C:\Users\u\a.md' "$_GITBASH_S" "/c/Users/u/a.md"
          "02" "forward slashes under MSYS" 'C:/Users/u/a.md' "MSYS_NT-10.0-26300" "/c/Users/u/a.md"
          "03" "mixed separators" 'C:\Users/u\a.md' "$_GITBASH_S" "/c/Users/u/a.md"
          "04" "a drive root" 'C:\' "$_GITBASH_S" "/c/"
        End

        It "[Normal] T-RUN-TSP-01-$1: $2"
          When call to_shell_path "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: to_shell_path is called with a path without a drive letter prefix"
      Describe "Then: [T-04-02] - changes only the separators"
        Parameters
          "01" "a relative path stays relative" '..\dir\a.md' "../dir/a.md"
          "02" "a POSIX absolute path" '/usr\local' "/usr/local"
          "03" "a bare drive" 'C:' "C:"
          "04" "a drive with no separator" 'C:x' "C:x"
          "05" "a non-ASCII letter before :/" 'é:\x' "é:/x"
          "06" "a UNC path" '\\server\share' "//server/share"
        End

        It "[Edge] T-RUN-TSP-02-$1: $2"
          When call to_shell_path "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    Describe "When: to_shell_path is called with a drive letter path holding dots, unusual names or a missing directory"
      Describe "Then: [T-04-03] - keeps the rest of the path and rejects nothing"
        Parameters
          "01" "each . .. // and trailing / stays" 'C:\a\.\..\\b\' "$_GITBASH_S" "/c/a/./..//b/"
          "02" "spaces and parentheses are kept" 'C:\Users\a (b)\x' "$_GITBASH_S" "/c/Users/a (b)/x"
          "03" "non-ASCII names are kept" 'C:\Users\ユーザー\資料' "$_GITBASH_S" "/c/Users/ユーザー/資料"
          "04" "a path climbing out with .. under MSYS" 'C:\work\..\..\etc' "MSYS_NT-10.0-26300" "/c/work/../../etc"
          "05" "a directory that does not exist" 'C:\no-such-deckrd-dir\x' "$_GITBASH_S" "/c/no-such-deckrd-dir/x"
        End

        It "[Edge] T-RUN-TSP-03-$1: $2"
          When call to_shell_path "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_shell_path is called with an empty path"
      Describe "Then: [T-04-04] - prints an empty line"
        It "[Error] T-RUN-TSP-04: an empty path is not rejected"
          When call to_shell_path '' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The entire output should eq $'\n'
        End
      End
    End

    Describe "When: to_shell_path is called with a literal variable name that is set"
      Describe "Then: [T-04-05] - does not expand or interpret the characters"
        It "[Edge] T-RUN-TSP-05: \${HOME} stays literal"
          When call to_shell_path 'C:\a\${HOME}' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '/c/a/${HOME}'
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_shell_path is called with a glob pattern in a directory that has files"
      setup_glob_dir() {
        FIXTURE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")"
        : >"${FIXTURE_DIR}/a.md"
      }
      cleanup_glob_dir() {
        rm -rf "${FIXTURE_DIR}"
      }
      # Run to_shell_path with the fixture directory as the current directory
      to_shell_path_in_fixture() {
        (cd "${FIXTURE_DIR}" && to_shell_path "$@")
      }
      BeforeEach 'setup_glob_dir'
      AfterEach 'cleanup_glob_dir'

      Describe "Then: [T-04-05] - does not expand or interpret the characters"
        It "[Edge] T-RUN-TSP-06: * stays literal"
          When call to_shell_path_in_fixture '*' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '*'
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_shell_path is called with shell special characters"
      Describe "Then: [T-04-05] - does not expand or interpret the characters"
        It "[Edge] T-RUN-TSP-07: ; & \$() ' stay literal"
          When call to_shell_path 'C:\a;b&c$(d)'\''e' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '/c/a;b&c$(d)'\''e'
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of WSL"
    Describe "When: to_shell_path is called with a drive letter path"
      Describe "Then: [T-04-06] - prints the drive part under the mount root"
        It "[Normal] T-RUN-TSP-08: the default mount root is /mnt"
          When call to_shell_path 'C:\Users\u\a.md' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/Users/u/a.md"
        End
      End
    End

    Describe "When: to_shell_path is called with a mount root"
      Describe "Then: [T-04-06] - prints the drive part under the mount root"
        It "[Normal] T-RUN-TSP-09: the fourth argument changes the mount root"
          When call to_shell_path 'C:/Users/u/a.md' "Linux" "$_WSL_R" "/win"
          The status should be success
          The output should eq "/win/c/Users/u/a.md"
        End
      End
    End

    Describe "When: to_shell_path is called with a drive root"
      Describe "Then: [T-04-06] - prints the drive part under the mount root"
        It "[Edge] T-RUN-TSP-10: a drive root under the default mount root"
          When call to_shell_path 'C:\' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/"
        End
      End
    End
  End

  Describe "Given: the uname values are omitted or empty"
    BeforeEach 'stub_uname'

    Describe "When: to_shell_path is called with only a path"
      Describe "Then: [T-04-07] - takes the uname values from uname"
        Parameters
          "01" "Git Bash" "$_GITBASH_S" "$_GITBASH_R" "/c/Users/u/a.md"
          "02" "WSL" "Linux" "$_WSL_R" "/mnt/c/Users/u/a.md"
        End

        It "[Normal] T-RUN-TSP-11-$1: detects $2 by uname"
          STUB_UNAME_S="$3"
          STUB_UNAME_R="$4"
          When call to_shell_path 'C:\Users\u\a.md'
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: to_shell_path is called with empty uname values"
      Describe "Then: [T-04-07] - takes the uname values from uname"
        It "[Edge] T-RUN-TSP-12: both empty, uname reports WSL"
          STUB_UNAME_S="Linux"
          STUB_UNAME_R="$_WSL_R"
          When call to_shell_path 'C:\Users\u\a.md' "" ""
          The status should be success
          The output should eq "/mnt/c/Users/u/a.md"
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL"
    Describe "When: to_shell_path is called with a drive letter path"
      Describe "Then: [T-04-08] - keeps the drive letter and turns \\ into /"
        Parameters
          "01" "plain Linux" "Linux" "$_PLAIN_R"
          "02" "Darwin" "Darwin" "23.6.0"
        End

        It "[Edge] T-RUN-TSP-13-$1: $2"
          When call to_shell_path 'C:\dir\a.md' "$3" "$4"
          The status should be success
          The output should eq "C:/dir/a.md"
        End
      End
    End

    Describe "When: to_shell_path is called with a mount root"
      Describe "Then: [T-04-08] - keeps the drive letter and turns \\ into /"
        It "[Edge] T-RUN-TSP-14: a mount root given on plain Linux"
          When call to_shell_path 'C:\dir\a.md' "Linux" "$_PLAIN_R" "/mnt"
          The status should be success
          The output should eq "C:/dir/a.md"
        End
      End
    End
  End
End
