#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/path.lib.shell.unit.spec.sh
# @(#) : BDD unit tests for convert_drive_letter, _path_detect_shell_env and is_abs_path of path.lib.sh
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- helpers ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- test body ---
# @description convert_drive_letter writes the drive letter of a path in the form of a shell.
#              Scenarios: Git Bash, WSL, other shells, and uname values omitted or empty.
Describe "T-RUN-CDL: convert_drive_letter"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'setup_path_environ'

  Describe "Given: the uname values of Git Bash"
    Describe "When: convert_drive_letter is called with a drive letter path"
      Describe "Then: [T-03-01] - prints the drive part as /<letter>"
        Parameters
          "01" "uppercase drive under MINGW" 'C:/x' "$_GITBASH_S" "/c/x"
          "02" "lowercase drive under MINGW" 'c:/x' "$_GITBASH_S" "/c/x"
          "03" "uppercase drive under MSYS" 'D:/x' 'MSYS_NT-10.0-26300' "/d/x"
        End

        It "[Normal] T-RUN-CDL-01-$1: $2"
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

        It "[Edge] T-RUN-CDL-02-$1: $2"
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

        It "[Edge] T-RUN-CDL-12-$1: $2"
          When call convert_drive_letter "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$3"
        End
      End
    End

    Describe "When: convert_drive_letter is called with an empty path"
      Describe "Then: [T-03-11] - prints an empty string"
        It "[Error] T-RUN-CDL-14: empty path"
          When call convert_drive_letter "" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: convert_drive_letter is called with a drive root"
      Describe "Then: [T-03-12] - converts the drive root"
        It "[Edge] T-RUN-CDL-15: C:/ becomes /c/"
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

        It "[Normal] T-RUN-CDL-03-$1: $2"
          When call convert_drive_letter "$3" "Linux" "$_WSL_R"
          The status should be success
          The output should eq "$4"
        End
      End
    End

    # Kept apart from the table above: Parameters repeat every example of their block
    Describe "When: convert_drive_letter is called with a mount root"
      Describe "Then: [T-03-03] - prints the drive part under the mount root"
        It "[Normal] T-RUN-CDL-04: puts the drive part under the given mount root"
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

        It "[Edge] T-RUN-CDL-13-$1: $2"
          When call convert_drive_letter "$3" "Linux" "$_WSL_R"
          The status should be success
          The output should eq "$3"
        End
      End
    End

    Describe "When: convert_drive_letter is called with a drive root"
      Describe "Then: [T-03-12] - converts the drive root"
        It "[Edge] T-RUN-CDL-16: C:/ becomes /mnt/c/"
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

        It "[Edge] T-RUN-CDL-17-$1: $2"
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

        It "[Edge] T-RUN-CDL-05-$1: $2"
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

        It "[Normal] T-RUN-CDL-10-$1: $2"
          When call convert_drive_letter 'C:/x' "Linux" "$_PLAIN_R" "${3:-}"
          The status should be success
          The output should eq "C:/x"
        End
      End
    End

    Describe "When: convert_drive_letter is called at the limits of the shell detection"
      Describe "Then: [T-03-08] - does not treat Cygwin as Git Bash"
        It "[Edge] T-RUN-CDL-11: prints the path unchanged under Cygwin"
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

        It "[Normal] T-RUN-CDL-06-$1: detects $2 by uname"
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
        It "[Normal] T-RUN-CDL-07: keeps the given uname -s and asks uname -r"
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

        It "[Edge] T-RUN-CDL-08-$1: both empty, uname reports $2"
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

        It "[Edge] T-RUN-CDL-09-$1: $2"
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

# @description _path_detect_shell_env names the shell that the uname values describe.
#              Scenarios: Git Bash, WSL and neither.
Describe "T-RUN-DSE: _path_detect_shell_env"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'setup_path_environ'

  Describe "Given: the uname values of a shell to detect"
    Describe "When: _path_detect_shell_env is called with Git Bash values"
      Describe "Then: [T-03-10] - prints gitbash"
        It "[Normal] T-RUN-DSE-01: detects Git Bash"
          When call _path_detect_shell_env "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "gitbash"
        End
      End
    End

    Describe "When: _path_detect_shell_env is called with WSL values"
      Describe "Then: [T-03-10] - prints wsl"
        It "[Normal] T-RUN-DSE-02: detects WSL"
          When call _path_detect_shell_env "Linux" "$_WSL_R"
          The status should be success
          The output should eq "wsl"
        End
      End
    End

    Describe "When: _path_detect_shell_env is called with plain Linux values"
      Describe "Then: [T-03-10] - prints nothing"
        It "[Edge] T-RUN-DSE-03: detects neither"
          When call _path_detect_shell_env "Linux" "$_PLAIN_R"
          The status should be success
          The output should eq ""
        End
      End
    End
  End
End

# @description is_abs_path tells whether a path is absolute.
#              Scenarios: paths from the root, Windows paths, paths starting with ${NAME}, and relative ones.
Describe "T-RUN-IAP: is_abs_path"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'setup_path_environ'

  Describe "Given: a path to classify as absolute or relative"
    Describe "When: is_abs_path is called with a path from the root"
      Describe "Then: [T-03-14] - accepts it"
        Parameters
          "01" "a bash path" '/c/x'
          "02" "the root" '/'
          "03" "a UNC path" '//server/share'
        End

        It "[Normal] T-RUN-IAP-01-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a Windows path"
      Describe "Then: [T-03-14] - accepts it"
        Parameters
          "01" "a drive letter and /" 'C:/x'
          "02" "a drive letter and a backslash" 'c:\x'
          "03" "a UNC path with backslashes" '\\server\share'
        End

        It "[Normal] T-RUN-IAP-02-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a path starting with ${NAME}"
      Describe "Then: [T-03-14] - accepts it"
        Parameters
          "01" "a variable and a rest" '${HOME}/a'
          "02" "a variable alone" '${ProjectRoot}'
          "03" "a variable and a backslash" '${TEMP}\a'
        End

        It "[Normal] T-RUN-IAP-03-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a relative path"
      Describe "Then: [T-03-15] - rejects it"
        Parameters
          "01" "a relative path" 'a/b'
          "02" "an empty path" ''
          "03" "a drive letter alone" 'C:'
          "04" "a drive relative path" 'C:x'
          "05" "text after the variable" '${HOME}foo'
          "06" "a variable without braces" '$HOME/a'
          "07" "a variable in the middle" 'a/${HOME}'
        End

        It "[Edge] T-RUN-IAP-04-$1: $2"
          When call is_abs_path "$3"
          The status should be failure
          The output should eq ""
        End
      End
    End
  End
End
