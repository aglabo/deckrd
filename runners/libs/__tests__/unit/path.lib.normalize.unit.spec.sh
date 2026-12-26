#!/usr/bin/env bash
# src: ./runners/libs/__tests__/unit/path.lib.normalize.unit.spec.sh
# @(#) : BDD unit tests for normalize_path of path.lib.sh
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- helpers ---
Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# --- internal helpers ---
# @description Make <fixture>/allowed/real/deep and <fixture>/outside, then the links alias -> allowed,
#              allowed/link -> allowed/real, allowed/deeplink -> allowed/real/deep and
#              allowed/outlink -> outside.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_links() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/allowed/real/deep" "${FIXTURE_DIR}/outside"
  make_link "${FIXTURE_DIR}/allowed" "${FIXTURE_DIR}/alias"
  make_link "${FIXTURE_DIR}/allowed/real" "${FIXTURE_DIR}/allowed/link"
  make_link "${FIXTURE_DIR}/allowed/real/deep" "${FIXTURE_DIR}/allowed/deeplink"
  make_link "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/allowed/outlink"
}

# @description Succeed when a name holding "\" or ending with a newline cannot be created.
# @noargs
# @exitcode 0 Such a name cannot be created
# @exitcode 1 Such names are created in FIXTURE_DIR
no_odd_name() {
  ! mkdir "${FIXTURE_DIR}/probe\\x" "${FIXTURE_DIR}/probe"$'\n' 2>/dev/null
}

# @description Make <fixture>/dir/sub and the file <fixture>/dir/file.md.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_dir() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/dir/sub"
  : >"${FIXTURE_DIR}/dir/file.md"
}

# @description Call normalize_path where the realpath command cannot be found.
# @arg $@ string Arguments of normalize_path
# @stdout Output of normalize_path
# @exitcode * Exit status of normalize_path
without_realpath() {
  local PATH=/nonexistent
  normalize_path "$@"
}

# @description Define a stub of realpath that fails for FAIL_PATH only.
# @noargs
# @exitcode 0 The stub is defined
stub_failing_realpath() {
  realpath() {
    [[ $4 != "$FAIL_PATH" ]] || return 1
    command realpath "$@"
  }
}

# @description Define a realpath that logs its arguments to <fixture>/realpath.log, then runs the
#              command.
# @noargs
# @exitcode 0 The spy is defined
spy_realpath() {
  realpath() {
    printf '%s\n' "$*" >>"${FIXTURE_DIR}/realpath.log"
    command realpath "$@"
  }
}

# @description Print each logged call that is not "-m -s -- <path without a leading //>".
# @noargs
# @stdout The offending calls, one per line
bad_realpath_calls() {
  local line
  while IFS= read -r line; do
    [[ $line == "-m -s -- "* && $line != "-m -s -- //"* ]] || printf '%s\n' "$line"
  done <"${FIXTURE_DIR}/realpath.log"
}

# @description Set LOCALAPPDATA to a Windows directory and register the directories again.
# @noargs
# @set LOCALAPPDATA string Windows directory
# @set _PATH_ENVIRON array Directories including LOCALAPPDATA
setup_localappdata() {
  LOCALAPPDATA='C:\Users\u\AppData\Local'
  init_path_environ
}

# @description Make uname answer as WSL, and register a Windows PROJECT_ROOT.
# @noargs
# @set PROJECT_ROOT string Windows directory
# @set _PATH_ENVIRON array Directories registered again
setup_wsl_project_root() {
  use_wsl_uname
  PROJECT_ROOT='C:\proj'
  init_path_environ
}

# @description Make the link <fixture>/allowed/outlink -> <fixture>/outside, and make uname answer
#              as WSL.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_slash_link() {
  make_fixture_dir || return
  mkdir "${FIXTURE_DIR}/allowed" "${FIXTURE_DIR}/outside"
  make_link "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/allowed/outlink"
  use_wsl_uname
}

