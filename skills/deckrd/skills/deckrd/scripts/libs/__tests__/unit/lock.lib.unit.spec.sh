#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/unit/lock.lib.unit.spec.sh
# @(#) : ShellSpec tests for lock.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

# --- test foundation ---

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/__tests__/spec_helper.sh"

# --- test target ---

# The caller's DECKRD_LOCK_WAIT must not reach the library: an invalid value makes the load fail
unset DECKRD_LOCK_WAIT

Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
# The cases assign DECKRD_LOCAL_TEMP, so keep the runtime variables writable
bootstrap_finalize() { :; }
Include "${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/lock.lib.sh"

# --- internal helpers ---

# _lk_setup - point DECKRD_LOCAL_TEMP at a directory that does not exist yet
#
# @set _LK_ROOT the temporary root
# @set DECKRD_LOCAL_TEMP a non-existent subdirectory of the root
# @return 0 on success
_lk_setup() {
  _LK_ROOT="$(make_spec_tmpdir)"
  DECKRD_LOCAL_TEMP="${_LK_ROOT}/temp"
}

# _lk_cleanup - remove the temporary root
#
# @return 0 on success
_lk_cleanup() { rm -rf "$_LK_ROOT"; }

# _lk_list_root - list everything under the temporary root
#
# @stdout path of each entry
# @return 0 on success
_lk_list_root() { find "$_LK_ROOT" -mindepth 1; }

# _lk_get_path_and_list - call _lock_get_path, then list the temporary root
#
# @arg $@ string Arguments of _lock_get_path
# @stdout the path, then the entries found under the root
# @return 0 on success
_lk_get_path_and_list() {
  _lock_get_path "$@" && _lk_list_root
}

# _lk_get_path_rejected - call _lock_get_path and check that it rejects the arguments
#
# Passes only if the status is 1, stdout is empty and nothing is created under the root.
# The reason stays on stderr for the caller to assert.
#
# @arg $@ string Arguments of _lock_get_path
# @stdout "rejected" when all of the above hold, otherwise what was found
# @return 0 when rejected as described, 1 otherwise
_lk_get_path_rejected() {
  local out rc found
  out="$(_lock_get_path "$@")"
  rc=$?
  found="$(_lk_list_root)"
  if [[ "$rc" -eq 1 && -z "$out" && -z "$found" ]]; then
    echo "rejected"
    return 0
  fi
  printf 'status=%s stdout=[%s] found=[%s]\n' "$rc" "$out" "$found"
  return 1
}

# _lk_get_path_pair - call _lock_get_path twice and print both paths
#
# @arg $1-$3 string Arguments of the first call
# @arg $4-$6 string Arguments of the second call
# @stdout the first path, then the second path
# @return 0 on success
_lk_get_path_pair() {
  _lock_get_path "$1" "$2" "$3" && _lock_get_path "$4" "$5" "$6"
}

# --- tests ---

