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

# uname values shared by the path library cases
_GITBASH_S="MINGW64_NT-10.0-26300"
_GITBASH_R="3.6.5-1.x86_64"
_WSL_R="5.15.153.1-microsoft-standard-WSL2"
_PLAIN_R="6.8.0-45-generic"

# Set FIXTURE_DIR to a new temporary directory. It is a physical path, so that a link in it
# is one an example made itself
make_fixture_dir() {
  FIXTURE_DIR=$(cd "$(make_spec_tmpdir)" && pwd -P)
}
cleanup_fixture_dir() {
  rm -rf "${FIXTURE_DIR}"
}

# Define a stub of uname that answers -s and -r from STUB_UNAME_S and STUB_UNAME_R
stub_uname() {
  uname() {
    case $1 in
      -s) printf '%s\n' "$STUB_UNAME_S" ;;
      -r) printf '%s\n' "$STUB_UNAME_R" ;;
    esac
  }
}

# Register fixed values in _PATH_ENVIRON, so that no example depends on the machine.
# The paths are only processed as strings and do not have to exist
setup_path_environ() {
  STUB_UNAME_S="$_GITBASH_S"
  STUB_UNAME_R="$_GITBASH_R"
  stub_uname
  PROJECT_ROOT=/c/proj
  SCRIPT_ROOT=/c/proj/runners
  HOME=/c/home/u
  TEMP='W:\temp'
  unset TMP XDG_CONFIG_HOME
  init_path_environ
}

# Emptied after the setup, so that each example sees only what its own call stores
clear_path_environ() {
  _PATH_ENVIRON=()
}

