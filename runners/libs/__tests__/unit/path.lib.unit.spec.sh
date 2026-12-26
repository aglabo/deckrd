#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/path.lib.unit.spec.sh
# @(#) : BDD unit tests for the path.lib.sh path utility library
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Register fixed values in _PATH_ENVIRON, so that no example depends on the machine.
# The paths are only processed as strings and do not have to exist.
setup_path_environ() {
  use_gitbash_uname
  PROJECT_ROOT=/c/proj
  SCRIPT_ROOT=/c/proj/runners
  HOME=/c/home/u
  TEMP='W:\temp'
  unset TMP XDG_CONFIG_HOME
  init_path_environ
}

# A drive letter is converted for the shell that uname reports, so that no example depends on
# the host, fix it to Git Bash
use_gitbash_uname() {
  STUB_UNAME_S="$_GITBASH_S"
  STUB_UNAME_R="$_GITBASH_R"
  stub_uname
}

# Emptied after the setup, so that each example sees only what its own call stores
clear_path_environ() {
  _PATH_ENVIRON=()
}

# uname values shared by the convert_drive_letter and to_unix_path cases
_GITBASH_S='MINGW64_NT-10.0-26300'
_GITBASH_R='3.6.5-1.x86_64'
_WSL_R='5.15.167.4-microsoft-standard-WSL2'
_PLAIN_R='6.8.0-45-generic'

# Physical current directory, as realpath prints it
_PHYS_PWD="$(pwd -P)"

