#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.environ.unit.spec.sh
# @(#) : BDD unit tests for init_path_environ, _path_resolve_environ and _path_list_environ_dirs of path.lib.sh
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

Describe "T-LIB-IPE: init_path_environ"
  Include "${_LIB}"

  BeforeEach 'setup_path_environ'

  Describe "Given: _PATH_ENVIRON is empty"
    BeforeEach 'clear_path_environ'

    Describe "When: init_path_environ is called with a usable value"
      Describe "Then: [T-01-01] - stores it in the bash form"
        It "[Normal] T-LIB-IPE-12: stores a variable under its own name"
          TEMP='W:\temp'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq "/w/temp"
        End

        It "[Normal] T-LIB-IPE-18: stores TMP"
          TMP=/w/tmp
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TMP]}" should eq "/w/tmp"
        End

        It "[Normal] T-LIB-IPE-19: stores XDG_CONFIG_HOME in the bash form"
          XDG_CONFIG_HOME='C:\xdg'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[XDG_CONFIG_HOME]}" should eq "/c/xdg"
        End

        It "[Normal] T-LIB-IPE-13: stores PROJECT_ROOT as ProjectRoot"
          PROJECT_ROOT='C:\proj'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[ProjectRoot]}" should eq "/c/proj"
        End

        It "[Normal] T-LIB-IPE-17: does not register ScriptRoot"
          SCRIPT_ROOT=/c/proj/runners
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[ScriptRoot]+set}" should eq ""
        End

        It "[Normal] T-LIB-IPE-05: accepts parentheses"
          TEMP='/w/ProgramFiles(x86)'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq '/w/ProgramFiles(x86)'
          The stderr should eq ""
        End

        It '[Normal] T-LIB-IPE-10: registers a directory name holding "@"'
          TEMP='/w/node_modules/@types'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq '/w/node_modules/@types'
          The stderr should eq ""
        End

      End

      Describe "Then: [T-01-01] - stores every allow-listed character"
        Parameters
          "01" "of every class" '/w/Az09+_.~:()@-/x' '/w/Az09+_.~:()@-/x'
          "02" 'after "\" and drive conversion' 'W:\a_b+1.~(x)\@y-z' '/w/a_b+1.~(x)/@y-z'
        End

        It "[Normal] T-LIB-IPE-21-$1: accepts allow-listed characters $2"
          TEMP="$3"
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq "$4"
          The stderr should eq ""
        End
      End
    End

    Describe "When: init_path_environ is called with an unusable value"
      Describe "Then: [T-01-02] - fails with the name of the variable"
        It "[Error] T-LIB-IPE-01-01: rejects a trailing newline"
          TEMP="/w/temp"$'\n'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-LIB-IPE-01-02: rejects a newline inside"
          TEMP="/w/a"$'\n'"/b"
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-LIB-IPE-01-03: rejects a tab"
          TEMP="/w/a"$'\t'"b"
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-LIB-IPE-01-04: rejects DEL"
          TEMP="/w/a"$'\177'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It '[Error] T-LIB-IPE-02-01: rejects a "/./" segment'
          TEMP='/w/./temp'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It '[Error] T-LIB-IPE-02-02: rejects a "/../" segment'
          TEMP='/w/../temp'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It '[Error] T-LIB-IPE-02-03: rejects a trailing "/."'
          TEMP='/w/temp/.'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It '[Error] T-LIB-IPE-02-04: rejects a trailing "/.."'
          TEMP='/w/temp/..'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It '[Error] T-LIB-IPE-02-05: rejects ".." between backslashes of a drive path'
          TEMP='W:\a\..\temp'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-LIB-IPE-03: reports a relative PROJECT_ROOT as ProjectRoot"
          PROJECT_ROOT='proj'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: ProjectRoot"
        End

        It "[Error] T-LIB-IPE-04: leaves _PATH_ENVIRON empty on failure"
          TEMP='rel'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
          The value "${#_PATH_ENVIRON[@]}" should eq 0
        End

        It "[Error] T-LIB-IPE-07: rejects a drive value on plain Linux"
          STUB_UNAME_S="Linux"
          STUB_UNAME_R="$_PLAIN_R"
          TEMP='C:\temp'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-LIB-IPE-20: fails when realpath fails on a value"
          realpath() { return 1; }
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: HOME"
          The value "${#_PATH_ENVIRON[@]}" should eq 0
        End
      End

      Describe "Then: [T-01-02] - rejects a character outside the allow-list"
        Parameters
          "01" "a Japanese directory name" '/w/一時'
          "02" "a directory name holding a space" 'W:\Program Files'
          "03" '"&"' '/w/a&b'
          "04" "\"'\"" "/w/a'b"
        End

        It "[Error] T-LIB-IPE-08-$1: rejects $2"
          TEMP="$3"
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
          The value "${#_PATH_ENVIRON[@]}" should eq 0
        End
      End
    End

    Describe "When: init_path_environ is called with an empty or unset variable"
      Describe "Then: [T-01-03] - leaves the variable out"
        It "[Edge] T-LIB-IPE-15: does not store an empty value"
          TEMP=''
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
        End

        It "[Edge] T-LIB-IPE-06: skips an unset variable"
          unset TEMP
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: an earlier call has stored TEMP"
    Describe "When: init_path_environ is called again with TEMP empty"
      Describe "Then: [T-01-03] - keeps no entry of the earlier call"
        It "[Edge] T-LIB-IPE-16: keeps no entry of an earlier call"
          TEMP='/w/temp'
          init_path_environ
          TEMP=''
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
        End
      End
    End
  End
