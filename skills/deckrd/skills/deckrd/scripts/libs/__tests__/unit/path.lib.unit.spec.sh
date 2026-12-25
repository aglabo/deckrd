#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.unit.spec.sh
# @(#) : BDD unit tests for the path.lib.sh path library
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

_LIB="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/path.lib.sh"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

Describe "T-LIB-NPTH: normalize_path"
  Include "${_LIB}"

  Describe "Given: allowed_dir is a directory"
    Describe "When: normalize_path is called with a path under allowed_dir"
      Describe "Then: [T-01-01] - prints the normalized path"
        Parameters
          "01" "relative path" "sub/a.md" "/base/dir" "/base/dir/sub/a.md"
          "02" "/... path" "/base/dir/a.md" "/base/dir" "/base/dir/a.md"
          "03" "X:/ path" "C:/base/dir/a.md" "C:/base/dir" "C:/base/dir/a.md"
          "04" "backslashes" 'C:\base\dir\a.md' "C:/base/dir" "C:/base/dir/a.md"
          "05" ". and .. in the path" "./x/../sub/./a.md" "/base/dir" "/base/dir/sub/a.md"
          "06" "unnormalized allowed_dir" "a.md" 'C:\base\x\..\.\dir' "C:/base/dir/a.md"
        End

        It "[Normal] T-LIB-NPTH-01-$1: $2"
          When call normalize_path "$3" "$4"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: normalize_path is called with a path not strictly under allowed_dir"
      Describe "Then: [T-01-02] - rejects the path"
        Parameters
          "01" "allowed_dir itself" "."
          "02" "a sibling sharing the prefix" "/base/dir-other/a.md"
          "03" "an absolute path outside" "/etc/passwd"
          "04" ".. escaping allowed_dir" "sub/../../a.md"
        End

        It "[Error] T-LIB-NPTH-02-$1: rejects $2"
          When call normalize_path "$3" "/base/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: $3"
        End
      End
    End
  End

  Describe "Given: allowed_dir is relative or empty"
    Describe "When: normalize_path is called"
      Describe "Then: [T-01-02] - rejects allowed_dir"
        Parameters
          "01" "a relative" "rel/dir"
          "02" "an empty" ""
        End

        It "[Error] T-LIB-NPTH-03-$1: rejects $2 allowed_dir"
          When call normalize_path "a.md" "$3"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: allowed directory is not absolute: $3"
        End
      End
    End
  End

  Describe "Given: a path at the boundary of what normalize_path checks"
    Describe "When: normalize_path is called"
      Describe "Then: [T-01-03] - rejects an empty path"
        It "[Edge] T-LIB-NPTH-04: rejects an empty path as allowed_dir itself"
          When call normalize_path "" "/base/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: "
        End
      End

      Describe "Then: [T-01-03] - keeps what it does not check or expand"
        It "[Edge] T-LIB-NPTH-05: does not expand \${NAME}"
          When call normalize_path '${HOME}/a.md' "/base/dir"
          The status should be success
          The output should eq '/base/dir/${HOME}/a.md'
        End

        It "[Edge] T-LIB-NPTH-06: keeps any name characters and expands no glob"
          When call normalize_path "a b/(x)*.md" "/base/dir"
          The status should be success
          The output should eq "/base/dir/a b/(x)*.md"
        End
      End
    End
  End

  Describe "Given: a symlink under allowed_dir that points outside it"
    # Make <fixture>/dir/link -> <fixture>/outside
    setup_link() {
      FIXTURE_DIR=$(make_spec_tmpdir)
      mkdir "${FIXTURE_DIR}/dir" "${FIXTURE_DIR}/outside"
      ln -s "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/dir/link" 2>/dev/null || true
    }
    cleanup_link() {
      rm -rf "${FIXTURE_DIR}"
    }
    # Succeed when setup_link could not make a real symlink (ln -s may copy instead)
    no_symlink() {
      [ ! -L "${FIXTURE_DIR}/dir/link" ]
    }
    BeforeEach 'setup_link'
    AfterEach 'cleanup_link'

    Describe "When: normalize_path is called with a path through the symlink"
      Describe "Then: [T-01-03] - does not follow the symlink"
        It "[Edge] T-LIB-NPTH-07: keeps the link name in the result"
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "link/a.md" "${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "${FIXTURE_DIR}/dir/link/a.md"
        End
      End
    End
  End
End

