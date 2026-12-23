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
          When call normalize_path 'W:\temp\ATSUSH~1\x'
          The status should be success
          The output should eq "/w/temp/ATSUSH~1/x"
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
End
