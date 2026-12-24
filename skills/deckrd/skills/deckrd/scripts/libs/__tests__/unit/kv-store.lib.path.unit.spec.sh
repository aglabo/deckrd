#!/usr/bin/env bash
# kv-store.lib.path.spec.sh - ShellSpec unit tests for kv-store.lib.sh (path resolution)
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

_RUNTIME_LIBS_DIR="$(cd "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs" && pwd)"

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

. "${_RUNTIME_LIBS_DIR}/bootstrap.lib.sh"
bootstrap --no-finalize
. "${_RUNTIME_LIBS_DIR}/kv-store.lib.sh"

Describe "kv-store.lib.sh"

  Describe "T-LIB-KPFP: _kv_file_path"
    Describe "Given: a Windows path (backslash separated)"
      Describe "When: _kv_file_path is called"
        It "Then: [Normal] T-LIB-KPFP-01: .\\session becomes ./session.kv"
          When call _kv_file_path '.\session'
          The status should equal 0
          The output should equal "./session.kv"
        End

        It "Then: [Normal] T-LIB-KPFP-02: foo\\bar\\session becomes foo/bar/session.kv"
          When call _kv_file_path 'foo\bar\session'
          The status should equal 0
          The output should equal "foo/bar/session.kv"
        End

        It "Then: [Edge] T-LIB-KPFP-03: .\\session.json becomes ./session.kv"
          When call _kv_file_path '.\session.json'
          The status should equal 0
          The output should equal "./session.kv"
        End
      End
    End

    Describe "Given: a path plus file name form"
      Describe "When: _kv_file_path is called"
        It "Then: [Normal] T-LIB-KPFP-04: the directory path is kept and .kv is appended"
          When call _kv_file_path "/foo/bar/session"
          The status should equal 0
          The output should equal "/foo/bar/session.kv"
        End

        It "Then: [Normal] T-LIB-KPFP-05: a deep directory path is kept"
          When call _kv_file_path "/path/to/dir/name"
          The status should equal 0
          The output should equal "/path/to/dir/name.kv"
        End

        It "Then: [Edge] T-LIB-KPFP-06: the directory part is kept even for a path with a hidden directory"
          When call _kv_file_path "/home/user/.config/.project.json"
          The status should equal 0
          The output should equal "/home/user/.config/.project.kv"
        End
      End
    End

    Describe "Given: a file name only (no directory path)"
      Describe "When: _kv_file_path is called"
        It "Then: [Normal] T-LIB-KPFP-07: a file name without a directory just gets .kv appended"
          When call _kv_file_path "session"
          The status should equal 0
          The output should equal "session.kv"
        End

        It "Then: [Edge] T-LIB-KPFP-08: a dot-leading file name only just gets .kv appended"
          When call _kv_file_path ".project"
          The status should equal 0
          The output should equal ".project.kv"
        End
      End
    End

    Describe "Given: a path with the ./ prefix"
      Describe "When: _kv_file_path is called"
        It "Then: [Normal] T-LIB-KPFP-09: ./session becomes ./session.kv"
          When call _kv_file_path "./session"
          The status should equal 0
          The output should equal "./session.kv"
        End

        It "Then: [Edge] T-LIB-KPFP-10: ./.project becomes ./.project.kv"
          When call _kv_file_path "./.project"
          The status should equal 0
          The output should equal "./.project.kv"
        End
      End
    End

    Describe "Given: a path ending with / (no file name)"
      Describe "When: _kv_file_path is called"
        It "Then: [Error] T-LIB-KPFP-11: /foo/bar/ returns 1 and prints Error: to stderr"
          When call _kv_file_path "/foo/bar/"
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPFP-12: only / returns 1 and prints Error: to stderr"
          When call _kv_file_path "/"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: a path with an invalid basename (with directory)"
      Describe "When: _kv_file_path is called"
        It "Then: [Error] T-LIB-KPFP-13: a basename starting with a digit returns 1 and prints Error:"
          When call _kv_file_path "/foo/bar/1invalid"
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPFP-14: a basename with spaces returns 1 and prints Error:"
          When call _kv_file_path "/foo/bar/my file"
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPFP-15: a basename with @ returns 1 and prints Error:"
          When call _kv_file_path "/foo/bar/my@store"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: an invalid basename only (no directory)"
      Describe "When: _kv_file_path is called"
        It "Then: [Error] T-LIB-KPFP-16: a file name only starting with a digit returns 1 and prints Error:"
          When call _kv_file_path "1invalid"
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPFP-17: a file name only with spaces returns 1 and prints Error:"
          When call _kv_file_path "my file"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: empty paths or paths with spaces"
      It "Then: [Error] T-LIB-KPFP-18: an empty path returns 1"
        When call _kv_file_path ""
        The status should equal 1
        The stderr should include "must not be empty"
      End

      It "Then: [Error] T-LIB-KPFP-19: a file name with surrounding whitespace returns 1"
        When call _kv_file_path " session "
        The status should equal 1
        The stderr should include "invalid basename"
      End

      It "Then: [Edge] T-LIB-KPFP-20: spaces in the directory part are kept"
        When call _kv_file_path "/my dir/session"
        The status should equal 0
        The output should equal "/my dir/session.kv"
      End
    End
  End

  Describe "T-LIB-KPSP: kv_store_path"
    Describe "Given: DECKRD_LOCAL_DATA=/tmp/deckrd-test"
      Before "export DECKRD_LOCAL_DATA=/tmp/deckrd-test"

      Describe "Given: a file name only (no directory)"
        Describe "When: kv_store_path is called"
          It "Then: [Normal] T-LIB-KPSP-01: session -> it is DECKRD_LOCAL_DATA/session.kv"
            When call kv_store_path "session"
            The status should equal 0
            The output should equal "/tmp/deckrd-test/session.kv"
          End

          It "Then: [Normal] T-LIB-KPSP-02: .project -> it is DECKRD_LOCAL_DATA/.project.kv"
            When call kv_store_path ".project"
            The status should equal 0
            The output should equal "/tmp/deckrd-test/.project.kv"
          End

          It "Then: [Normal] T-LIB-KPSP-03: session.json -> it is DECKRD_LOCAL_DATA/session.kv"
            When call kv_store_path "session.json"
            The status should equal 0
            The output should equal "/tmp/deckrd-test/session.kv"
          End
        End
      End

      Describe "Given: a path with a directory"
        Describe "When: kv_store_path is called"
          It "Then: [Normal] T-LIB-KPSP-04: /foo/bar/session -> /foo/bar/session.kv (DECKRD_LOCAL_DATA is not used)"
            When call kv_store_path "/foo/bar/session"
            The status should equal 0
            The output should equal "/foo/bar/session.kv"
          End

          It "Then: [Normal] T-LIB-KPSP-05: ./session -> it is ./session.kv"
            When call kv_store_path "./session"
            The status should equal 0
            The output should equal "./session.kv"
          End

          It "Then: [Normal] T-LIB-KPSP-06: /foo/bar/session.json -> it is /foo/bar/session.kv"
            When call kv_store_path "/foo/bar/session.json"
            The status should equal 0
            The output should equal "/foo/bar/session.kv"
          End
        End
      End

      Describe "Given: a Windows path (backslash separated)"
        Describe "When: kv_store_path is called"
          It "Then: [Normal] T-LIB-KPSP-07: foo\\bar\\session -> it is foo/bar/session.kv"
            When call kv_store_path 'foo\bar\session'
            The status should equal 0
            The output should equal "foo/bar/session.kv"
          End
        End
      End

      Describe "Given: error cases"
        Describe "When: kv_store_path is called"
          It "Then: [Error] T-LIB-KPSP-08: /foo/bar/ returns 1 and prints Error:"
            When call kv_store_path "/foo/bar/"
            The status should equal 1
            The stderr should include "Error:"
          End

          It "Then: [Error] T-LIB-KPSP-09: a file name only starting with a digit returns 1 and prints Error:"
            When call kv_store_path "1invalid"
            The status should equal 1
            The stderr should include "Error:"
          End

          It "Then: [Error] T-LIB-KPSP-10: a path with an invalid basename returns 1 and prints Error:"
            When call kv_store_path "/foo/bar/1invalid"
            The status should equal 1
            The stderr should include "Error:"
          End
        End
      End
    End

    Describe "Given: DECKRD_LOCAL_DATA unset"
      Before "unset DECKRD_LOCAL_DATA"

      Describe "Given: a file name only (no directory)"
        Describe "When: kv_store_path is called"
          It "Then: [Error] T-LIB-KPSP-11: returns 1 and prints Error: to stderr"
            When call kv_store_path "session"
            The status should equal 1
            The stderr should include "Error:"
          End
        End
      End

      Describe "Given: a path with a directory"
        Describe "When: kv_store_path is called"
          It "Then: [Normal] T-LIB-KPSP-12: returns 0 because it does not depend on DECKRD_LOCAL_DATA"
            When call kv_store_path "/foo/bar/session"
            The status should equal 0
            The output should equal "/foo/bar/session.kv"
          End
        End
      End
    End

    Describe "Given: empty values"
      It "Then: [Error] T-LIB-KPSP-13: an empty path returns 1"
        When call kv_store_path ""
        The status should equal 1
        The stderr should include "must not be empty"
      End

      It "Then: [Error] T-LIB-KPSP-14: an empty DECKRD_LOCAL_DATA returns 1 for a bare file name"
        DECKRD_LOCAL_DATA=""
        When call kv_store_path "session"
        The status should equal 1
        The stderr should include "DECKRD_LOCAL_DATA is not set"
      End

      It "Then: [Error] T-LIB-KPSP-15: a trailing slash is reported under the name kv_store_path"
        When call kv_store_path 'foo\'
        The status should equal 1
        The stderr should include "Error: kv_store_path: path must not end with '/': 'foo/'"
      End
    End
  End

  Describe "T-LIB-KPNF: _kv_normalize_filename"
    Describe "Given: normal file names (no leading dot / with extension)"
      Describe "When: _kv_normalize_filename is called"
        It "Then: [Normal] T-LIB-KPNF-01: a file name without an extension is returned as is"
          When call _kv_normalize_filename "session"
          The status should equal 0
          The output should equal "session"
        End

        It "Then: [Normal] T-LIB-KPNF-02: the .json extension is removed"
          When call _kv_normalize_filename "kv.json"
          The status should equal 0
          The output should equal "kv"
        End

        It "Then: [Normal] T-LIB-KPNF-03: a file name without an extension (name) is returned as is"
          When call _kv_normalize_filename "name"
          The status should equal 0
          The output should equal "name"
        End
      End
    End

    Describe "Given: edge cases (multiple dots / leading dot)"
      Describe "When: _kv_normalize_filename is called"
        It "Then: [Edge] T-LIB-KPNF-04: for a file name with multiple dots, only the last extension is removed"
          When call _kv_normalize_filename "my.store.json"
          The status should equal 0
          The output should equal "my.store"
        End

        It "Then: [Edge] T-LIB-KPNF-05: a leading dot with no extension is returned as is"
          When call _kv_normalize_filename ".project"
          The status should equal 0
          The output should equal ".project"
        End

        It "Then: [Edge] T-LIB-KPNF-06: a leading dot plus an extension has only the extension removed"
          When call _kv_normalize_filename ".project.json"
          The status should equal 0
          The output should equal ".project"
        End

        It "Then: [Edge] T-LIB-KPNF-07: .env.json becomes .env"
          When call _kv_normalize_filename ".env.json"
          The status should equal 0
          The output should equal ".env"
        End

        It "Then: [Edge] T-LIB-KPNF-08: .env without an extension is returned as is"
          When call _kv_normalize_filename ".env"
          The status should equal 0
          The output should equal ".env"
        End
      End
    End

    Describe "Given: a file name with consecutive dots"
      Describe "When: _kv_normalize_filename is called"
        It "Then: [Edge] T-LIB-KPNF-09: a..json becomes a (consecutive dots are normalized)"
          When call _kv_normalize_filename "a..json"
          The status should equal 0
          The output should equal "a"
        End

        It "Then: [Edge] T-LIB-KPNF-10: my..store..json becomes my.store"
          When call _kv_normalize_filename "my..store..json"
          The status should equal 0
          The output should equal "my.store"
        End

        It "Then: [Edge] T-LIB-KPNF-11: ..project becomes .project"
          When call _kv_normalize_filename "..project"
          The status should equal 0
          The output should equal ".project"
        End

        It "Then: [Edge] T-LIB-KPNF-12: ...project.json becomes .project"
          When call _kv_normalize_filename "...project.json"
          The status should equal 0
          The output should equal ".project"
        End
      End
    End

    Describe "Given: a valid file name containing digits"
      Describe "When: _kv_normalize_filename is called"
        It "Then: [Normal] T-LIB-KPNF-13: a name of letters plus digits is returned as is"
          When call _kv_normalize_filename "session1"
          The status should equal 0
          The output should equal "session1"
        End

        It "Then: [Normal] T-LIB-KPNF-14: a name of prefix plus letters plus digits is returned as is"
          When call _kv_normalize_filename ".v1"
          The status should equal 0
          The output should equal ".v1"
        End

        It "Then: [Normal] T-LIB-KPNF-15: a version-style name is returned as is"
          When call _kv_normalize_filename "v1.0"
          The status should equal 0
          The output should equal "v1"
        End
      End
    End

    Describe "Given: invalid file names (validation error)"
      Describe "When: _kv_normalize_filename is called"
        It "Then: [Error] T-LIB-KPNF-16: an empty string returns 1 and prints Error: to stderr"
          When call _kv_normalize_filename ""
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPNF-17: a name with spaces returns 1 and prints Error: to stderr"
          When call _kv_normalize_filename "my file"
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPNF-18: a name with a slash returns 1 and prints Error: to stderr"
          When call _kv_normalize_filename "foo/bar"
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPNF-19: a name with @ returns 1 and prints Error: to stderr"
          When call _kv_normalize_filename "my@store"
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPNF-20: a name of only . returns 1 and prints Error: to stderr"
          When call _kv_normalize_filename "."
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPNF-21: the name .. returns 1 and prints Error: to stderr"
          When call _kv_normalize_filename ".."
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPNF-22: the name __ returns 1 and prints Error: to stderr"
          When call _kv_normalize_filename "__"
          The status should equal 1
          The stderr should include "Error:"
        End

        It "Then: [Error] T-LIB-KPNF-23: a name starting with a digit returns 1 and prints Error: to stderr"
          When call _kv_normalize_filename "1start"
          The status should equal 1
          The stderr should include "Error:"
        End
      End
    End

    Describe "Given: boundary names"
      It "Then: [Edge] T-LIB-KPNF-24: a single letter is valid"
        When call _kv_normalize_filename "a"
        The status should equal 0
        The output should equal "a"
      End

      It "Then: [Error] T-LIB-KPNF-25: surrounding whitespace is not trimmed and returns 1"
        When call _kv_normalize_filename " name "
        The status should equal 1
        The stderr should include "invalid basename"
      End
    End
  End

End