# Set FIXTURE_DIR to a new temporary directory. It is a physical path, so that a link in it
# is one an example made itself
make_fixture_dir() {
  local base
  base="$(mktemp -d "${TMPDIR:-/tmp}/deckrd-path.XXXXXX")"
  FIXTURE_DIR="$(cd "$base" && pwd -P)"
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

Describe "T-RUN-PTH: path.lib.sh"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'setup_path_environ'

  Describe "Given: _PATH_ENVIRON holds fixed directories"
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

        It '[Error] T-RUN-PTH-08: rejects a name holding "*"'
          When call normalize_path 'a/b*c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: a/b*c"
        End
      End

      Describe "Then: [T-01-03] - holds at the boundaries of the directory tree"
        It '[Edge] T-RUN-PTH-09: returns ProjectRoot itself for "."'
          When call normalize_path '.'
          The status should be success
          The output should eq "/c/proj"
        End

        It '[Edge] T-RUN-PTH-10: stops ".." at the root, which is not accessible'
          When call normalize_path '/..'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /.."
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

        It "[Normal] T-RUN-PTH-100: keeps the default directories with --allow"
          When call normalize_path 'scripts' --allow '/etc'
          The status should be success
          The output should eq "/c/proj/scripts"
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

        It "[Error] T-RUN-PTH-22: rejects a path outside both the default and the --allow directories"
          When call normalize_path '/var/x' --allow '/etc'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /var/x"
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
        It "[Edge] T-RUN-PTH-26: adds nothing for an empty --allow value"
          When call normalize_path '/etc/x' --allow ''
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /etc/x"
        End

        It "[Edge] T-RUN-PTH-101: fails for an invalid --allow value although the path is in a default directory"
          When call normalize_path 'scripts' --allow 'sub'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: sub"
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

      Describe 'Then: [T-01-11] - reads a leading "~" of a name literally'
        It '[Normal] T-RUN-PTH-31: accepts "~" alone as a name'
          When call normalize_path '~'
          The status should be success
          The output should eq '/c/proj/~'
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-32: accepts "~user" as a directory name'
          When call normalize_path '~user/x'
          The status should be success
          The output should eq '/c/proj/~user/x'
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-33: accepts "~" at the start of a later name'
          When call normalize_path 'a/~b'
          The status should be success
          The output should eq '/c/proj/a/~b'
          The stderr should eq ""
        End
      End

      Describe 'Then: [T-01-12] - rejects a non-ASCII name holding "~"'
        It '[Error] T-RUN-PTH-34: rejects a non-ASCII letter before "~"'
          When call normalize_path $'a/\xc3\xa9~1'
          The status should eq 1
          The output should eq ""
          The stderr should eq $'Error: path not accessible: a/\xc3\xa9~1'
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
      Describe "Then: [T-01-01] - prints the link name, without following it"
        It '[Normal] T-RUN-PTH-52: accepts a link inside the allowed directory'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/link/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/a.md"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-53: accepts a path under an allowed directory that is a link'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/alias/a.md" --allow "${FIXTURE_DIR}/alias"
          The status should be success
          The output should eq "${FIXTURE_DIR}/alias/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a path that needs care before realpath"
      Describe "Then: [T-01-02] - resolves \".\" and \"..\" as text"
        It '[Edge] T-RUN-PTH-55: keeps the missing rest below a link'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/link/new/sub/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/new/sub/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-RUN-PTH-56: applies ".." to the link name, not to its target'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/deeplink/../a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a path through a link that points outside"
      Describe "Then: [T-02-01] - accepts an existing file below the link"
        It '[Normal] T-RUN-PTH-57: accepts the path under the link name'
          Skip if "a real symlink cannot be created" no_symlink
          : >"${FIXTURE_DIR}/outside/a.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-02-02] - accepts a missing rest below the link"
        It '[Edge] T-RUN-PTH-58: accepts a missing directory and file below the link'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/none/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/none/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a path that leaves the directory through a link"
      Describe "Then: [T-02-03] - accepts the path, as the link is not read"
        It '[Normal] T-RUN-PTH-99: accepts a dangling link whose target is outside'
          Skip if "a real symlink cannot be created" no_symlink
          ln -s "${FIXTURE_DIR}/outside/none.md" "${FIXTURE_DIR}/allowed/leak.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/leak.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/leak.md"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-98: applies ".." to the name of a link that points outside'
          Skip if "a real symlink cannot be created" no_symlink
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/../a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/a.md"
          The stderr should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a path through a file link or a dangling link"
      Describe "Then: [T-03-01] - judges a link by its own name"
        It "[Normal] T-RUN-PTH-59: accepts a file link that points outside"
          Skip if "a real symlink cannot be created" no_symlink
          : >"${FIXTURE_DIR}/outside.md"
          ln -s "${FIXTURE_DIR}/outside.md" "${FIXTURE_DIR}/allowed/f.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/f.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/f.md"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-PTH-60: prints the name of a file link that points inside"
          Skip if "a real symlink cannot be created" no_symlink
          : >"${FIXTURE_DIR}/allowed/real/t.md"
          ln -s "${FIXTURE_DIR}/allowed/real/t.md" "${FIXTURE_DIR}/allowed/in.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/in.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/in.md"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-04-01] - judges a link without a target by its own name"
        It "[Normal] T-RUN-PTH-61: accepts a dangling link by its name"
          Skip if "a real symlink cannot be created" no_symlink
          ln -s "${FIXTURE_DIR}/allowed/none.md" "${FIXTURE_DIR}/allowed/dangling.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/dangling.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/dangling.md"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-PTH-62: accepts a dangling link used as a directory"
          Skip if "a real symlink cannot be created" no_symlink
          ln -s "${FIXTURE_DIR}/allowed/none" "${FIXTURE_DIR}/allowed/gone"
          When call normalize_path "${FIXTURE_DIR}/allowed/gone/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/gone/a.md"
          The stderr should eq ""
        End
      End
    End

    # Succeed when a name holding "\" or ending with a newline cannot be created
    no_odd_name() {
      ! mkdir "${FIXTURE_DIR}/probe\\x" "${FIXTURE_DIR}/probe"$'\n' 2>/dev/null
    }

    Describe "When: a name holds \"\\\" or a newline"
      Describe "Then: [T-05-01] - judges the names the path is written with"
        It '[Error] T-RUN-PTH-87: rejects a resolved name that holds "\"'
          realpath() { printf '%s\n' "${FIXTURE_DIR}/odd\\x"; }
          When call normalize_path "${FIXTURE_DIR}/f" --allow "$FIXTURE_DIR"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/f"
        End

        It '[Error] T-RUN-PTH-88: rejects a path whose own name holds a newline'
          When call normalize_path "${FIXTURE_DIR}/allowed/a"$'\n'"b" --allow "${FIXTURE_DIR}/allowed"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/allowed/a"$'\n'"b"
        End

        It '[Normal] T-RUN-PTH-89: reads an allowed link by its name, not by a target holding "\\"'
          Skip if "a real symlink cannot be created" no_symlink
          Skip if "such a name cannot be created" no_odd_name
          mkdir "${FIXTURE_DIR}/allowed\real"
          ln -s "${FIXTURE_DIR}/allowed\real" "${FIXTURE_DIR}/odd"
          When call normalize_path "${FIXTURE_DIR}/odd/a.md" --allow "${FIXTURE_DIR}/odd"
          The status should be success
          The output should eq "${FIXTURE_DIR}/odd/a.md"
          The stderr should eq ""
        End

        # _path_is_plain rejects the whole --allow value before it is split into lines
        It '[Error] T-RUN-PTH-90: fails for an --allow value that holds a newline'
          When call normalize_path "${FIXTURE_DIR}/a.md" --allow "/no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
        End
      End
    End
  End

  Describe "Given: an existing directory under a temporary directory"
    # Make <fixture>/dir/sub and the file <fixture>/dir/file.md
    setup_dir() {
      make_fixture_dir
      mkdir -p "${FIXTURE_DIR}/dir/sub"
      : >"${FIXTURE_DIR}/dir/file.md"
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
    BeforeEach 'setup_dir' 'spy_realpath'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called and realpath cannot resolve the path or a directory"
      Describe "Then: [T-01-01] - rejects the path"
        It "[Error] T-RUN-PTH-63: rejects the path when realpath is missing"
          When call without_realpath "${FIXTURE_DIR}/dir/./sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/./sub/a.md"
        End

        It "[Error] T-RUN-PTH-64: rejects the path when realpath fails on the path only"
          FAIL_PATH="${FIXTURE_DIR}/dir/sub/a.md"
          stub_failing_realpath
          When call normalize_path "${FIXTURE_DIR}/dir/sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/sub/a.md"
        End

        It "[Error] T-RUN-PTH-65: leaves out an allowed directory that realpath fails on"
          FAIL_PATH="${FIXTURE_DIR}/dir"
          stub_failing_realpath
          When call normalize_path "${FIXTURE_DIR}/dir/sub/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/sub/a.md"
        End
      End
    End

    Describe "When: normalize_path is called with a local path"
      Describe "Then: [T-01-01] - gives realpath -m -s no UNC path"
        It "[Normal] T-RUN-PTH-66: accepts a missing file under an existing directory"
          When call normalize_path "${FIXTURE_DIR}/dir/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End

        It "[Normal] T-RUN-PTH-67: accepts a path and a directory that do not exist"
          PROJECT_ROOT='/base/dir'
          init_path_environ
          When call normalize_path "sub/a.md" --allow "/base/dir"
          The status should be success
          The output should eq "/base/dir/sub/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with a UNC path or directory"
      Describe "Then: [T-01-02] - keeps a UNC path as a string"
        It "[Normal] T-RUN-PTH-68: accepts a UNC path that does not exist"
          When call normalize_path "//server/share/dir/a.md" --allow "//server/share/dir"
          The status should be success
          The output should eq "//server/share/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should not be exist
        End

        It "[Normal] T-RUN-PTH-69: keeps // of a directory that exists"
          When call normalize_path "/${FIXTURE_DIR}/dir/a.md" --allow "/${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "/${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should not be exist
        End
      End
    End

    Describe "When: normalize_path is called with a UNC path or directory outside the allowed one"
      Describe "Then: [T-01-03] - rejects the path without realpath on //"
        It "[Error] T-RUN-PTH-70: rejects a UNC path outside a UNC directory"
          When call normalize_path "//server/other/a.md" --allow "//server/share"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //server/other/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should not be exist
        End

        It "[Error] T-RUN-PTH-71: rejects a UNC path under a local directory"
          When call normalize_path "/${FIXTURE_DIR}/dir/a.md" --allow "${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End

        It "[Error] T-RUN-PTH-72: rejects a local path under a UNC directory"
          When call normalize_path "${FIXTURE_DIR}/dir/a.md" --allow "/${FIXTURE_DIR}/dir"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/dir/a.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End
      End
    End

    Describe "When: normalize_path is called with an existing regular file"
      Describe "Then: [T-01-04] - resolves an existing file"
        It "[Edge] T-RUN-PTH-73: accepts an existing file"
          When call normalize_path "${FIXTURE_DIR}/dir/file.md" --allow "${FIXTURE_DIR}/dir"
          The status should be success
          The output should eq "${FIXTURE_DIR}/dir/file.md"
          The path "${FIXTURE_DIR}/realpath.log" should be exist
          The result of function bad_realpath_calls should eq ""
        End
      End
    End
  End

  Describe "Given: _PATH_ENVIRON is empty"
    BeforeEach 'clear_path_environ'

    Describe "When: init_path_environ is called"
      Describe "Then: [T-02-01] - stores the values in the bash form"
        It "[Normal] T-RUN-PTH-11: stores a variable under its own name"
          TEMP='W:\temp'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq "/w/temp"
        End

        It "[Normal] T-RUN-PTH-12: stores PROJECT_ROOT as ProjectRoot"
          PROJECT_ROOT='C:\proj'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[ProjectRoot]}" should eq "/c/proj"
        End
      End

      Describe "Then: [T-02-02] - fails on a value that is not usable"
        It "[Error] T-RUN-PTH-13: rejects a relative value without printing it"
          TEMP='rel/dir'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
        End
      End

      Describe "Then: [T-02-03] - leaves out an empty value"
        It "[Edge] T-RUN-PTH-14: does not store an empty value"
          TEMP=''
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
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
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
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

  Describe "Given: the uname values of a shell to detect"
    Describe "When: _path_detect_shell_env is called with Git Bash values"
      Describe "Then: [T-03-10] - prints gitbash"
        It "[Normal] T-RUN-PTH-91: detects Git Bash"
          When call _path_detect_shell_env "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "gitbash"
        End
      End
    End
    Describe "When: _path_detect_shell_env is called with WSL values"
      Describe "Then: [T-03-10] - prints wsl"
        It "[Normal] T-RUN-PTH-92: detects WSL"
          When call _path_detect_shell_env "Linux" "$_WSL_R"
          The status should be success
          The output should eq "wsl"
        End
      End
    End

    Describe "When: _path_detect_shell_env is called with plain Linux values"
      Describe "Then: [T-03-10] - prints nothing"
        It "[Edge] T-RUN-PTH-93: detects neither"
          When call _path_detect_shell_env "Linux" "$_PLAIN_R"
          The status should be success
          The output should eq ""
        End
      End
    End

  End

  Describe "Given: a path to classify as absolute or relative"
    Describe "When: is_abs_path is called with a path from the root"
      Describe "Then: [T-03-14] - accepts it"
        Parameters
          "01" "a bash path" '/c/x'
          "02" "the root" '/'
          "03" "a UNC path" '//server/share'
        End

        It "[Normal] T-RUN-PTH-94-$1: $2"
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

        It "[Normal] T-RUN-PTH-95-$1: $2"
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

        It "[Normal] T-RUN-PTH-96-$1: $2"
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

        It "[Edge] T-RUN-PTH-97-$1: $2"
          When call is_abs_path "$3"
          The status should be failure
          The output should eq ""
        End
      End
    End

  End

  Describe "Given: LOCALAPPDATA is set"
    setup_localappdata() {
      LOCALAPPDATA='C:\Users\u\AppData\Local'
      init_path_environ
    }
    BeforeEach 'setup_localappdata'

    Describe "When: normalize_path is called with a path under LOCALAPPDATA"
      Describe "Then: [T-01-01] - does not allow LOCALAPPDATA by default"
        It '[Error] T-RUN-PTH-80: rejects a path under LOCALAPPDATA without --allow'
          When call normalize_path 'C:/Users/u/AppData/Local/App/a.md'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:/Users/u/AppData/Local/App/a.md"
        End
      End

      Describe "Then: [T-01-02] - accepts the path when --allow names LOCALAPPDATA"
        It '[Normal] T-RUN-PTH-81: accepts the same path with --allow "$LOCALAPPDATA"'
          When call normalize_path 'C:/Users/u/AppData/Local/App/a.md' --allow "$LOCALAPPDATA"
          The status should be success
          The output should eq "/c/Users/u/AppData/Local/App/a.md"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-01-03] - keeps a default directory below LOCALAPPDATA"
        It '[Edge] T-RUN-PTH-82: accepts a path under TEMP located in LOCALAPPDATA'
          TEMP="${LOCALAPPDATA}\Temp"
          init_path_environ
          When call normalize_path 'C:/Users/u/AppData/Local/Temp/a.md'
          The status should be success
          The output should eq "/c/Users/u/AppData/Local/Temp/a.md"
          The stderr should eq ""
        End
      End
    End
  End