# @description Make <fixture>/real/proj and the link <fixture>/link -> <fixture>/real, and use the
#              project through the link.
# @noargs
# @set FIXTURE_DIR string Fixture directory
# @set PROJECT_ROOT string Project path through the link
setup_linked_project() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/real/proj"
  make_link "${FIXTURE_DIR}/real" "${FIXTURE_DIR}/link"
  PROJECT_ROOT="${FIXTURE_DIR}/link/proj"
  init_path_environ
}

# @description Register a TEMP holding a newline followed by FIXTURE_DIR, which is outside every
#              other default directory: split at the newline, it would be allowed on its own.
# @noargs
# @set FIXTURE_DIR string Fixture directory holding a.md
# @set TEMP string Value holding a newline
setup_newline_temp() {
  setup_path_environ
  make_fixture_dir || return
  : >"${FIXTURE_DIR}/a.md"
  TEMP="/no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
  init_path_environ 2>/dev/null || true
}

# --- test body ---
# @description normalize_path prints the bash form of a path that is in an allowed directory, and rejects any
#              other. Scenarios: default and --allow directories, names, links, realpath failures, UNC and
#              drive paths per shell, and unusable values.
Describe "T-RUN-PTH: normalize_path"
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

        It "[Normal] T-RUN-PTH-11: keeps the default directories with --allow"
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

        It "[Edge] T-RUN-PTH-12: fails for an invalid --allow value although the path is in a default directory"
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
    BeforeEach 'setup_links'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a path through a link"
      Describe "Then: [T-01-01] - prints the link name, without following it"
        It '[Normal] T-RUN-PTH-52: accepts a link inside the allowed directory'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/link/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/a.md"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-53: accepts a path under an allowed directory that is a link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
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
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/link/new/sub/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/new/sub/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-RUN-PTH-56: applies ".." to the link name, not to its target'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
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
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          : >"${FIXTURE_DIR}/outside/a.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-02-02] - accepts a missing rest below the link"
        It '[Edge] T-RUN-PTH-58: accepts a missing directory and file below the link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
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
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          ln -s "${FIXTURE_DIR}/outside/none.md" "${FIXTURE_DIR}/allowed/leak.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/leak.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/leak.md"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-98: applies ".." to the name of a link that points outside'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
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
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          : >"${FIXTURE_DIR}/outside.md"
          ln -s "${FIXTURE_DIR}/outside.md" "${FIXTURE_DIR}/allowed/f.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/f.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/f.md"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-PTH-60: prints the name of a file link that points inside"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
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
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          ln -s "${FIXTURE_DIR}/allowed/none.md" "${FIXTURE_DIR}/allowed/dangling.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/dangling.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/dangling.md"
          The stderr should eq ""
        End

        It "[Normal] T-RUN-PTH-62: accepts a dangling link used as a directory"
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          ln -s "${FIXTURE_DIR}/allowed/none" "${FIXTURE_DIR}/allowed/gone"
          When call normalize_path "${FIXTURE_DIR}/allowed/gone/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/gone/a.md"
          The stderr should eq ""
        End
      End
    End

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
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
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

  Describe "Given: LOCALAPPDATA is set"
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

  # normalize_path reads a drive path in the form of the current shell
  Describe "Given: the uname values of WSL and a Windows PROJECT_ROOT"
    BeforeEach 'setup_wsl_project_root'

    Describe "When: normalize_path is called"
      Describe "Then: [T-06-01] - accepts the path under the mount root"
        It '[Normal] T-RUN-PTH-13: puts a relative path under the converted ProjectRoot'
          When call normalize_path 'a'
          The status should be success
          The output should eq "/mnt/c/proj/a"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-14: accepts a drive path under a drive --allow directory'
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
        It '[Edge] T-RUN-PTH-15: rejects ".." of a drive path'
          use_plain_uname
          When call normalize_path 'C:/a/../b' --allow '/c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:/a/../b"
        End

        It '[Edge] T-RUN-PTH-39: does not read a drive path without ".." as /<letter>'
          use_plain_uname
          When call normalize_path 'C:\a\b' --allow '/c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:\a\b"
        End
      End
    End
  End

  Describe "Given: a link that points outside the allowed directory, and paths written with //"
    BeforeEach 'setup_slash_link'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called on WSL"
      Describe "Then: [T-06-03] - reads // as a local path and keeps the link name"
        It '[Normal] T-RUN-PTH-35: accepts a // path under a // --allow directory'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/outlink"
          When call normalize_path "/${FIXTURE_DIR}/allowed/outlink/a.md" --allow "/${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-36: accepts it when the allowed directory comes from a // TEMP'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/outlink"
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
        It '[Error] T-RUN-PTH-40: rejects ".." in a UNC path under an allowed share'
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
        It '[Error] T-RUN-PTH-41: rejects an uppercase drive directory /C/'
          When call normalize_path '/C/proj/a'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /C/proj/a"
        End

        It '[Error] T-RUN-PTH-42: rejects a drive --allow that this shell does not convert'
          use_plain_uname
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
        It '[Error] T-RUN-PTH-43: does not resolve ".." of an allowed directory'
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

        It "[Error] T-RUN-PTH-44-$1: rejects $2"
          When call normalize_path "/c/proj/$3" --allow "/c/proj"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/proj/$3"
        End
      End

      Describe "Then: [T-06-10] - accepts every character of the allow-list"
        It '[Normal] T-RUN-PTH-45: accepts "+_.~:()-" in a directory and a name'
          When call normalize_path '/c/proj/a+_.~:()-/f' --allow '/c/proj/a+_.~:()-'
          The status should be success
          The output should eq '/c/proj/a+_.~:()-/f'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-06-12] - accepts \"@\" in a directory and a name"
        It '[Normal] T-RUN-PTH-47: accepts a path under node_modules/@types'
          When call normalize_path '/c/proj/node_modules/@types/a@b.ts' --allow '/c/proj/node_modules/@types'
          The status should be success
          The output should eq '/c/proj/node_modules/@types/a@b.ts'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-06-11] - fails on an --allow directory holding another character"
        It '[Error] T-RUN-PTH-46: does not read "*" of an --allow directory as a pattern'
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
        It '[Normal] T-RUN-PTH-48: admits the share of an --allow written with a trailing "/"'
          When call normalize_path '//srv/share' --allow '//srv/share/'
          The status should be success
          The output should eq "//srv/share"
          The stderr should eq ""
        End

        It '[Normal] T-RUN-PTH-49: prints a path without repeated and trailing "/"'
          When call normalize_path '//srv/share//x/' --allow '//srv//share'
          The status should be success
          The output should eq "//srv/share/x"
          The stderr should eq ""
        End

        It '[Edge] T-RUN-PTH-50: does not admit the server of an allowed share'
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
        It '[Error] T-RUN-PTH-51: rejects a path ending with a newline'
          When call normalize_path $'/c/proj/a\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: path not accessible: /c/proj/a'
        End

        It '[Error] T-RUN-PTH-91: fails for an --allow value ending with a newline'
          When call normalize_path '/c/proj/a' --allow $'/c/proj\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /c/proj"
        End
      End
    End
  End

  Describe "Given: a project used under a linked directory"
    BeforeEach 'setup_linked_project'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a relative path"
      Describe "Then: [T-06-04] - accepts it under the link name"
        It '[Normal] T-RUN-PTH-37: accepts a path of a tree reached through a link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call normalize_path 'a.md'
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/proj/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: TEMP holds a newline followed by a directory"
    BeforeEach 'setup_newline_temp'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a path under that directory"
      Describe "Then: [T-06-05] - does not allow the directory after the failed registration"
        It '[Error] T-RUN-PTH-38: rejects a path that only the split TEMP would admit'
          When call normalize_path "${FIXTURE_DIR}/a.md"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/a.md"
        End
      End
    End
  End
End
