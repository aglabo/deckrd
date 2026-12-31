#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/bdd-session.unit.spec.sh
# @(#) : BDD unit tests for bdd-session.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016,SC2329

# --- Target ---

# The script under test, run as a subprocess
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/bdd-session.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/__tests__/helpers/bdd-session.helper.sh"

# --- Internal helpers ---

# Runs the script with no data directory set.
# $@: arguments of the script
_session_default() {
  _in_fixture bash "$_SCRIPT" "$@"
}

# Runs the script with a grep that fails in the strict literal check of the library.
# $@: arguments of the script
_session_broken_grep() {
  (
    grep() {
      [[ ${1:-} != -avxE ]] || return 2
      command grep "$@"
    }
    export -f grep
    _session "$@"
  )
}

# Prints a jq result of a session.json as one line.
# $1: jq filter
# $2: path of the file relative to the fixture directory (default: session.json)
_session_json() {
  jq -c "$1" "${_D}/${2:-session.json}"
}

# Prints the entries of the fixture directory and the checksum of each file
_snapshot() {
  (cd "$_D" && find . | sort && find . -type f -exec cksum {} + | sort)
}

# Runs a command and prints "data changed" after its output if it changed the fixture
# directory. The status is that of the command.
# $@: command
_unchanged() {
  local before status=0
  before="$(_snapshot)"
  "$@" || status=$?
  [[ "$(_snapshot)" == "$before" ]] || echo 'data changed'
  return "$status"
}

# Runs prog, active and get in turn, and stops at the first failure
_session_reads() {
  _session prog && _session active && _session get
}

# Runs the script and prints one line naming the arguments unless they are rejected:
# exit 1, empty stdout, non-empty stderr and an unchanged data directory.
# $@: arguments of the script
_expect_rejected() {
  local before after out status=0 errdir err
  errdir="$(make_spec_tmpdir)"
  before="$(_snapshot)"
  out="$(_session "$@" 2>"${errdir}/err")" || status=$?
  after="$(_snapshot)"
  err="$(cat "${errdir}/err")"
  rm -rf "$errdir"
  [[ $status == 1 && -z $out && -n $err && $after == "$before" ]] ||
    printf 'not rejected: [%s] status=%s stdout=[%s] stderr=[%s] data %s\n' \
      "$*" "$status" "$out" "$err" "$([[ $after == "$before" ]] && echo unchanged || echo changed)"
}

# Checks each command line, split at spaces, with _expect_rejected.
# $@: command lines
_rejects_lines() {
  local line
  for line in "$@"; do
    # shellcheck disable=SC2086 # split into the arguments
    _expect_rejected $line
  done
}

# Checks a command with each value appended, with _expect_rejected.
# $@: the command, "--", the values
_rejects_values() {
  local -a command=()
  while [[ $1 != -- ]]; do
    command+=("$1")
    shift
  done
  shift
  local value
  for value in "$@"; do
    _expect_rejected "${command[@]}" "$value"
  done
}

# Puts each bad content in turn at the path of a settings file and checks the commands on it
# with _rejects_lines. A broken file, a 0-byte file, an array and a directory are tried.
# $1: path relative to the fixture directory
# $@: command lines (from $2)
_rejects_bad_file() {
  local path="${_D}/$1" bad
  shift
  for bad in '{' '' '[]' directory; do
    rm -rf "$path"
    case $bad in
      directory) mkdir "$path" ;;
      *) printf '%s' "$bad" >"$path" ;;
    esac
    _rejects_lines "$@" | sed "s/\$/ with content: ${bad:-0-byte}/"
  done
}

# Tells whether the fixture session.json can still be read after chmod 000 (root, or a
# file system without modes)
_mode_000_stays_readable() {
  local status=1
  chmod 000 "${_D}/session.json"
  [[ ! -r "${_D}/session.json" ]] || status=0
  chmod 644 "${_D}/session.json"
  return "$status"
}

# Checks each command line with _expect_rejected while a file has mode 000. The snapshots
# of each line cannot read that file, and their messages are dropped.
# $1: path relative to the fixture directory
# $@: command lines (from $2)
_rejects_unreadable() {
  local path="${_D}/$1"
  shift
  chmod 000 "$path"
  _rejects_lines "$@" 2>/dev/null
  chmod 644 "$path"
}