End

# to_unix_path prints an absolute path with "/" only, its drive letter in the form of the current
# shell. A relative path is based on PROJECT_ROOT and fails without an absolute one. It resolves the
# path with "realpath -m -s", and fails when that does or prints a name that cannot be passed on.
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

      Describe "Then: [T-04-10] - keeps the link name"
        It "[Normal] T-RUN-TSP-16: keeps a directory link in the path"
          Skip if "a real symlink cannot be created" no_shell_symlink
          When call to_unix_path "${FIXTURE_DIR}/link/a.md" "$_GITBASH_S" "$_GITBASH_R"
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/a.md"
          The stderr should eq ""
        End

        It "[Edge] T-RUN-TSP-18: applies \"..\" to the link name"
          Skip if "a real symlink cannot be created" no_shell_symlink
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

        # Call to_unix_path where the realpath command cannot be found
        to_unix_path_without_realpath() {
          local PATH=/nonexistent
          to_unix_path "$@"
        }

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
End

# normalize_path reads a drive path in the form of the current shell
Describe "T-RUN-NPTH: normalize_path"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'setup_path_environ'

  Describe "Given: the uname values of WSL and a Windows PROJECT_ROOT"
    setup_wsl_project_root() {
      STUB_UNAME_S="Linux"
      STUB_UNAME_R="$_WSL_R"
      PROJECT_ROOT='C:\proj'
      init_path_environ
    }
    BeforeEach 'setup_wsl_project_root'

    Describe "When: normalize_path is called"
      Describe "Then: [T-06-01] - accepts the path under the mount root"
        It '[Normal] T-RUN-NPTH-01: puts a relative path under the converted ProjectRoot'
          When call normalize_path 'a'
          The status should be success
          The output should eq "/mnt/c/proj/a"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-NPTH-02: accepts a drive path under a drive --allow directory'
          When call normalize_path 'C:\etc\x' --allow 'C:\etc'
          The status should be success
          The output should eq "/mnt/c/etc/x"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL and a drive path"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-02] - rejects a drive path that this shell does not convert"
        It '[Edge] T-RUN-NPTH-03: rejects ".." of a drive path'
          STUB_UNAME_S="Linux"
          STUB_UNAME_R="$_PLAIN_R"
          When call normalize_path 'C:/a/../b' --allow '/c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:/a/../b"
        End

        It '[Edge] T-RUN-NPTH-08: does not read a drive path without ".." as /<letter>'
          STUB_UNAME_S="Linux"
          STUB_UNAME_R="$_PLAIN_R"
          When call normalize_path 'C:\a\b' --allow '/c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:\a\b"
        End
      End
    End
  End

  Describe "Given: a link that points outside the allowed directory, and paths written with //"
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

    Describe "When: normalize_path is called on WSL"
      Describe "Then: [T-06-03] - reads // as a local path and keeps the link name"
        It '[Normal] T-RUN-NPTH-04: accepts a // path under a // --allow directory'
          Skip if "a real symlink cannot be created" no_outlink
          When call normalize_path "/${FIXTURE_DIR}/allowed/outlink/a.md" --allow "/${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-NPTH-05: accepts it when the allowed directory comes from a // TEMP'
          Skip if "a real symlink cannot be created" no_outlink
          TEMP="/${FIXTURE_DIR}/allowed"
          init_path_environ
          When call normalize_path "/${FIXTURE_DIR}/allowed/outlink/a.md"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash and a UNC path"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-06] - rejects \"..\", which is left as written"
        It '[Error] T-RUN-NPTH-09: rejects ".." in a UNC path under an allowed share'
          When call normalize_path '//server/share/dir/../a.md' --allow '//server/share'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //server/share/dir/../a.md"
        End
      End
    End
  End

  Describe "Given: a directory written in a form that only the removed bash form read"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-07] - does not accept it"
        It '[Error] T-RUN-NPTH-10: rejects an uppercase drive directory /C/'
          When call normalize_path '/C/proj/a'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /C/proj/a"
        End

        It '[Error] T-RUN-NPTH-11: rejects a drive --allow that this shell does not convert'
          STUB_UNAME_S="Linux"
          STUB_UNAME_R="$_PLAIN_R"
          When call normalize_path '/c/etc/x' --allow 'C:/etc'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/etc/x"
        End
      End
    End
  End

  Describe "Given: an --allow directory holding \"..\""
    Describe "When: normalize_path is called with a path under what \"..\" leads to"
      Describe "Then: [T-06-08] - fails on the directory"
        It '[Error] T-RUN-NPTH-12: does not resolve ".." of an allowed directory'
          When call normalize_path '/no-such-deckrd-dir/b/f' --allow '/no-such-deckrd-dir/a/../b'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /no-such-deckrd-dir/a/../b"
        End
      End
    End
  End

  Describe "Given: names holding characters inside and outside the allow-list"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-09] - rejects a character outside the allow-list"
        Parameters
          "01" '"*"' 'a*b'
          "02" '"?"' 'a?b'
          "03" '";" and "&"' 'a;b&c'
          "04" '"$" and a backquote' 'a$(b)`c`'
          "05" 'quotes' "a'b\"c"
          "06" 'a tab' $'a\tb'
          "07" 'Japanese' '資料'
          "08" 'brackets' 'x[1]'
          "09" 'a space' 'a b'
        End

        It "[Error] T-RUN-NPTH-13-$1: rejects $2"
          When call normalize_path "/c/proj/$3" --allow "/c/proj"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/proj/$3"
        End
      End

      Describe "Then: [T-06-10] - accepts every character of the allow-list"
        It '[Normal] T-RUN-NPTH-14: accepts "+_.~:()-" in a directory and a name'
          When call normalize_path '/c/proj/a+_.~:()-/f' --allow '/c/proj/a+_.~:()-'
          The status should be success
          The output should eq '/c/proj/a+_.~:()-/f'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-06-12] - accepts \"@\" in a directory and a name"
        It '[Normal] T-RUN-NPTH-16: accepts a path under node_modules/@types'
          When call normalize_path '/c/proj/node_modules/@types/a@b.ts' --allow '/c/proj/node_modules/@types'
          The status should be success
          The output should eq '/c/proj/node_modules/@types/a@b.ts'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-06-11] - fails on an --allow directory holding another character"
        It '[Error] T-RUN-NPTH-15: does not read "*" of an --allow directory as a pattern'
          When call normalize_path '/c/proj/abc/f' --allow '/c/proj/a*'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /c/proj/a*"
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash and a share written with repeated or trailing \"/\""
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-13] - collapses them and keeps the leading \"//\""
        It '[Normal] T-RUN-NPTH-17: admits the share of an --allow written with a trailing "/"'
          When call normalize_path '//srv/share' --allow '//srv/share/'
          The status should be success
          The output should eq "//srv/share"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-NPTH-18: prints a path without repeated and trailing "/"'
          When call normalize_path '//srv/share//x/' --allow '//srv//share'
          The status should be success
          The output should eq "//srv/share/x"
          The stderr should eq ""
        End

        It '[Edge] T-RUN-NPTH-19: does not admit the server of an allowed share'
          When call normalize_path '//srv//' --allow '//srv/share/'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //srv//"
        End
      End
    End
  End

  Describe "Given: a value ending with a newline"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-14] - rejects it without dropping the newline"
        It '[Error] T-RUN-NPTH-20: rejects a path ending with a newline'
          When call normalize_path $'/c/proj/a\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: path not accessible: /c/proj/a'
        End

        It '[Error] T-RUN-NPTH-21: fails for an --allow value ending with a newline'
          When call normalize_path '/c/proj/a' --allow $'/c/proj\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /c/proj"
        End
      End
    End

    Describe "When: to_unix_path is called"
      Describe "Then: [T-06-15] - fails on it"
        It '[Error] T-RUN-NPTH-22: fails for a path ending with a newline'
          When call to_unix_path $'/c/proj/a\n'
          The status should eq 1
          The output should eq ""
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
      Describe "Then: [T-06-04] - accepts it under the link name"
        It '[Normal] T-RUN-NPTH-06: accepts a path of a tree reached through a link'
          Skip if "a real symlink cannot be created" no_project_link
          When call normalize_path 'a.md'
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/proj/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: TEMP holds a newline followed by a directory"
    # Split at the newline, the second half would be an allowed directory of its own.
    # FIXTURE_DIR is outside every other default directory
    setup_newline_temp() {
      setup_path_environ
      make_fixture_dir
      : >"${FIXTURE_DIR}/a.md"
      TEMP="/no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
      init_path_environ 2>/dev/null || true
    }
    BeforeEach 'setup_newline_temp'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a path under that directory"
      Describe "Then: [T-06-05] - does not allow the directory after the failed registration"
        It '[Error] T-RUN-NPTH-07: rejects a path that only the split TEMP would admit'
          When call normalize_path "${FIXTURE_DIR}/a.md"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/a.md"
        End
      End
    End
  End