End

Describe "T-LIB-PRE: _path_resolve_environ"
  Include "${_LIB}"

  BeforeEach 'clear_path_environ'

  Describe "Given: a value of \"/\" in _PATH_ENVIRON"
    Describe "When: _path_resolve_environ is called with its name"
      Describe "Then: [T-06-01] - expands it without a leading //"
        It '[Edge] T-LIB-PRE-01: does not turn "/" and a rest into "//"'
          _PATH_ENVIRON=([TEMP]=/)
          When call _path_resolve_environ '${TEMP}/a'
          The status should be success
          The output should eq "/a"
        End

        It '[Edge] T-LIB-PRE-02: keeps "/" for the name alone'
          _PATH_ENVIRON=([TEMP]=/)
          When call _path_resolve_environ '${TEMP}'
          The status should be success
          The output should eq "/"
        End
      End
    End
  End

  Describe "Given: TEMP in _PATH_ENVIRON"
    Describe "When: _path_resolve_environ is called"
      Describe "Then: [T-06-02] - expands only a registered leading name"
        It '[Normal] T-LIB-PRE-03: unifies "\" and expands the name'
          _PATH_ENVIRON=([TEMP]=/w/t)
          When call _path_resolve_environ '${TEMP}\a'
          The status should be success
          The output should eq "/w/t/a"
        End

        It '[Error] T-LIB-PRE-04: prints the name of an unregistered variable and fails'
          _PATH_ENVIRON=([TEMP]=/w/t)
          When call _path_resolve_environ '${NOPE}/x'
          The status should eq 1
          The output should eq "NOPE"
        End

        It '[Edge] T-LIB-PRE-05: keeps a name followed by other text'
          _PATH_ENVIRON=([TEMP]=/w/t)
          When call _path_resolve_environ '${TEMP}foo'
          The status should be success
          The output should eq '${TEMP}foo'
        End
      End
    End
  End
End

Describe "T-LIB-PLED: _path_list_environ_dirs"
  Include "${_LIB}"

  BeforeEach 'clear_path_environ'

  Describe "Given: values in _PATH_ENVIRON"
    Describe "When: _path_list_environ_dirs is called"
      Describe "Then: [T-02-01] - prints one directory per line"
        It "[Normal] T-LIB-PLED-01: prints every value"
          _PATH_ENVIRON=([TEMP]=/w/temp [ProjectRoot]=/c/proj)
          When call _path_list_environ_dirs
          The status should be success
          The lines of output should eq 2
          The output should include "/w/temp"
          The output should include "/c/proj"
        End

        It "[Normal] T-LIB-PLED-02: prints the .config directory for HOME"
          _PATH_ENVIRON=([HOME]=/c/home/u)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/c/home/u/.config"
        End
      End

      Describe "Then: [T-02-02] - leaves out an unusable value"
        It "[Error] T-LIB-PLED-04: leaves out a value holding a newline"
          _PATH_ENVIRON=([TEMP]=$'/a\n/' [TMP]=/b)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/b"
        End
      End

      Describe "Then: [T-02-03] - holds at the boundaries"
        It '[Edge] T-LIB-PLED-03: puts one "/" before .config when HOME is "/"'
          _PATH_ENVIRON=([HOME]=/)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/.config"
        End

        It "[Edge] T-LIB-PLED-05: prints nothing for an empty _PATH_ENVIRON"
          When call _path_list_environ_dirs
          The status should be success
          The entire output should eq ""
        End
      End
    End
  End
End