# Makes a symlink to a target that need not exist. Git Bash on Windows needs
# MSYS=winsymlinks:nativestrict, or ln -s copies the target instead.
# $1: target
# $2: path of the link
_symlink() {
  MSYS=winsymlinks:nativestrict ln -s "$1" "$2" 2>/dev/null
}

# Succeeds when the host cannot make a symlink to a missing file
_no_dangling_symlink() {
  local probe made=0
  probe="$(make_spec_tmpdir)"
  { _symlink "${probe}/missing" "${probe}/link" && [[ -L ${probe}/link ]]; } || made=1
  rm -rf "$probe"
  ((made != 0))
}

# --- Tests ---

Describe 'T-NL-BDS: bdd-session.sh'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'


  Describe 'Given: session.json and .project.json in the data directory'
    Describe 'When: prog is called'
      Describe 'Then: [T-01-01] - prog of session.json, else of .project.json'
        It '[Normal] T-NL-BDS-01: session.json prog wins over .project.json prog'
          _fixture_file session.json '{"prog":"go"}'
          _fixture_file .project.json '{"prog":"rust"}'
          When call _session prog
          The status should be success
          The stdout should equal 'go'
          The stderr should equal ''
        End

        It '[Normal] T-NL-BDS-02: session.json without prog falls back to .project.json'
          _fixture_file session.json '{"active":"ns/mod"}'
          _fixture_file .project.json '{"prog":"rust"}'
          When call _session prog
          The status should be success
          The stdout should equal 'rust'
          The stderr should equal ''
        End
      End

      Describe 'Then: [T-01-02] - what counts as a stored prog'
        It '[Edge] T-NL-BDS-03: the lang key is never read, even when it names a programming language'
          _fixture_file session.json '{"lang":"go"}'
          _fixture_file .project.json '{"lang":"shell","prog":"python"}'
          When call _session prog
          The status should be success
          The stdout should equal 'python'
        End

        It '[Edge] T-NL-BDS-04: empty prog in session.json falls back to .project.json'
          _fixture_file session.json '{"prog":""}'
          _fixture_file .project.json '{"prog":"typescript"}'
          When call _session prog
          The status should be success
          The stdout should equal 'typescript'
        End
      End
    End
  End

  Describe 'Given: session.json with an active module'
    Describe 'When: active is called'
      Describe 'Then: [T-02-01] - print the active module'
        It '[Normal] T-NL-BDS-05: active module of session.json is printed as a plain string'
          _fixture_file session.json '{"active":"bdd-coder/natural-language","prog":"shell"}'
          When call _session active
          The status should be success
          The stdout should equal 'bdd-coder/natural-language'
          The stderr should equal ''
        End
      End
    End
  End

  Describe 'Given: session.json with a bdd_coder entry'
    Describe 'When: get is called'
      Describe 'Then: [T-03-01] - print the bdd_coder entry as one line of JSON'
        It '[Normal] T-NL-BDS-06: a multi-line bdd_coder entry is printed compact on one line, without other keys'
          _fixture_file session.json '{
  "active": "ns/mod",
  "bdd_coder": {
    "item": "L-32",
    "checklist": null,
    "queue": [
      "L-32",
      "L-33"
    ],
    "index": 0
  }
}'
          When call _session get
          The status should be success
          The lines of stdout should equal 1
          The stdout should equal '{"item":"L-32","checklist":null,"queue":["L-32","L-33"],"index":0}'
        End
      End

      Describe 'Then: [T-03-02] - special characters in values'
        It '[Edge] T-NL-BDS-07: escaped newline and multibyte text stay inside the one JSON line'
          _fixture_file session.json '{"bdd_coder":{"item":"a\nb","note":"日本語 text"}}'
          When call _session get
          The status should be success
          The lines of stdout should equal 1
          The stdout should equal '{"item":"a\nb","note":"日本語 text"}'
        End
      End
    End
  End

  Describe 'Given: DECKRD_LOCAL_DATA is unset'
    Describe 'When: active is called'
      Describe 'Then: [T-04-01] - default data directory'
        It '[Normal] T-NL-BDS-08: unset DECKRD_LOCAL_DATA reads .local/deckrd of the project root'
          _fixture_file .local/deckrd/session.json '{"active":"ns/default"}'
          When call _session_default active
          The status should be success
          The stdout should equal 'ns/default'
        End
      End
    End
  End

  Describe 'Given: session.json that is a lang to prog migration candidate'
    Describe 'When: prog, active and get are called in turn'
      Describe 'Then: [T-04-02] - read commands write nothing'
        It '[Normal] T-NL-BDS-09: data directory is unchanged after prog, active and get'
          _fixture_file session.json '{"active":"ns/mod","lang":"go","bdd_coder":{"item":"L-1"}}'
          _fixture_file .project.json '{"prog":"rust"}'
          When call _unchanged _session_reads
          The status should be success
          The lines of stdout should equal 3
        End
      End
    End
  End

  Describe 'Given: a file or key is missing'
    Describe 'When: prog is called'
      Describe 'Then: [T-01-01] - a missing file or key prints nothing'
        It '[Normal] T-NL-BDS-20: the data directory does not exist'
          When call _session_in "${_D}/absent" prog
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
          The path "${_D}/absent" should not be exist
        End

        It '[Normal] T-NL-BDS-21: session.json has no prog and .project.json is missing'
          _fixture_file session.json '{"active":"ns/mod"}'
          When call _unchanged _session prog
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End

        It '[Normal] T-NL-BDS-22: session.json is missing and .project.json has no prog'
          _fixture_file .project.json '{"project_type":"app"}'
          When call _unchanged _session prog
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End
      End

      Describe 'Then: [T-01-02] - values that do not count as prog print nothing'
        It '[Edge] T-NL-BDS-23: lang is never used'
          _fixture_file session.json '{"lang":"typescript"}'
          _fixture_file .project.json '{"lang":"go"}'
          When call _unchanged _session prog
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End

        It '[Edge] T-NL-BDS-24: an empty string prog in both files'
          _fixture_file session.json '{"prog":""}'
          _fixture_file .project.json '{"prog":""}'
          When call _unchanged _session prog
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End

        It '[Edge] T-NL-BDS-25: a non-string prog'
          _fixture_file session.json '{"prog":5}'
          When call _unchanged _session prog
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End

        It '[Edge] T-NL-BDS-26: the default data directory has no files'
          When call _session_default prog
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
          The path "${_D}/.local" should not be exist
        End
      End
    End
  End

  Describe 'Given: session.json or its active is missing'
    Describe 'When: active is called'
      Describe 'Then: [T-02-01] - a missing file or key prints nothing'
        It '[Normal] T-NL-BDS-27: session.json is missing'
          When call _unchanged _session active
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End

        It '[Normal] T-NL-BDS-28: session.json has no active'
          _fixture_file session.json '{"prog":"shell"}'
          When call _unchanged _session active
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End
      End

      Describe 'Then: [T-02-02] - an active with no value prints nothing'
        It '[Edge] T-NL-BDS-29: null active'
          _fixture_file session.json '{"active":null}'
          When call _unchanged _session active
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End

        It '[Edge] T-NL-BDS-30: empty string active'
          _fixture_file session.json '{"active":""}'
          When call _unchanged _session active
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End
      End
    End
  End

  Describe 'Given: session.json or its bdd_coder is missing'
    Describe 'When: get is called'
      Describe 'Then: [T-03-01] - a missing file or key prints nothing'
        It '[Normal] T-NL-BDS-31: session.json is missing'
          When call _unchanged _session get
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End

        It '[Normal] T-NL-BDS-32: session.json has no bdd_coder'
          _fixture_file session.json '{"active":"ns/mod"}'
          When call _unchanged _session get
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End
      End

      Describe 'Then: [T-03-02] - a null bdd_coder prints nothing'
        It '[Edge] T-NL-BDS-33: null bdd_coder'
          _fixture_file session.json '{"active":"ns/mod","bdd_coder":null}'
          When call _unchanged _session get
          The status should be success
          The entire stdout should equal ''
          The entire stderr should equal ''
        End
      End
    End
  End

  Describe 'Given: session.json in the data directory'
    Describe 'When: set is called'
      Describe 'Then: [T-05-01] - replace the bdd_coder entry of session.json'
        It '[Normal] T-NL-BDS-40: all options are stored with their JSON types'
          _fixture_file session.json '{"active":"a/b"}'
          When call _session set --tasklist /r/t.tasklist.md --item L-02 --checklist /r/c.md \
            --status in-progress --queue '["L-02","L-03"]' --index 1
          The status should be success
          The value "$(_session_json '.bdd_coder | del(.updated_at)')" should equal \
            '{"tasklist":"/r/t.tasklist.md","item":"L-02","checklist":"/r/c.md","queue":["L-02","L-03"],"index":1,"status":"in-progress"}'
        End

        It '[Normal] T-NL-BDS-41: updated_at is the current time in UTC, whatever TZ is'
          _fixture_file session.json '{}'
          export TZ=JST-9
          before="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
          When call _session set --status done
          after="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
          The status should be success
          The value "$(_session_json '.bdd_coder.updated_at
            | type == "string" and test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$")')" should equal 'true'
          The value "$(_session_json ".bdd_coder.updated_at | . >= \"${before}\" and . <= \"${after}\"")" should equal 'true'
        End

        It '[Normal] T-NL-BDS-42: every other top-level key is kept'
          local others='{"active":"a/b","prog":"shell","modules":{"a/b":{"completed":["req"]}},"note":null}'
          _fixture_file session.json "$others"
          When call _session set --status done
          The status should be success
          The value "$(_session_json 'del(.bdd_coder)')" should equal "$others"
        End

        It '[Normal] T-NL-BDS-43: an existing entry is replaced as a whole'
          _fixture_file session.json '{"bdd_coder":{"item":"L-01","queue":["L-01"],"index":0,"extra":1}}'
          When call _session set --item L-02
          The status should be success
          The value "$(_session_json '.bdd_coder | keys | join(",")')" should equal \
            '"checklist,index,item,queue,status,tasklist,updated_at"'
          The value "$(_session_json '.bdd_coder | [.item, .queue, .index]')" should equal '["L-02",null,null]'
        End

        It '[Normal] T-NL-BDS-44: without DECKRD_LOCAL_DATA the entry goes to .local/deckrd of the project root'
          _fixture_file .local/deckrd/session.json '{}'
          When call _session_default set --status done
          The status should be success
          The value "$(_session_json '.bdd_coder.status' .local/deckrd/session.json)" should equal '"done"'
        End
      End

      Describe 'Then: [T-05-02] - empty, omitted and boundary values'
        BeforeEach '_fixture_file session.json "{}"'

        It '[Edge] T-NL-BDS-45: an empty --item is stored as null'
          When call _session set --item "" --status done
          The status should be success
          The value "$(_session_json '.bdd_coder | [.item, .status]')" should equal '[null,"done"]'
        End

        It '[Edge] T-NL-BDS-46: without any option every option field is present and null'
          When call _session set
          The status should be success
          The value "$(_session_json '.bdd_coder | del(.updated_at)')" should equal \
            '{"tasklist":null,"item":null,"checklist":null,"queue":null,"index":null,"status":null}'
          The value "$(_session_json '.bdd_coder.updated_at | type')" should equal '"string"'
        End

        It '[Edge] T-NL-BDS-47: an empty --queue is stored as null'
          When call _session set --queue ""
          The status should be success
          The value "$(_session_json '.bdd_coder.queue')" should equal 'null'
        End

        It '[Edge] T-NL-BDS-48: an empty --index is stored as null'
          When call _session set --index ""
          The status should be success
          The value "$(_session_json '.bdd_coder.index')" should equal 'null'
        End

        It '[Edge] T-NL-BDS-49: --index 0 stays the number 0'
          When call _session set --index 0
          The status should be success
          The value "$(_session_json '.bdd_coder.index')" should equal '0'
        End

        It '[Edge] T-NL-BDS-50: --queue [] stays an empty array'
          When call _session set --queue '[]'
          The status should be success
          The value "$(_session_json '.bdd_coder.queue')" should equal '[]'
        End

        It '[Edge] T-NL-BDS-51: quotes, backslash, space and multibyte text are stored unchanged'
          local value='/r/a "b" \c 日本.md'
          When call _session set --checklist "$value"
          The status should be success
          The value "$(jq -r '.bdd_coder.checklist' "${_D}/session.json")" should equal "$value"
        End
      End
    End
  End

  Describe 'Given: no session.json in the data directory'
    Describe 'When: set is called'
      Describe 'Then: [T-06-01] - warn, exit 0 and create nothing'
        It '[Edge] T-NL-BDS-60: an empty data directory stays empty'
          mkdir "${_D}/data"
          When call _session_in "${_D}/data" "${_SET_ARGS[@]}"
          The status should be success
          The stderr should include 'Warning:'
          The stderr should include 'session.json'
          The value "$(find "${_D}/data" -mindepth 1)" should equal ''
        End

        It '[Edge] T-NL-BDS-61: an absent data directory is not created'
          When call _session_in "${_D}/missing/data" "${_SET_ARGS[@]}"
          The status should be success
          The stderr should include 'Warning:'
          The stderr should include 'session.json'
          The path "${_D}/missing" should not be exist
        End
      End

      Describe 'Then: [T-06-02] - session.json is looked up through DECKRD_LOCAL_DATA'
        It '[Edge] T-NL-BDS-62: unset DECKRD_LOCAL_DATA checks .local/deckrd and does not create it'
          When call _session_default "${_SET_ARGS[@]}"
          The status should be success
          The stderr should include 'Warning:'
          The stderr should include '.local/deckrd'
          The path "${_D}/.local" should not be exist
        End

        It '[Edge] T-NL-BDS-63: the default location is not used when DECKRD_LOCAL_DATA has no session.json'
          mkdir "${_D}/data"
          _fixture_file .local/deckrd/session.json '{"active":"a/b"}'
          When call _session_in "${_D}/data" "${_SET_ARGS[@]}"
          The status should be success
          The stderr should include 'Warning:'
          The stderr should include 'session.json'
          The value "$(find "${_D}/data" -mindepth 1)" should equal ''
          The value "$(cat "${_D}/.local/deckrd/session.json")" should equal '{"active":"a/b"}'
        End
      End
    End
  End

  Describe 'Given: session.json in the data directory and bad arguments'
    Describe 'When: the script is called'
      Describe 'Then: [T-07-01] - exit 1 with a message and change nothing'
        BeforeEach '_fixture_file session.json "{\"active\":\"a/b\"}"'

        It '[Error] T-NL-BDS-80: a wrong command line shape'
          When call _rejects_lines '' 'bogus' 'set --bogus x' 'set extra' 'prog extra' 'active extra' 'get --bogus'
          The status should be success
          The entire stdout should equal ''
        End

        It '[Error] T-NL-BDS-81: an option without its value'
          When call _rejects_lines 'set --tasklist' 'set --item' 'set --checklist' 'set --status' 'set --queue' 'set --index'
          The status should be success
          The entire stdout should equal ''
        End

        It '[Error] T-NL-BDS-82: --queue that is not exactly one JSON array'
          When call _rejects_values set --queue -- '{}' '"a"' '1' 'null' '[1' '[] []'
          The status should be success
          The entire stdout should equal ''
        End

        It '[Error] T-NL-BDS-83: --index that is not a non-negative integer'
          When call _rejects_values set --index -- '-1' '1.5' '1e3' 'abc' '[0]'
          The status should be success
          The entire stdout should equal ''
        End

        Describe 'a --queue literal that only jq accepts'
          Parameters
            nan '[NaN]'
            leading-zero '[01]'
            plus-sign '[+1]'
            infinity '[Infinity]'
          End

          It "[Error] T-NL-BDS-92-$1: --queue $2 is rejected"
            When call _unchanged _session set --queue "$2"
            The status should equal 1
            The entire stdout should equal ''
            The stderr should include '--queue is not a JSON array'
          End
        End

        It '[Error] T-NL-BDS-94: a tool failure of the --queue check is not reported as a bad value'
          When call _unchanged _session_broken_grep set --queue '["a"]'
          The status should equal 1
          The entire stdout should equal ''
          The stderr should include "'grep' failed"
          The stderr should not include 'not a JSON array'
        End

        Describe 'an option followed by a word that starts with --'
          Parameters
            tasklist --tasklist --item
            item --item --status
            checklist --checklist --bogus
            status --status --
            queue --queue --index
            index --index --queue
          End

          It "[Error] T-NL-BDS-95-$1: $2 $3 is a missing value of $2"
            When call _unchanged _session set "$2" "$3"
            The status should equal 1
            The entire stdout should equal ''
            The stderr should include "missing value of $2"
          End
        End
      End
    End
  End

  Describe 'Given: a settings file that cannot be loaded'
    Describe 'When: the script is called'
      Describe 'Then: [T-08-01] - exit 1 with a message and change nothing'
        It '[Error] T-NL-BDS-84: prog does not fall back past a bad session.json'
          _fixture_file .project.json '{"prog":"rust"}'
          When call _rejects_bad_file session.json 'prog'
          The status should be success
          The entire stdout should equal ''
        End

        It '[Error] T-NL-BDS-85: prog rejects a bad .project.json it has to consult'
          _fixture_file session.json '{}'
          When call _rejects_bad_file .project.json 'prog'
          The status should be success
          The entire stdout should equal ''
        End

        It '[Error] T-NL-BDS-86: active and get reject a bad session.json'
          When call _rejects_bad_file session.json 'active' 'get'
          The status should be success
          The entire stdout should equal ''
        End

        It '[Error] T-NL-BDS-87: set rejects a bad session.json, and a directory is not a missing file'
          When call _rejects_bad_file session.json 'set --status running'
          The status should be success
          The entire stdout should equal ''
        End

        It '[Error] T-NL-BDS-97: set rejects a broken symlink, which is not a missing file'
          Skip if 'the host makes no symlink' _no_dangling_symlink
          _symlink "${_D}/target.json" "${_D}/session.json"
          When call _session set --status running
          The status should equal 1
          The entire stdout should equal ''
          The stderr should include 'session.json'
          The stderr should not include 'Warning:'
          The path "${_D}/target.json" should not be exist
          The path "${_D}/session.json" should be symlink
        End

        It '[Error] T-NL-BDS-88: an unreadable session.json is rejected'
          _fixture_file session.json '{"active":"a/b"}'
          Skip if 'a mode 000 file stays readable' _mode_000_stays_readable
          When call _unchanged _rejects_unreadable session.json 'prog' 'active' 'get' 'set --status running'
          The status should be success
          The entire stdout should equal ''
        End
      End
    End
  End

  Describe 'Given: inputs at the boundary of the rejection'
    Describe 'When: the script is called'
      Describe 'Then: [T-09-01] - reject only what is bad and needed'
        It '[Edge] T-NL-BDS-89: the smallest valid --index and --queue are accepted'
          _fixture_file session.json '{}'
          When call _session set --index 0 --queue '[]'
          The status should be success
          The value "$(_session_json '.bdd_coder | [.index, .queue]')" should equal '[0,[]]'
        End

        It '[Edge] T-NL-BDS-90: an argument error wins over the missing-session.json warning'
          When call _session set --index -1
          The status should equal 1
          The stderr should include '--index'
          The stderr should not include 'Warning:'
          The path "${_D}/session.json" should not be exist
        End

        It '[Edge] T-NL-BDS-93: NaN, 01 and the like inside a --queue string are accepted'
          _fixture_file session.json '{}'
          When call _session set --queue '["NaN","01","+1","Infinity"]'
          The status should be success
          The value "$(_session_json '.bdd_coder.queue')" should equal '["NaN","01","+1","Infinity"]'
        End

        It '[Edge] T-NL-BDS-96: a value starting with a single - is stored as is'
          _fixture_file session.json '{}'
          When call _session set --tasklist -t --item - --checklist -c --status -done
          The status should be success
          The value "$(_session_json '.bdd_coder | [.tasklist, .item, .checklist, .status]')" should equal \
            '["-t","-","-c","-done"]'
        End

        It '[Edge] T-NL-BDS-91: prog ignores a bad .project.json it does not consult'
          _fixture_file session.json '{"prog":"go"}'
          _fixture_file .project.json '{'
          When call _unchanged _session prog
          The status should be success
          The stdout should equal 'go'
        End
      End
    End
  End
End