End

# _path_is_plain rejects a path that would turn into another one later
Describe "T-RUN-PIPL: _path_is_plain"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  Describe "Given: a path"
    Describe "When: _path_is_plain is called"
      Describe "Then: [T-07-01] - tells whether the path is usable, printing nothing"
        It '[Normal] T-RUN-PIPL-01: accepts ASCII letters, digits and "+_.~:()-" and "/"'
          When call _path_is_plain '/c/Az09+_.~:()-/x'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-RUN-PIPL-02: rejects "\"'
          When call _path_is_plain '/c/a\b'
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-RUN-PIPL-03: rejects a newline inside'
          When call _path_is_plain $'/c/a\nb'
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End

        It '[Edge] T-RUN-PIPL-04: rejects a trailing newline'
          When call _path_is_plain $'/c/a\n'
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-07-02] - rejects a \".\" or \"..\" segment"
        Parameters
          "01" "/./" '/c/./a'
          "02" "/../" '/c/../a'
          "03" "a trailing /." '/c/a/.'
          "04" "a trailing /.." '/c/a/..'
          "05" "a leading .." '../a'
        End

        It "[Error] T-RUN-PIPL-05-$1: rejects $2"
          When call _path_is_plain "$3"
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-07-04] - rejects a character outside the allow-list"
        Parameters
          "01" "Japanese" '/c/資料'
          "02" "an accented letter" $'/c/\xc3\xa9'
          "03" "a tab" $'/c/a\tb'
          "04" "DEL" $'/c/a\177'
          "05" '"*"' '/c/a*'
          "06" '"?"' '/c/a?'
          "07" '"["' '/c/a['
          "08" '"]"' '/c/a]'
          "09" '";"' '/c/a;b'
          "10" '"&"' '/c/a&b'
          "11" '"|"' '/c/a|b'
          "12" '"<"' '/c/a<b'
          "13" '">"' '/c/a>b'
          "14" '"$"' '/c/$a'
          "15" 'a backquote' '/c/`a`'
          "16" 'a double quote' '/c/a"b'
          "17" 'a single quote' "/c/a'b"
          "18" 'a space' '/c/a b'
        End

        It "[Error] T-RUN-PIPL-07-$1: rejects $2"
          When call _path_is_plain "$3"
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-07-03] - accepts dots inside a name"
        It '[Edge] T-RUN-PIPL-06: accepts ".config", "..." and "a..b"'
          When call _path_is_plain '/c/.config/.../a..b/c.'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