Describe "T-LIB-NPTH: normalize_path"
  Include "${_LIB}"

  BeforeEach 'setup_path_environ'

  Describe "Given: _PATH_ENVIRON holds fixed directories"
    Describe "When: normalize_path is called with a path in a default directory"
      Describe "Then: [T-01-01] - accepts the path and prints the bash form"
        It "[Normal] T-LIB-NPTH-01: puts a relative path under PROJECT_ROOT"
          When call normalize_path 'scripts/libs'
          The status should be success
          The output should eq "/c/proj/scripts/libs"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-NPTH-02: converts a Windows path (TEMP) into the bash form"
          When call normalize_path 'W:\temp'
          The status should be success
          The output should eq "/w/temp"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-03: resolves "." and ".." as text'
          When call normalize_path 'a/./b/../c'
          The status should be success
          The output should eq "/c/proj/a/c"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-04: expands a leading ${NAME}'
          When call normalize_path '${ProjectRoot}/x'
          The status should be success
          The output should eq "/c/proj/x"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-05: accepts a path under HOME/.config'
          When call normalize_path '${HOME}/.config/x'
          The status should be success
          The output should eq "/c/home/u/.config/x"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-06: accepts PROJECT_ROOT itself for "."'
          When call normalize_path '.'
          The status should be success
          The output should eq "/c/proj"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with --allow"
      Describe "Then: [T-01-02] - accepts a path under an --allow directory"
        It "[Normal] T-LIB-NPTH-07: accepts a path under one --allow directory"
          When call normalize_path '/etc/x' --allow '/etc'
          The status should be success
          The output should eq "/etc/x"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-NPTH-08: accepts a path under the first of several --allow directories"
          When call normalize_path '/etc/x' --allow '/etc' --allow '/opt'
          The status should be success
          The output should eq "/etc/x"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-NPTH-09: accepts a path under the second of several --allow directories"
          When call normalize_path '/opt/x' --allow '/etc' --allow '/opt'
          The status should be success
          The output should eq "/opt/x"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-10: expands ${NAME} of an --allow directory'
          When call normalize_path '/c/home/u/data/f' --allow '${HOME}/data'
          The status should be success
          The output should eq "/c/home/u/data/f"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-NPTH-11: keeps the default directories with --allow"
          When call normalize_path 'scripts' --allow '/etc'
          The status should be success
          The output should eq "/c/proj/scripts"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-NPTH-70: accepts the --allow directory itself"
          When call normalize_path '/opt/data' --allow '/opt/data'
          The status should be success
          The output should eq "/opt/data"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with an unusable path or one outside the allowed directories"
      Describe "Then: [T-01-03] - rejects the path with a message and prints no path"
        It "[Error] T-LIB-NPTH-12: rejects an empty path"
          When call normalize_path ''
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: "
        End

        It '[Error] T-LIB-NPTH-13: rejects an unregistered ${NAME}'
          When call normalize_path '${NOPE}/x'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid environ: NOPE"
        End

        It "[Error] T-LIB-NPTH-14: rejects a path outside the allowed directories"
          When call normalize_path '/etc'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /etc"
        End

        It '[Error] T-LIB-NPTH-15: rejects ".." stopping at the root'
          When call normalize_path '/..'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /.."
        End

        It '[Error] T-LIB-NPTH-16: rejects HOME outside .config'
          When call normalize_path '${HOME}/.ssh'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: path not accessible: ${HOME}/.ssh'
        End

        It "[Error] T-LIB-NPTH-17: rejects a path outside default and --allow directories"
          When call normalize_path '/var/x' --allow '/etc'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /var/x"
        End

        It "[Error] T-LIB-NPTH-18: rejects a sibling sharing the name prefix"
          When call normalize_path '/c/projX' --allow '/c/proj'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/projX"
        End

        It "[Error] T-LIB-NPTH-19: does not allow SCRIPT_ROOT by default"
          SCRIPT_ROOT=/opt/scripts
          init_path_environ
          When call normalize_path '/opt/scripts/x'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /opt/scripts/x"
        End

        It "[Error] T-LIB-NPTH-20: does not allow LOCALAPPDATA by default"
          LOCALAPPDATA='C:\Users\u\AppData\Local'
          init_path_environ
          When call normalize_path 'C:/Users/u/AppData/Local/App/a.md'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:/Users/u/AppData/Local/App/a.md"
        End

        It "[Error] T-LIB-NPTH-21: does not read the uppercase form /C/ as the drive"
          When call normalize_path '/C/proj/a'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /C/proj/a"
        End
      End
    End

    Describe "When: normalize_path is called with invalid arguments or an --allow value"
      Describe "Then: [T-01-04] - rejects them with a message and prints no path"
        It "[Error] T-LIB-NPTH-23: rejects --allow without a value"
          When call normalize_path 'scripts' --allow
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid argument: --allow"
        End

        It "[Error] T-LIB-NPTH-24: rejects a directory without --allow"
          When call normalize_path '/etc/x' '/etc'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid argument: /etc"
        End

        It "[Error] T-LIB-NPTH-25: rejects an extra argument after the pair"
          When call normalize_path '/etc/x' --allow '/etc' '/opt'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid argument: /opt"
        End

        It "[Error] T-LIB-NPTH-26: adds nothing for an empty --allow value"
          When call normalize_path '/etc/x' --allow ''
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /etc/x"
        End

        It "[Error] T-LIB-NPTH-27: fails for a relative --allow value although the path is in a default directory"
          When call normalize_path 'scripts' --allow 'sub'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: sub"
        End

        It '[Error] T-LIB-NPTH-28: does not resolve ".." of an --allow value'
          When call normalize_path '/no-such-deckrd-dir/b/f' --allow '/no-such-deckrd-dir/a/../b'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /no-such-deckrd-dir/a/../b"
        End

        It "[Error] T-LIB-NPTH-30: fails for an --allow value ending with a newline"
          When call normalize_path '/c/proj/a' --allow $'/c/proj\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /c/proj"
        End
      End
    End
  End

  Describe "Given: TEMP holds a newline followed by a directory"
    # Split at the newline, the second half would be an allowed directory of its own.
    # FIXTURE_DIR is outside every other default directory
    setup_newline_temp() {
      make_fixture_dir
      : >"${FIXTURE_DIR}/a.md"
      TEMP="/no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
      init_path_environ 2>/dev/null || true
    }
    BeforeEach 'setup_newline_temp'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a path under that directory"
      Describe "Then: [T-01-03] - does not allow the directory after the failed registration"
        It "[Error] T-LIB-NPTH-22: rejects a path that only the split TEMP would admit"
          When call normalize_path "${FIXTURE_DIR}/a.md"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/a.md"
        End
      End
    End
  End

  Describe "Given: a temporary directory named after a newline in --allow"
    BeforeEach 'make_fixture_dir'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with an --allow value holding a newline"
      Describe "Then: [T-01-04] - fails on the value"
        It "[Error] T-LIB-NPTH-29: fails for an --allow value holding a newline"
          When call normalize_path "${FIXTURE_DIR}/a.md" --allow "/no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
        End
      End
    End
  End

  Describe "Given: names holding characters other than a newline"
    Describe "When: normalize_path is called with such a name"
      Describe "Then: [T-01-05] - keeps every character literally"
        It '[Edge] T-LIB-NPTH-31: accepts a space'
          When call normalize_path '/c/proj/a b'
          The status should be success
          The output should eq "/c/proj/a b"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-32: accepts Japanese names'
          When call normalize_path '/c/proj/資料'
          The status should be success
          The output should eq "/c/proj/資料"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-33: accepts "*" without expanding it'
          When call normalize_path 'a/b*c'
          The status should be success
          The output should eq '/c/proj/a/b*c'
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-34: accepts shell characters without running them'
          When call normalize_path '/c/proj/a;b&$(c)`d`'\''e"f'
          The status should be success
          The output should eq '/c/proj/a;b&$(c)`d`'\''e"f'
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-35: accepts a tab'
          When call normalize_path $'/c/proj/a\tb'
          The status should be success
          The output should eq $'/c/proj/a\tb'
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-36: accepts a space and Japanese in an --allow directory'
          When call normalize_path '/etc/a b/資料/f' --allow '/etc/a b'
          The status should be success
          The output should eq "/etc/a b/資料/f"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-37: does not read "*" of an --allow directory as a pattern'
          When call normalize_path '/etc/abc/f' --allow '/etc/a*'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /etc/abc/f"
        End

        It '[Normal] T-LIB-NPTH-38: accepts a Windows short name with "~"'
          When call normalize_path 'W:\temp\RUNNER~1\x'
          The status should be success
          The output should eq "/w/temp/RUNNER~1/x"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-39: reads "~" literally'
          When call normalize_path '~'
          The status should be success
          The output should eq '/c/proj/~'
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a temporary directory for a resolved name"
    BeforeEach 'make_fixture_dir'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: realpath prints a name holding "\\""
      Describe "Then: [T-01-05] - prints the resolved name"
        It '[Edge] T-LIB-NPTH-40: prints a resolved name holding "\"'
          # The --allow directory resolves to itself, the path to a name below it
          realpath() {
            if [[ $4 == "$FIXTURE_DIR" ]]; then
              printf '%s\n' "$4"
            else
              printf '%s\n' "${FIXTURE_DIR}/odd\\x"
            fi
          }
          When call normalize_path "${FIXTURE_DIR}/f" --allow "$FIXTURE_DIR"
          The status should be success
          The output should eq "${FIXTURE_DIR}/odd\\x"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a temporary directory and a path to reject"
    BeforeEach 'make_fixture_dir'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a newline, or ".." in a UNC path"
      Describe "Then: [T-01-06] - rejects the path"
        It '[Edge] T-LIB-NPTH-41: rejects a newline inside the path'
          When call normalize_path "${FIXTURE_DIR}/allowed/a"$'\n'"b" --allow "${FIXTURE_DIR}/allowed"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/allowed/a"$'\n'"b"
        End

        It '[Edge] T-LIB-NPTH-42: rejects a path ending with a newline'
          When call normalize_path $'/c/proj/a\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: path not accessible: /c/proj/a'
        End

        It '[Edge] T-LIB-NPTH-43: rejects ".." in a UNC path under an allowed share'
          When call normalize_path '//server/share/dir/../a.md' --allow '//server/share'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //server/share/dir/../a.md"
        End
      End
    End
  End

  Describe "Given: directory links under a temporary directory"
    # Make <fixture>/allowed/real/deep and <fixture>/outside, then the links alias -> allowed,
    # allowed/link -> allowed/real, allowed/deeplink -> allowed/real/deep and
    # allowed/outlink -> outside
    setup_links() {
      make_fixture_dir
      mkdir -p "${FIXTURE_DIR}/allowed/real/deep" "${FIXTURE_DIR}/outside"
      ln -s "${FIXTURE_DIR}/allowed" "${FIXTURE_DIR}/alias" 2>/dev/null || true
      ln -s "${FIXTURE_DIR}/allowed/real" "${FIXTURE_DIR}/allowed/link" 2>/dev/null || true
      ln -s "${FIXTURE_DIR}/allowed/real/deep" "${FIXTURE_DIR}/allowed/deeplink" 2>/dev/null || true
      ln -s "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/allowed/outlink" 2>/dev/null || true
    }
    # Succeed when setup_links could not make a real symlink (ln -s may copy instead)
    no_symlink() {
      [ ! -L "${FIXTURE_DIR}/allowed/link" ]
    }
    BeforeEach 'setup_links'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a path through a link"
      Describe "Then: [T-01-07] - judges the names as written, without following the link"
        It '[Normal] T-LIB-NPTH-44: keeps a link name inside the allowed directory'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/link/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/a.md"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-45: accepts an allowed directory that is a link'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/alias/a.md" --allow "${FIXTURE_DIR}/alias"
          The status should be success
          The output should eq "${FIXTURE_DIR}/alias/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-46: keeps the missing rest below a link'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/link/new/sub/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/new/sub/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-47: applies ".." to the link name, not its target'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/deeplink/../a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-48: accepts a file below a link that points outside'
          Skip if "a real symlink cannot be created" no_symlink
          : >"${FIXTURE_DIR}/outside/a.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-49: applies ".." to the name of a link that points outside'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/../a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-50: judges a file link that points outside by its name'
          Skip if "a real symlink cannot be created" no_symlink
          : >"${FIXTURE_DIR}/outside.md"
          ln -s "${FIXTURE_DIR}/outside.md" "${FIXTURE_DIR}/allowed/f.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/f.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/f.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-51: accepts a dangling link whose target is outside'
          Skip if "a real symlink cannot be created" no_symlink
          ln -s "${FIXTURE_DIR}/outside/none.md" "${FIXTURE_DIR}/allowed/leak.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/leak.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/leak.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a project used under a linked directory"
    # Make <fixture>/real/proj and the link <fixture>/link -> <fixture>/real
    setup_linked_project() {
      make_fixture_dir
      mkdir -p "${FIXTURE_DIR}/real/proj"
      ln -s "${FIXTURE_DIR}/real" "${FIXTURE_DIR}/link" 2>/dev/null || true
      PROJECT_ROOT="${FIXTURE_DIR}/link/proj"
      init_path_environ
    }
    no_project_link() {
      [ ! -L "${FIXTURE_DIR}/link" ]
    }
    BeforeEach 'setup_linked_project'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a relative path"
      Describe "Then: [T-01-07] - accepts it under the link name"
        It '[Normal] T-LIB-NPTH-52: accepts a relative path of a project reached through a link'
          Skip if "a real symlink cannot be created" no_project_link
          When call normalize_path 'a.md'
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/proj/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: an existing directory under a temporary directory"
    setup_dir() {
      make_fixture_dir
      mkdir -p "${FIXTURE_DIR}/dir/sub"
    }
    # Call normalize_path where the realpath command cannot be found
    without_realpath() {
      local PATH=/nonexistent
      normalize_path "$@"
    }
    # Make realpath fail for FAIL_PATH only
    stub_failing_realpath() {
      realpath() {
        [[ $4 != "$FAIL_PATH" ]] || return 1
        command realpath "$@"
      }
    }
    BeforeEach 'setup_dir'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: realpath cannot resolve the path or a directory"
      Describe "Then: [T-01-08] - rejects the path"
        It '[Error] T-LIB-NPTH-53: rejects when realpath is missing'
          When call without_realpath "${FIXTURE_DIR}/dir/./sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/./sub/a.md"
        End

        It '[Error] T-LIB-NPTH-54: rejects when realpath fails on the path only'
          FAIL_PATH="${FIXTURE_DIR}/dir/sub/a.md"
          stub_failing_realpath
          When call normalize_path "${FIXTURE_DIR}/dir/sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/sub/a.md"
        End

        It '[Error] T-LIB-NPTH-55: leaves out an allowed directory that realpath fails on'
          FAIL_PATH="${FIXTURE_DIR}/dir"
          stub_failing_realpath
          When call normalize_path "${FIXTURE_DIR}/dir/sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/sub/a.md"
        End
      End
    End
  End

  Describe "Given: a realpath that logs its calls"
    # Log the arguments of each realpath call, then run the command
    spy_realpath() {
      realpath() {
        printf '%s\n' "$*" >>"${FIXTURE_DIR}/realpath.log"
        command realpath "$@"
      }
    }
    # Print each logged call that is not "-m -s -- <path without a leading //>"
    bad_realpath_calls() {
      local line
      while IFS= read -r line; do
        [[ $line == "-m -s -- "* && $line != "-m -s -- //"* ]] || printf '%s\n' "$line"
      done <"${FIXTURE_DIR}/realpath.log"
    }
    setup_spy_dir() {
      make_fixture_dir
      mkdir "${FIXTURE_DIR}/dir"
      spy_realpath
    }
    BeforeEach 'setup_spy_dir'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a local or a UNC path"
      Describe "Then: [T-01-09] - never gives realpath a UNC path"
        It '[Normal] T-LIB-NPTH-56: calls only "realpath -m -s --" without "//" for a local path'
          When call normalize_path "${FIXTURE_DIR}/dir/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "${FIXTURE_DIR}/dir/a.md"
          The stderr should eq ""
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End

        It '[Normal] T-LIB-NPTH-57: accepts a UNC path without calling realpath'
          When call normalize_path '//server/share/dir/a.md' --allow '//server/share/dir'
          The status should be success
          The output should eq "//server/share/dir/a.md"
          The stderr should eq ""
          The path "${FIXTURE_DIR}/realpath.log" should not be exist
        End

        It '[Error] T-LIB-NPTH-58: rejects a UNC path outside a UNC directory'
          When call normalize_path '//server/other/a.md' --allow '//server/share'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //server/other/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should not be exist
        End

        It '[Error] T-LIB-NPTH-59: rejects a UNC path under a local directory'
          When call normalize_path "/${FIXTURE_DIR}/dir/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End

        It '[Error] T-LIB-NPTH-60: rejects a local path under a UNC directory'
          When call normalize_path "${FIXTURE_DIR}/dir/a.md" --allow "/${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash and a share"
    Describe "When: the share is written with repeated or trailing "/""
      Describe "Then: [T-01-09] - collapses them and keeps the leading "//""
        It '[Normal] T-LIB-NPTH-61: admits a share of an --allow written with a trailing "/"'
          When call normalize_path '//srv/share' --allow '//srv/share/'
          The status should be success
          The output should eq "//srv/share"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-62: prints a UNC path without repeated and trailing "/"'
          When call normalize_path '//srv/share//x/' --allow '//srv//share'
          The status should be success
          The output should eq "//srv/share/x"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-63: does not admit the server of an allowed share'
          When call normalize_path '//srv//' --allow '//srv/share/'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //srv//"
        End
      End
    End
  End

  Describe "Given: the uname values of WSL and a Windows PROJECT_ROOT"
    setup_wsl_project_root() {
      STUB_UNAME_S="Linux"
      STUB_UNAME_R="$_WSL_R"
      PROJECT_ROOT='C:\proj'
      init_path_environ
    }
    BeforeEach 'setup_wsl_project_root'

    Describe "When: normalize_path is called"
      Describe "Then: [T-01-10] - accepts the path under the mount root"
        It '[Normal] T-LIB-NPTH-64: puts a relative path under a converted Windows PROJECT_ROOT'
          When call normalize_path 'a'
          The status should be success
          The output should eq "/mnt/c/proj/a"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-65: accepts a drive path under a drive --allow directory'
          When call normalize_path 'C:\etc\x' --allow 'C:\etc'
          The status should be success
          The output should eq "/mnt/c/etc/x"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a link that points outside the allowed directory, on WSL"
    # Make <fixture>/allowed/outlink -> <fixture>/outside
    setup_slash_link() {
      make_fixture_dir
      mkdir "${FIXTURE_DIR}/allowed" "${FIXTURE_DIR}/outside"
      ln -s "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/allowed/outlink" 2>/dev/null || true
      STUB_UNAME_S="Linux"
      STUB_UNAME_R="$_WSL_R"
    }
    no_outlink() {
      [ ! -L "${FIXTURE_DIR}/allowed/outlink" ]
    }
    BeforeEach 'setup_slash_link'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with paths written with //"
      Describe "Then: [T-01-10] - reads // as a local path and keeps the link name"
        It '[Normal] T-LIB-NPTH-66: reads "//" as a local path on WSL and keeps the link name'
          Skip if "a real symlink cannot be created" no_outlink
          When call normalize_path "/${FIXTURE_DIR}/allowed/outlink/a.md" --allow "/${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL"
    setup_plain_uname() {
      STUB_UNAME_S="Linux"
      STUB_UNAME_R="$_PLAIN_R"
    }
    BeforeEach 'setup_plain_uname'

    Describe "When: normalize_path is called with a drive path or directory"
      Describe "Then: [T-01-10] - does not convert the drive and rejects the path"
        It '[Edge] T-LIB-NPTH-67: rejects ".." of an unconverted drive path'
          When call normalize_path 'C:/a/../b' --allow '/c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:/a/../b"
        End

        It '[Edge] T-LIB-NPTH-68: does not read an unconverted drive path as /<letter>'
          When call normalize_path 'C:\a\b' --allow '/c'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: path not accessible: C:\a\b'
        End

        It '[Edge] T-LIB-NPTH-69: does not convert a drive --allow directory'
          When call normalize_path '/c/etc/x' --allow 'C:/etc'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/etc/x"
        End
      End
    End
  End