Describe "T-LIB-CVDL: convert_drive_letter"
  Include "${_LIB}"

  # uname values shared by the cases below
  _GITBASH_S="MINGW64_NT-10.0-26300"
  _GITBASH_R="3.6.5-1.x86_64"
  _WSL_R="5.15.153.1-microsoft-standard-WSL2"
  _PLAIN_R="6.8.0-45-generic"

  Describe "Given: the uname values of Git Bash"
    Describe "When: convert_drive_letter is called with a drive letter path"
      Describe "Then: [T-01-01] - prints the drive part as /<letter>"
        Parameters
          "01" "uppercase drive under MINGW" 'C:/x' "$_GITBASH_S" "/c/x"
          "02" "lowercase drive under MINGW" 'c:/x' "$_GITBASH_S" "/c/x"
          "03" "uppercase drive under MSYS" 'D:/x' "MSYS_NT-10.0-26300" "/d/x"
          "04" "backslash after the drive" 'C:\x' "$_GITBASH_S" '/c\x'
        End

        It "[Normal] T-LIB-CVDL-01-$1: $2"
          When call convert_drive_letter "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a path that is not normalized"
      Describe "Then: [T-01-02] - keeps everything after X: as is"
        It "[Edge] T-LIB-CVDL-02: keeps case, repeated and trailing /"
          When call convert_drive_letter 'C:/Dir//a/' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '/c/Dir//a/'
        End
      End
    End

    Describe "When: convert_drive_letter is called with a path without a drive letter prefix"
      Describe "Then: [T-01-01] - prints the path unchanged"
        Parameters
          "01" "a bare drive" 'C:'
          "02" "a drive with no separator" 'C:x'
          "03" "a POSIX absolute path" '/c/x'
          "04" "a relative path" 'sub/a.md'
          "05" "a non-ASCII letter before :/" 'é:/x'
        End

        It "[Edge] T-LIB-CVDL-08-$1: $2"
          When call convert_drive_letter "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$3"
        End
      End
    End

    Describe "When: convert_drive_letter is called with an empty path"
      Describe "Then: [T-01-01] - prints an empty string"
        It "[Error] T-LIB-CVDL-10: empty path"
          When call convert_drive_letter "" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: convert_drive_letter is called with a drive root"
      Describe "Then: [T-01-02] - converts the drive root"
        It "[Edge] T-LIB-CVDL-11: C:/ becomes /c/"
          When call convert_drive_letter "C:/" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "/c/"
        End
      End
    End
  End

  Describe "Given: the uname values of WSL"
    Describe "When: convert_drive_letter is called with a drive letter path"
      Describe "Then: [T-01-01] - prints the drive part under the mount root"
        Parameters
          "01" "uppercase drive under /mnt" 'C:/x' "/mnt/c/x"
          "02" "lowercase drive under /mnt" 'c:/x' "/mnt/c/x"
        End

        It "[Normal] T-LIB-CVDL-03-$1: $2"
          When call convert_drive_letter "$3" "Linux" "$_WSL_R"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a mount root"
      Describe "Then: [T-01-01] - prints the drive part under the given mount root"
        It "[Normal] T-LIB-CVDL-03-03: the fourth argument changes the mount root"
          When call convert_drive_letter 'C:/x' "Linux" "$_WSL_R" "/win"
          The status should be success
          The output should eq "/win/c/x"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a variation of the separator or of uname -r"
      Describe "Then: [T-01-02] - converts only the drive part"
        Parameters
          "01" "backslash after the drive" 'C:\x' "$_WSL_R" '/mnt/c\x'
          "02" "Microsoft in uppercase is WSL" 'C:/x' "4.4.0-19041-Microsoft" "/mnt/c/x"
        End

        It "[Edge] T-LIB-CVDL-04-$1: $2"
          When call convert_drive_letter "$3" "Linux" "$4"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a path without a drive letter prefix"
      Describe "Then: [T-01-02] - prints the path unchanged"
        Parameters
          "01" "a bare drive" 'C:'
          "02" "a drive with no separator" 'C:x'
          "03" "a POSIX absolute path" '/c/x'
          "04" "a relative path" 'sub/a.md'
        End

        It "[Edge] T-LIB-CVDL-09-$1: $2"
          When call convert_drive_letter "$3" "Linux" "$_WSL_R"
          The status should be success
          The output should eq "$3"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a drive root"
      Describe "Then: [T-01-02] - converts the drive root"
        It "[Edge] T-LIB-CVDL-12: C:/ becomes /mnt/c/"
          When call convert_drive_letter "C:/" "Linux" "$_WSL_R" "/mnt"
          The status should be success
          The output should eq "/mnt/c/"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a boundary value of the mount root"
      Describe "Then: [T-01-03] - joins the mount root and the drive with one /"
        Parameters
          "01" "drops the trailing / of the mount root" "/mnt/" "/mnt/c/x"
          "02" "mount root /" "/" "/c/x"
          "03" "an empty mount root means /mnt" "" "/mnt/c/x"
        End

        It "[Edge] T-LIB-CVDL-13-$1: $2"
          When call convert_drive_letter "C:/x" "Linux" "$_WSL_R" "$3"
          The status should be success
          The output should eq "$4"
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL"
    Describe "When: convert_drive_letter is called with a drive letter path"
      Describe "Then: [T-01-01] - prints the path unchanged"
        It "[Normal] T-LIB-CVDL-06: plain Linux"
          When call convert_drive_letter "C:/x" "Linux" "$_PLAIN_R"
          The status should be success
          The output should eq "C:/x"
        End
      End
    End

    Describe "When: convert_drive_letter is called at the limits of the shell detection"
      Describe "Then: [T-01-02] - prints the path unchanged"
        It "[Edge] T-LIB-CVDL-07-01: Cygwin"
          When call convert_drive_letter "C:/x" "CYGWIN_NT-10.0-26100" "3.5.4-1.x86_64"
          The status should be success
          The output should eq "C:/x"
        End

        It "[Edge] T-LIB-CVDL-07-02: a mount root given on plain Linux"
          When call convert_drive_letter "C:/x" "Linux" "$_PLAIN_R" "/mnt"
          The status should be success
          The output should eq "C:/x"
        End
      End
    End
  End

  Describe "Given: the uname values are omitted or empty"
    # Stub of uname: answers -s and -r from STUB_UNAME_S and STUB_UNAME_R
    uname() {
      case $1 in
        -s) printf '%s\n' "$STUB_UNAME_S" ;;
        -r) printf '%s\n' "$STUB_UNAME_R" ;;
      esac
    }

    Describe "When: convert_drive_letter is called with only a path"
      Describe "Then: [T-01-01] - converts for the shell that uname reports"
        Parameters
          "01" "Git Bash" "$_GITBASH_S" "$_GITBASH_R" "/c/x"
          "02" "WSL" "Linux" "$_WSL_R" "/mnt/c/x"
          "03" "another shell" "Linux" "$_PLAIN_R" "C:/x"
        End

        It "[Normal] T-LIB-CVDL-05-$1: detects $2 by uname"
          STUB_UNAME_S="$3"
          STUB_UNAME_R="$4"
          When call convert_drive_letter "C:/x"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: convert_drive_letter is called without the uname -r value"
      Describe "Then: [T-01-01] - takes only uname -r from uname"
        It "[Normal] T-LIB-CVDL-14: keeps the given uname -s and asks uname -r"
          STUB_UNAME_S="$_GITBASH_S"
          STUB_UNAME_R="$_WSL_R"
          When call convert_drive_letter "C:/x" "Linux"
          The status should be success
          The output should eq "/mnt/c/x"
        End
      End
    End

    Describe "When: convert_drive_letter is called with empty uname values"
      Describe "Then: [T-01-01] - takes the empty values from uname"
        Parameters
          "01" "Git Bash" "$_GITBASH_S" "$_GITBASH_R" "/c/x"
          "02" "WSL" "Linux" "$_WSL_R" "/mnt/c/x"
        End

        It "[Edge] T-LIB-CVDL-15-$1: both empty, uname reports $2"
          STUB_UNAME_S="$3"
          STUB_UNAME_R="$4"
          When call convert_drive_letter "C:/x" "" ""
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: convert_drive_letter is called with one empty uname value"
      Describe "Then: [T-01-01] - takes only the empty value from uname"
        Parameters
          "01" "empty uname -s is asked" "" "$_WSL_R" "$_GITBASH_S" "$_PLAIN_R" "/c/x"
          "02" "the given uname -r is used" "" "$_WSL_R" "Linux" "$_PLAIN_R" "/mnt/c/x"
          "03" "the given uname -s is used" "Linux" "" "$_GITBASH_S" "$_WSL_R" "/mnt/c/x"
        End

        It "[Edge] T-LIB-CVDL-16-$1: $2"
          STUB_UNAME_S="$5"
          STUB_UNAME_R="$6"
          When call convert_drive_letter "C:/x" "$3" "$4"
          The status should be success
          The output should eq "$7"
        End
      End
    End
  End