# _path_list_environ_dirs lists the default directories of normalize_path, one per line
Describe "T-RUN-PLED: _path_list_environ_dirs"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'clear_path_environ'

  Describe "Given: values in _PATH_ENVIRON"
    Describe "When: _path_list_environ_dirs is called"
      Describe "Then: [T-08-01] - prints one directory per line"
        It '[Normal] T-RUN-PLED-01: prints every value'
          _PATH_ENVIRON=([TEMP]=/w/temp [ProjectRoot]=/c/proj)
          When call _path_list_environ_dirs
          The status should be success
          The lines of output should eq 2
          The output should include "/w/temp"
          The output should include "/c/proj"
        End

        It '[Normal] T-RUN-PLED-02: prints the .config directory for HOME'
          _PATH_ENVIRON=([HOME]=/c/home/u)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/c/home/u/.config"
        End

        It '[Edge] T-RUN-PLED-03: puts one "/" before .config when HOME is "/"'
          _PATH_ENVIRON=([HOME]=/)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/.config"
        End

        It '[Error] T-RUN-PLED-04: leaves out a value holding a newline'
          _PATH_ENVIRON=([TEMP]=$'/a\n/' [TMP]=/b)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/b"
        End

        It '[Edge] T-RUN-PLED-05: prints nothing for an empty _PATH_ENVIRON'
          When call _path_list_environ_dirs
          The status should be success
          The entire output should eq ""
        End
      End
    End
  End