End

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

    Describe "When: to_unix_path is called with empty uname values"
      Describe "Then: [T-01-03] - takes the uname values from uname"
        It "[Edge] T-LIB-TUP-12: both empty, uname reports WSL"
          STUB_UNAME_S="Linux"
          STUB_UNAME_R="$_WSL_R"
          When call to_unix_path 'C:\Users\u\a.md' "" ""
          The status should be success
          The output should eq "/mnt/c/Users/u/a.md"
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
    # Make <fixture>/real/deep and the link <fixture>/link -> <fixture>/real/deep
    setup_shell_link() {
      make_fixture_dir
      mkdir -p "${FIXTURE_DIR}/real/deep"
      ln -s "${FIXTURE_DIR}/real/deep" "${FIXTURE_DIR}/link" 2>/dev/null || true
    }
    # Succeed when setup_shell_link could not make a real symlink (ln -s may copy instead)
    no_shell_symlink() {
      [ ! -L "${FIXTURE_DIR}/link" ]
    }
    BeforeEach 'setup_shell_link'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: to_unix_path is called with a path through the link"
      Describe "Then: [T-01-04] - keeps the link name"
        It "[Normal] T-LIB-TUP-16: keeps a directory link in the path"
          Skip if "a real symlink cannot be created" no_shell_symlink
          When call to_unix_path "${FIXTURE_DIR}/link/a.md" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-TUP-18: applies ".." to the link name'
          Skip if "a real symlink cannot be created" no_shell_symlink
          When call to_unix_path "${FIXTURE_DIR}/link/../a.md" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "${FIXTURE_DIR}/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash and names with spaces or non-ASCII characters"
    Describe "When: to_unix_path is called with a drive letter path"
      Describe "Then: [T-01-05] - keeps every character literally"
        Parameters
          "01" "keeps a space" 'C:\Program Files\x' "/c/Program Files/x"
          "02" "keeps a Japanese name" 'C:\Users\ユーザー' "/c/Users/ユーザー"
          "03" "reads a non-ASCII letter before :/ as a relative name" 'é:\x' "/c/proj/é:/x"
        End

        It "[Edge] T-LIB-TUP-33-$1: $2"
          When call to_unix_path "$3" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "$4"
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a literal variable name that is set"
      Describe "Then: [T-01-05] - does not expand it"
        It '[Edge] T-LIB-TUP-05: keeps a literal ${HOME}'
          When call to_unix_path 'C:\a\${HOME}' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '/c/a/${HOME}'
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with a glob pattern in a directory that has files"
      setup_glob_dir() {
        make_fixture_dir
        : >"${FIXTURE_DIR}/a.md"
      }
      # Run to_unix_path with the fixture directory as the current directory
      to_unix_path_in_fixture() {
        (cd "${FIXTURE_DIR}" && to_unix_path "$@")
      }
      BeforeEach 'setup_glob_dir'
      AfterEach 'cleanup_fixture_dir'

      Describe "Then: [T-01-05] - does not expand it"
        It '[Edge] T-LIB-TUP-06: keeps a literal * without glob expansion'
          When call to_unix_path_in_fixture '*' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '/c/proj/*'
          The stderr should eq ""
        End
      End
    End

    Describe "When: to_unix_path is called with shell special characters"
      Describe "Then: [T-01-05] - keeps them without running them"
        It "[Edge] T-LIB-TUP-07: keeps ; & \$() '"
          When call to_unix_path 'C:\a;b&c$(d)'\''e' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '/c/a;b&c$(d)'\''e'
          The stderr should eq ""
        End
      End
    End

    Describe "When: realpath prints a name holding \"\\\""
      Describe "Then: [T-01-05] - prints the resolved name"
        It '[Edge] T-LIB-TUP-28: keeps a "\" in the resolved name'
          realpath() { printf '%s\n' '/a\b'; }
          When call to_unix_path '/a' "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq '/a\b'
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

        It "[Error] T-LIB-TUP-23: returns 1 without a message for a relative path"
          realpath() { return 1; }
          When call to_unix_path 'a.md' "$_GITBASH_S" "$_GITBASH_R"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End

        # Call to_unix_path where the realpath command cannot be found
        to_unix_path_without_realpath() {
          local PATH=/nonexistent
          to_unix_path "$@"
        }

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