Describe "T-LK-GP: _lock_get_path"
  BeforeEach "_lk_setup"
  AfterEach "_lk_cleanup"

  Describe "Given: DECKRD_LOCAL_TEMP is a directory that does not exist"
    Describe "When: the path of ns1 mod1 tasks is requested"
      Describe "Then: [T-01-01-01] - prints the directory-form path and creates nothing"
        It "[Normal] T-LK-GP-01: prints the path with status 0"
          When call _lock_get_path ns1 mod1 tasks
          The output should equal "${DECKRD_LOCAL_TEMP}/deckrd/ns1/mod1/tasks.lock"
          The status should be success
        End

        It "[Normal] T-LK-GP-02: creates no file or directory"
          When call _lk_get_path_and_list ns1 mod1 tasks
          The output should equal "${DECKRD_LOCAL_TEMP}/deckrd/ns1/mod1/tasks.lock"
          The status should be success
        End
      End
    End

    Describe "When: names are valid under the whitelist"
      Describe "Then: [T-01-04] - prints the exact path with status 0 and creates nothing"
        Parameters
          "the kind task-id" ns1 mod1 task-id
          "the kind n-id" ns1 mod1 n-id
          "the kind task" ns1 mod1 task
          "the kind tasklist" ns1 mod1 tasklist
          "an underscore after the first letter" a_b mod1 tasks
          "a one-letter name" a mod1 tasks
        End

        It "[Normal] T-LK-GP-27: accepts $1 and creates nothing"
          When call _lk_get_path_and_list "$2" "$3" "$4"
          The output should equal "${DECKRD_LOCAL_TEMP}/deckrd/$2/$3/$4.lock"
          The status should be success
        End
      End
    End

    Describe "When: an argument is empty or missing"
      Describe "Then: [T-01-01] - fails with a reason on stderr and creates nothing"
        Parameters
          "an empty first argument" "" mod1 tasks
          "an empty second argument" ns1 "" tasks
          "an empty third argument" ns1 mod1 ""
          "a missing third argument" ns1 mod1
        End

        It "[Error] T-LK-GP-03: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: an argument could leave the lock directory"
      Describe "Then: [T-01-02] - fails with a reason on stderr and creates nothing"
        Parameters
          "a slash in the first argument" a/b mod1 tasks
          "a backslash in the second argument" ns1 'a\b' tasks
          "a newline in the third argument" ns1 mod1 $'a\nb'
          ". as the first argument" . mod1 tasks
          ".. as the second argument" ns1 .. tasks
        End

        It "[Edge] T-LK-GP-07: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: an argument does not start with a character of a-z"
      Describe "Then: [T-01-07] - fails with a reason on stderr and creates nothing"
        Parameters
          "a leading hyphen in the first argument" -x mod1 tasks
          "a leading tilde in the second argument" ns1 '~x' tasks
          "a leading space in the third argument" ns1 mod1 ' x'
          "a leading CR in the first argument" $'\rx' mod1 tasks
          "a leading digit in the second argument" ns1 1x tasks
          "a leading underscore in the third argument" ns1 mod1 _x
          "a leading uppercase letter in the first argument" Ax mod1 tasks
          "leading dots in the second argument" ns1 ... tasks
        End

        It "[Error] T-LK-GP-14: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: a later character is outside a-z, 0-9, _ and -"
      Describe "Then: [T-01-03] - fails with a reason on stderr and creates nothing"
        Parameters
          "a space inside the first argument" 'a b' mod1 tasks
          "a CR inside the second argument" ns1 $'a\rb' tasks
          "a colon inside the third argument" ns1 mod1 a:b
          "a dot inside the first argument" k.lock mod1 tasks
          "an uppercase letter inside the second argument" ns1 aB tasks
        End

        It "[Edge] T-LK-GP-22: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: a name is valid except for one character that the whitelist rejects"
      Describe "Then: [T-01-05] - fails with a reason on stderr and creates nothing"
        Parameters
          "a trailing newline in the first argument" $'ns1\n' mod1 tasks
          "a non-ASCII letter inside the second argument" ns1 $'caf\xc3\xa9' tasks
          "the one-character name 1 in the third argument" ns1 mod1 1
        End

        It "[Edge] T-LK-GP-32: rejects $1"
          When call _lk_get_path_rejected "${@:2}"
          The output should equal "rejected"
          The status should be success
          The error should be present
        End
      End
    End

    Describe "When: an argument is rejected"
      Describe "Then: [T-01-05-01] - the reason names the argument and quotes the value"
        It "[Error] T-LK-GP-36: reports invalid namespace and the value for a bad first argument"
          When call _lk_get_path_rejected a/b mod1 tasks
          The output should equal "rejected"
          The status should be success
          The error should include "invalid namespace"
          The error should include "a/b"
        End
      End
    End

    Describe "When: the second argument is rejected"
      Describe "Then: [T-01-02-01] - the reason names the module and quotes the value"
        It "[Error] T-LK-GP-37: reports invalid module and the quoted value for a bad second argument"
          When call _lk_get_path_rejected ns1 'a b' tasks
          The output should equal "rejected"
          The status should be success
          The error should include "invalid module"
          The error should include 'a\ b'
        End
      End
    End

    Describe "When: the third argument holds a newline"
      Describe "Then: [T-01-03-01] - the reason names the lock-type and stays on one line"
        It "[Edge] T-LK-GP-38: reports invalid lock-type with the newline quoted by %q"
          When call _lk_get_path_rejected ns1 mod1 $'a\nb'
          The output should equal "rejected"
          The status should be success
          The error should include "invalid lock-type"
          The error should include "\$'a\\nb'"
        End
      End
    End

    Describe "When: the rejection text is read"
      Describe "Then: [T-01-04-01] - the reason has no legacy text"
        It "[Error] T-LK-GP-39: omits invalid argument and the _lock_get_path: prefix"
          When call _lk_get_path_rejected a/b mod1 tasks
          The output should equal "rejected"
          The status should be success
          The error should not include "invalid argument"
          The error should not include "_lock_get_path:"
        End
      End
    End

    Describe "When: names contain hyphens"
      Describe "Then: [T-01-06] - paths of hyphenated names do not collide"
        It "[Edge] T-LK-GP-12: keeps a-b c and a b-c apart"
          When call _lk_get_path_pair a-b c tasks a b-c tasks
          The line 1 of output should equal "${DECKRD_LOCAL_TEMP}/deckrd/a-b/c/tasks.lock"
          The line 2 of output should equal "${DECKRD_LOCAL_TEMP}/deckrd/a/b-c/tasks.lock"
          The status should be success
        End
      End

      Describe "Then: [T-01-01-02] - a hyphenated kind stays one path element"
        It "[Edge] T-LK-GP-13: prints task-file.lock as one element"
          When call _lock_get_path ns1 mod1 task-file
          The output should equal "${DECKRD_LOCAL_TEMP}/deckrd/ns1/mod1/task-file.lock"
          The status should be success
        End
      End
    End
  End
End