End

# _path_under_dirs tells whether a path is in one of the allowed directories
Describe "T-RUN-PUD: _path_under_dirs"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'clear_path_environ'

  Describe "Given: allowed directories"
    Describe "When: _path_under_dirs is called"
      Describe "Then: [T-10-01] - tells whether the path is in one of them"
        It '[Normal] T-RUN-PUD-01: accepts an allowed directory itself'
          When call _path_under_dirs /w/proj $'/w/other\n/w/proj'
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PUD-02: accepts a path under an allowed directory'
          When call _path_under_dirs /w/proj/sub/file /w/proj
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-RUN-PUD-03: rejects a path that only starts with the name of an allowed directory'
          When call _path_under_dirs /w/project /w/proj
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Edge] T-RUN-PUD-04: allows nothing for an empty list'
          _PATH_ENVIRON=([ProjectRoot]=/w/proj)
          When call _path_under_dirs /w/proj ""
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Edge] T-RUN-PUD-05: does not add the default directories without a list'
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

# _path_join_allow_dirs checks and converts the --allow values into a one-per-line list
Describe "T-RUN-PJL: _path_join_allow_dirs"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  Describe "Given: directories as arguments"
    Describe "When: _path_join_allow_dirs is called"
      Describe "Then: [T-11-01] - prints one directory per line"
        It '[Normal] T-RUN-PJL-01: prints the values in the given order'
          When call _path_join_allow_dirs "/w/a" "/w/b"
          The status should be success
          The entire output should eq "/w/a"$'\n'"/w/b"$'\n'
          The stderr should eq ""
        End

        It '[Error] T-RUN-PJL-02: fails for a value that _path_is_plain rejects'
          When call _path_join_allow_dirs "/w/a" "/w/a b"
          The status should be failure
          The output should eq "/w/a"
          The stderr should eq "Error: invalid path: /w/a b"
        End

        It '[Error] T-RUN-PJL-03: fails for a value holding a newline'
          When call _path_join_allow_dirs $'/w/a\n'
          The status should be failure
          The stderr should eq "Error: invalid path: /w/a"
        End

        It '[Edge] T-RUN-PJL-04: converts "${NAME}" and "\", and leaves out an empty value'
          _PATH_ENVIRON=([TEMP]=/w/temp)
          When call _path_join_allow_dirs "" '${TEMP}\a'
          The status should be success
          The entire output should eq "/w/temp/a"$'\n'
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a relative directory"
    Describe "When: _path_join_allow_dirs is called"
      Describe "Then: [T-11-03] - fails, as it is not absolute"
        It '[Error] T-RUN-PJL-09: fails for a relative directory'
          PROJECT_ROOT=/w/proj
          When call _path_join_allow_dirs "sub"
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: sub"
        End

        It '[Error] T-RUN-PJL-10: fails for a variable that is not allowed'
          When call _path_join_allow_dirs '${NOPE}/a'
          The status should be failure
          The output should eq ""
          The stderr should eq 'Error: invalid path: ${NOPE}/a'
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
      Describe "Then: [T-11-02] - prints the directories without following links"
        It '[Normal] T-RUN-PJL-05: keeps the name of a directory that is a link'
          Skip if "a real symlink cannot be created" no_alias
          When call _path_join_allow_dirs "${FIXTURE_DIR}/alias"
          The status should be success
          The output should eq "${FIXTURE_DIR}/alias"
          The stderr should eq ""
        End

        It '[Edge] T-RUN-PJL-06: leaves out a directory that realpath fails on'
          realpath() { return 1; }
          When call _path_join_allow_dirs "${FIXTURE_DIR}/none" "${FIXTURE_DIR}/real"
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PJL-07: lists a directory whose name holds "@"'
          When call _path_join_allow_dirs "${FIXTURE_DIR}/node_modules/@types"
          The status should be success
          The entire output should eq "${FIXTURE_DIR}/node_modules/@types"$'\n'
          The stderr should eq ""
        End

        It '[Edge] T-RUN-PJL-08: lists a directory that does not exist'
          When call _path_join_allow_dirs "${FIXTURE_DIR}/none" "${FIXTURE_DIR}/real/"
          The status should be success
          The entire output should eq "${FIXTURE_DIR}/none"$'\n'"${FIXTURE_DIR}/real"$'\n'
          The stderr should eq ""
        End
      End
    End
  End