Describe "T-LIB-CVDL: convert_drive_letter"
  Include "${_LIB}"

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
          When call convert_drive_letter "C:/" "Linux" "$_WSL_R"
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
    BeforeEach 'stub_uname'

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

Describe "T-LIB-ISAB: is_abs_path"
  Include "${_LIB}"

  Describe "Given: a path to classify as absolute or relative"
    Describe "When: is_abs_path is called with a path from the root"
      Describe "Then: [T-02-01] - accepts it"
        Parameters
          "01" "a bash path" '/c/x'
          "02" "the root" '/'
          "03" "a UNC path" '//server/share'
        End

        It "[Normal] T-LIB-ISAB-01-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a Windows path"
      Describe "Then: [T-02-01] - accepts it"
        Parameters
          "01" "a drive letter and /" 'C:/x'
          "02" "a drive letter and a backslash" 'c:\x'
          "03" "a UNC path with backslashes" '\\server\share'
        End

        It "[Normal] T-LIB-ISAB-02-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a path starting with \${NAME}"
      Describe "Then: [T-02-01] - accepts it"
        Parameters
          "01" "a variable and a rest" '${HOME}/a'
          "02" "a variable alone" '${ProjectRoot}'
          "03" "a variable and a backslash" '${TEMP}\a'
        End

        It "[Normal] T-LIB-ISAB-03-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a relative path"
      Describe "Then: [T-02-02] - rejects it"
        Parameters
          "01" "a relative path" 'a/b'
          "02" "an empty path" ''
          "03" "a drive letter alone" 'C:'
          "04" "a drive relative path" 'C:x'
          "05" "text after the variable" '${HOME}foo'
          "06" "a variable without braces" '$HOME/a'
          "07" "a variable in the middle" 'a/${HOME}'
        End

        It "[Error] T-LIB-ISAB-04-$1: $2"
          When call is_abs_path "$3"
          The status should eq 1
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