End

# to_shell_path prints a path with "/" only, its drive letter in the form of the current shell.
# It rejects nothing and processes strings only.
Describe "T-LIB-TSP: to_shell_path"
  Include "${_LIB}"

  # uname values shared by the cases below
  _GITBASH_S="MINGW64_NT-10.0-26300"
  _GITBASH_R="3.6.5-1.x86_64"
  _WSL_R="5.15.153.1-microsoft-standard-WSL2"
  _PLAIN_R="6.8.0-45-generic"
  # Git Bash values of another Windows build, used by the cases on kept names and characters
  _GITBASH_S_26100="MINGW64_NT-10.0-26100"
  _GITBASH_R_26100="3.5.4-1.x86_64"

  Describe "Given: the uname values of Git Bash"
    Describe "When: to_shell_path is called with a drive letter path"
      Describe "Then: [T-01-01] - prints /<letter>/... with / only"
        Parameters
          "01" "backslashes under MINGW" 'C:\Users\u\a.md' "$_GITBASH_S" "/c/Users/u/a.md"
          "02" "forward slashes under MSYS" 'C:/Users/u/a.md' "MSYS_NT-10.0-26300" "/c/Users/u/a.md"
          "03" "mixed separators" 'C:\Users/u\a.md' "$_GITBASH_S" "/c/Users/u/a.md"
          "04" "a drive root" 'C:\' "$_GITBASH_S" "/c/"
        End

        It "[Normal] T-LIB-TSP-01-$1: $2"
          When call to_shell_path "$3" "$4" "$_GITBASH_R"
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: to_shell_path is called with a path without a drive letter prefix"
      Describe "Then: [T-01-02] - changes only the separators"
        Parameters
          "01" "a relative path stays relative" 'sub\a.md' "sub/a.md"
          "02" "a POSIX absolute path" '/usr\local' "/usr/local"
          "03" "a bare drive" 'C:' "C:"
          "04" "a drive with no separator" 'C:x' "C:x"
          "05" "a non-ASCII letter before :/" 'é:\x' "é:/x"
          "06" "a UNC path" '\\server\share' "//server/share"
        End

        It "[Edge] T-LIB-TSP-02-$1: $2"
          When call to_shell_path "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    Describe "When: to_shell_path is called with a drive letter path holding dots, unusual names or a missing directory"
      Describe "Then: [T-01-03] - keeps the rest of the path and rejects nothing"
        Parameters
          "01" "each . .. // and trailing / stays" 'C:\a\.\b\..\\c\' "$_GITBASH_S_26100" "/c/a/./b/..//c/"
          "02" "spaces and parentheses are kept" 'C:\Users\a (b)\x' "$_GITBASH_S_26100" "/c/Users/a (b)/x"
          "03" "non-ASCII names are kept" 'C:\Users\ユーザー\資料' "$_GITBASH_S_26100" "/c/Users/ユーザー/資料"
          "04" "a path climbing out with .. under MSYS" 'C:\work\..\..\etc' "MSYS_NT-10.0-26100" "/c/work/../../etc"
          "05" "a directory that does not exist" 'C:\no-such-deckrd-dir\x' "$_GITBASH_S_26100" "/c/no-such-deckrd-dir/x"
        End

        It "[Edge] T-LIB-TSP-03-$1: $2"
          When call to_shell_path "$3" "$4" "$_GITBASH_R_26100"
          The status should be success
          The output should eq "$5"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_shell_path is called with an empty path"
      Describe "Then: [T-01-04] - prints an empty line"
        It "[Error] T-LIB-TSP-04: an empty path is not rejected"
          When call to_shell_path '' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The entire output should eq $'\n'
        End
      End
    End

    Describe "When: to_shell_path is called with a literal variable name that is set"
      Describe "Then: [T-01-05] - does not expand or interpret the characters"
        It "[Edge] T-LIB-TSP-05: \${NAME} stays literal"
          NAME="expanded"
          When call to_shell_path 'C:\a\${NAME}\x' "$_GITBASH_S_26100" "$_GITBASH_R_26100"
          The status should be success
          The output should eq '/c/a/${NAME}/x'
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_shell_path is called with a glob pattern or ~ in a directory that has files"
      setup_glob_dir() {
        FIXTURE_DIR=$(make_spec_tmpdir)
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

      Describe "Then: [T-01-05] - does not expand or interpret the characters"
        Parameters
          "01" "*" '*'
          "02" "?" '?.md'
          "03" "~" '~'
        End

        It "[Edge] T-LIB-TSP-06-$1: $2 stays literal"
          When call to_shell_path_in_fixture "$3" "$_GITBASH_S_26100" "$_GITBASH_R_26100"
          The status should be success
          The output should eq "$3"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_shell_path is called with shell special characters"
      Describe "Then: [T-01-05] - does not expand or interpret the characters"
        It "[Edge] T-LIB-TSP-07: ; & \$() ' stay literal"
          When call to_shell_path 'C:\a;b&c$(d)'\''e' "$_GITBASH_S_26100" "$_GITBASH_R_26100"
          The status should be success
          The output should eq '/c/a;b&c$(d)'\''e'
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of WSL"
    Describe "When: to_shell_path is called with a drive letter path"
      Describe "Then: [T-01-06] - prints the drive part under the mount root"
        It "[Normal] T-LIB-TSP-08: the default mount root is /mnt"
          When call to_shell_path 'C:\Users\u\a.md' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/Users/u/a.md"
        End
      End
    End

    Describe "When: to_shell_path is called with a mount root"
      Describe "Then: [T-01-06] - prints the drive part under the mount root"
        It "[Normal] T-LIB-TSP-09: the fourth argument changes the mount root"
          When call to_shell_path 'C:/Users/u/a.md' "Linux" "$_WSL_R" "/win"
          The status should be success
          The output should eq "/win/c/Users/u/a.md"
        End
      End
    End

    Describe "When: to_shell_path is called with a drive root"
      Describe "Then: [T-01-06] - prints the drive part under the mount root"
        It "[Edge] T-LIB-TSP-10: a drive root under the default mount root"
          When call to_shell_path 'C:\' "Linux" "$_WSL_R"
          The status should be success
          The output should eq "/mnt/c/"
        End
      End
    End
  End

  Describe "Given: the uname values are omitted or empty"
    # Stub of uname: answers -s and -r from STUB_UNAME_S and STUB_UNAME_R
    uname() {
      case $1 in
        -s) printf '%s\n' "$STUB_UNAME_S" ;;
        -r) printf '%s\n' "$STUB_UNAME_R" ;;
      esac
    }

    Describe "When: to_shell_path is called with only a path"
      Describe "Then: [T-01-07] - takes the uname values from uname"
        Parameters
          "01" "Git Bash" "$_GITBASH_S" "$_GITBASH_R" "/c/Users/u/a.md"
          "02" "WSL" "Linux" "$_WSL_R" "/mnt/c/Users/u/a.md"
        End

        It "[Normal] T-LIB-TSP-11-$1: detects $2 by uname"
          STUB_UNAME_S="$3"
          STUB_UNAME_R="$4"
          When call to_shell_path 'C:\Users\u\a.md'
          The status should be success
          The output should eq "$5"
        End
      End
    End

    Describe "When: to_shell_path is called with empty uname values"
      Describe "Then: [T-01-07] - takes the uname values from uname"
        It "[Edge] T-LIB-TSP-12: both empty, uname reports WSL"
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
      Describe "Then: [T-01-08] - keeps the drive letter and turns \\ into /"
        Parameters
          "01" "plain Linux" 'C:\dir\a.md' "Linux" "$_PLAIN_R" "C:/dir/a.md"
          "02" "Darwin" 'C:\dir\a.md' "Darwin" "23.6.0" "C:/dir/a.md"
        End

        It "[Edge] T-LIB-TSP-13-$1: $2"
          When call to_shell_path "$3" "$4" "$5"
          The status should be success
          The output should eq "$6"
        End
      End
    End

    Describe "When: to_shell_path is called with a mount root"
      Describe "Then: [T-01-08] - keeps the drive letter and turns \\ into /"
        It "[Edge] T-LIB-TSP-14: a mount root given on plain Linux"
          When call to_shell_path 'C:\dir\a.md' "Linux" "$_PLAIN_R" "/mnt"
          The status should be success
          The output should eq "C:/dir/a.md"
        End
      End
    End
  End
End