End

# init_path_environ fails on a value that is set but not usable
Describe "T-RUN-IPE: init_path_environ"
  # path.lib.sh is loaded through init-vars.lib.sh, which it requires
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

  BeforeEach 'setup_path_environ'

  Describe "Given: a value holding a control character"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-01] - fails"
        Parameters
          "01" "a trailing newline" "/w/temp"$'\n'
          "02" "a newline inside" "/w/a"$'\n'"/b"
          "03" "a tab" "/w/a"$'\t'"b"
          "04" "DEL" "/w/a"$'\177'
        End

        It "[Error] T-RUN-IPE-01-$1: rejects $2"
          TEMP="$3"
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End
  End

  Describe "Given: a value holding a \".\" or \"..\" segment"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-02] - fails"
        Parameters
          "01" "/./" '/w/./temp'
          "02" "/../" '/w/../temp'
          "03" "a trailing /." '/w/temp/.'
          "04" "a trailing /.." '/w/temp/..'
          "05" "\\..\\ of a drive path" 'W:\a\..\temp'
        End

        It "[Error] T-RUN-IPE-02-$1: rejects $2"
          TEMP="$3"
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End
  End

  Describe "Given: a relative PROJECT_ROOT"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-03] - names the variable as _PATH_ENVIRON does"
        It "[Error] T-RUN-IPE-03: reports ProjectRoot"
          PROJECT_ROOT='proj'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: ProjectRoot"
        End
      End
    End
  End

  Describe "Given: a usable HOME before an unusable TEMP"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-04] - registers nothing"
        It "[Error] T-RUN-IPE-04: leaves _PATH_ENVIRON empty"
          TEMP='rel'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
          The value "${#_PATH_ENVIRON[@]}" should eq 0
        End
      End
    End
  End

  Describe "Given: a value with characters that a path to check may not hold"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-05] - registers it"
        It '[Edge] T-RUN-IPE-05: accepts parentheses'
          TEMP='/w/ProgramFiles(x86)'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq '/w/ProgramFiles(x86)'
          The stderr should eq ""
        End

        It "[Normal] T-RUN-IPE-10: registers a directory name holding \"@\""
          TEMP='/w/node_modules/@types'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq '/w/node_modules/@types'
          The stderr should eq ""
        End

        It "[Error] T-RUN-IPE-08: rejects a Japanese directory name"
          TEMP='/w/一時'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-RUN-IPE-09: rejects a directory name holding a space"
          TEMP='W:\Program Files'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End
  End

  Describe "Given: a variable that is not set"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-06] - skips it"
        It "[Edge] T-RUN-IPE-06: succeeds without the entry"
          unset TEMP
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a drive value in a shell that does not convert it"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-07] - fails"
        It "[Error] T-RUN-IPE-07: rejects C:/ on plain Linux"
          STUB_UNAME_S="Linux"
          STUB_UNAME_R="$_PLAIN_R"
          TEMP='C:\temp'
          unset SCRIPT_ROOT
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-RUN-IPE-11: fails without PROJECT_ROOT"
          unset PROJECT_ROOT
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: ProjectRoot"
        End
      End
    End
  End
End
