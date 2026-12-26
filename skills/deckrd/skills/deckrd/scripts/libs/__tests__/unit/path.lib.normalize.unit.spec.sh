#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/path.lib.normalize.unit.spec.sh
# @(#) : BDD unit tests for normalize_path of path.lib.sh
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

# @description Set TEMP to a missing directory, a newline and FIXTURE_DIR. Split at the newline, the second
#              half would be an allowed directory of its own. FIXTURE_DIR is outside every other default directory.
setup_newline_temp() {
  make_fixture_dir || return
  : >"${FIXTURE_DIR}/a.md"
  TEMP="/no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
  init_path_environ 2>/dev/null || true
}

# @description Make <fixture>/allowed/real/deep and <fixture>/outside, then the links alias -> allowed,
#              allowed/link -> allowed/real, allowed/deeplink -> allowed/real/deep and allowed/outlink -> outside.
setup_links() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/allowed/real/deep" "${FIXTURE_DIR}/outside"
  make_link "${FIXTURE_DIR}/allowed" "${FIXTURE_DIR}/alias"
  make_link "${FIXTURE_DIR}/allowed/real" "${FIXTURE_DIR}/allowed/link"
  make_link "${FIXTURE_DIR}/allowed/real/deep" "${FIXTURE_DIR}/allowed/deeplink"
  make_link "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/allowed/outlink"
}

# @description Make <fixture>/real/proj and the link <fixture>/link -> <fixture>/real, and use the project
#              under the link name.
setup_linked_project() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/real/proj"
  make_link "${FIXTURE_DIR}/real" "${FIXTURE_DIR}/link"
  PROJECT_ROOT="${FIXTURE_DIR}/link/proj"
  init_path_environ
}

# @description Make <fixture>/dir/sub.
setup_dir() {
  make_fixture_dir || return
  mkdir -p "${FIXTURE_DIR}/dir/sub"
}

# @description Call normalize_path where the realpath command cannot be found.
without_realpath() {
  local PATH=/nonexistent
  normalize_path "$@"
}

# @description Make realpath fail for FAIL_PATH only.
stub_failing_realpath() {
  realpath() {
    [[ $4 != "$FAIL_PATH" ]] || return 1
    command realpath "$@"
  }
}

# @description Log the arguments of each realpath call, then run the command.
spy_realpath() {
  realpath() {
    printf '%s\n' "$*" >>"${FIXTURE_DIR}/realpath.log"
    command realpath "$@"
  }
}

# @description Print each logged call that is not "-m -s -- <path without a leading //>".
bad_realpath_calls() {
  local line
  while IFS= read -r line; do
    [[ $line == "-m -s -- "* && $line != "-m -s -- //"* ]] || printf '%s\n' "$line"
  done <"${FIXTURE_DIR}/realpath.log"
}

# @description Make <fixture>/dir and spy on realpath.
setup_spy_dir() {
  make_fixture_dir || return
  mkdir "${FIXTURE_DIR}/dir"
  spy_realpath
}

# @description Use a Windows PROJECT_ROOT on WSL.
setup_wsl_project_root() {
  STUB_UNAME_S="Linux"
  STUB_UNAME_R="$_WSL_R"
  PROJECT_ROOT='C:\proj'
  init_path_environ
}

# @description Make <fixture>/allowed/outlink -> <fixture>/outside, and answer uname as WSL does.
setup_slash_link() {
  make_fixture_dir || return
  mkdir "${FIXTURE_DIR}/allowed" "${FIXTURE_DIR}/outside"
  make_link "${FIXTURE_DIR}/outside" "${FIXTURE_DIR}/allowed/outlink"
  STUB_UNAME_S="Linux"
  STUB_UNAME_R="$_WSL_R"
}

# @description Set the uname values of a plain Linux. setup_path_environ has already defined the stub.
setup_plain_uname() {
  STUB_UNAME_S="Linux"
  STUB_UNAME_R="$_PLAIN_R"
}

# --- test body ---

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

        It "[Error] T-LIB-NPTH-71: rejects the --allow=<dir> form"
          When call normalize_path '/etc/x' --allow=/etc
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid argument: --allow=/etc"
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
    BeforeEach 'setup_links'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a path through a link"
      Describe "Then: [T-01-07] - judges the names as written, without following the link"
        It '[Normal] T-LIB-NPTH-44: keeps a link name inside the allowed directory'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/link/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/link/a.md"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-NPTH-45: accepts an allowed directory that is a link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/alias/a.md" --allow "${FIXTURE_DIR}/alias"
          The status should be success
          The output should eq "${FIXTURE_DIR}/alias/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-47: applies ".." to the link name, not its target'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/deeplink/../a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-48: accepts a file below a link that points outside'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          : >"${FIXTURE_DIR}/outside/a.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-49: applies ".." to the name of a link that points outside'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          When call normalize_path "${FIXTURE_DIR}/allowed/outlink/../a.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/a.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-50: judges a file link that points outside by its name'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
          : >"${FIXTURE_DIR}/outside.md"
          ln -s "${FIXTURE_DIR}/outside.md" "${FIXTURE_DIR}/allowed/f.md"
          When call normalize_path "${FIXTURE_DIR}/allowed/f.md" --allow "${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/f.md"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-NPTH-51: accepts a dangling link whose target is outside'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/link"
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
    BeforeEach 'setup_linked_project'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a relative path"
      Describe "Then: [T-01-07] - accepts it under the link name"
        It '[Normal] T-LIB-NPTH-52: accepts a relative path of a project reached through a link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/link"
          When call normalize_path 'a.md'
          The status should be success
          The output should eq "${FIXTURE_DIR}/link/proj/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: an existing directory under a temporary directory"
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
    BeforeEach 'setup_slash_link'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with paths written with //"
      Describe "Then: [T-01-10] - reads // as a local path and keeps the link name"
        It '[Normal] T-LIB-NPTH-66: reads "//" as a local path on WSL and keeps the link name'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/allowed/outlink"
          When call normalize_path "/${FIXTURE_DIR}/allowed/outlink/a.md" --allow "/${FIXTURE_DIR}/allowed"
          The status should be success
          The output should eq "${FIXTURE_DIR}/allowed/outlink/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL"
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