Describe "T-LIB-PIPL: _path_is_plain"
  Include "${_LIB}"

  Describe "Given: a path"
    Describe "When: _path_is_plain is called with a path of any characters but a newline"
      Describe "Then: [T-03-01] - accepts it, printing nothing"
        It '[Normal] T-LIB-PIPL-01: accepts ASCII letters, digits, "+_.~:()-" and "/"'
          When call _path_is_plain '/c/Az09+_.~:()-/x'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-02: accepts "\"'
          When call _path_is_plain '/c/a\b'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-07: accepts a tab'
          When call _path_is_plain $'/c/a\tb'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-08: accepts DEL'
          When call _path_is_plain $'/c/a\177'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-09: accepts a space'
          When call _path_is_plain '/c/a b'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-10: accepts Japanese'
          When call _path_is_plain '/c/資料'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-11: accepts an accented letter'
          When call _path_is_plain $'/c/\xc3\xa9'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-12: accepts glob characters'
          When call _path_is_plain '/c/a*?[]'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-13: accepts shell operators'
          When call _path_is_plain '/c/a;b&c|d<e>f'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PIPL-14: accepts expansion and quote characters'
          When call _path_is_plain $'/c/$a`b`"c\'d'
          The status should be success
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

Describe "T-LIB-PDSE: _path_detect_shell_env"
  Include "${_LIB}"

  Describe "Given: the uname values of a shell to detect"
    Describe "When: _path_detect_shell_env is called with Git Bash or WSL values"
      Describe "Then: [T-05-01] - prints the name of the shell"
        It "[Normal] T-LIB-PDSE-01: detects Git Bash"
          When call _path_detect_shell_env "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "gitbash"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-PDSE-02: detects WSL"
          When call _path_detect_shell_env "Linux" "$_WSL_R"
          The status should be success
          The output should eq "wsl"
          The stderr should eq ""
        End
      End
    End

    Describe "When: _path_detect_shell_env is called with plain Linux values"
      Describe "Then: [T-05-02] - prints nothing"
        It "[Edge] T-LIB-PDSE-03: detects neither on plain Linux"
          When call _path_detect_shell_env "Linux" "$_PLAIN_R"
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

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

        It "[Normal] T-LIB-IPE-08: accepts a Japanese directory name"
          TEMP='/w/一時'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq '/w/一時'
          The stderr should eq ""
        End

        It "[Normal] T-LIB-IPE-09: accepts a directory name holding a space"
          TEMP='W:\Program Files'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq '/w/Program Files'
          The stderr should eq ""
        End
      End
    End

    Describe "When: init_path_environ is called with an unusable value"
      Describe "Then: [T-01-02] - fails with the name of the variable"
        It "[Error] T-LIB-IPE-14: rejects a relative value without printing it"
          TEMP='rel/dir'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
        End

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

        It "[Error] T-LIB-IPE-11: fails without PROJECT_ROOT"
          unset PROJECT_ROOT
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: ProjectRoot"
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

      Describe "Then: [T-03-02] - rejects a path outside"
        It "[Error] T-LIB-PUD-03: rejects a path that only starts with the name of an allowed directory"
          When call _path_under_dirs /w/project /w/proj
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

        It "[Normal] T-LIB-PJL-11: accepts names holding a space or Japanese characters"
          When call _path_join_allow_dirs "/w/a b" "/w/一時"
          The status should be success
          The entire output should eq "/w/a b"$'\n'"/w/一時"$'\n'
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
    # Make <fixture>/real and the link <fixture>/alias -> <fixture>/real
    setup_alias() {
      make_fixture_dir
      mkdir "${FIXTURE_DIR}/real"
      ln -s "${FIXTURE_DIR}/real" "${FIXTURE_DIR}/alias" 2>/dev/null || true
    }
    no_alias() {
      [ ! -L "${FIXTURE_DIR}/alias" ]
    }
    BeforeEach 'setup_alias'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: _path_join_allow_dirs is called"
      Describe "Then: [T-04-01] - prints the directories without following links"
        It "[Normal] T-LIB-PJL-05: keeps the name of a directory that is a link"
          Skip if "a real symlink cannot be created" no_alias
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
