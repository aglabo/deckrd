#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/__tests__/helpers/kv-store.helper.sh
# @(#) : helpers of the kv-store.lib.store.*.unit.spec.sh files
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# _round_trip_key1 - Set key1, save the store, reinitialize it and load it back
#
# @arg $1 string Store name
# @arg $2 string Value of key1
# @arg $3 string Path without its .json extension; kv_save writes and kv_load reads "$3.json"
# @return kv_save exit code if it fails, otherwise kv_load exit code
_round_trip_key1() {
  kv_set "$1" "key1" "$2"
  kv_save "$1" "$3.json" || return
  kv_init "$1" 'key1|default'
  kv_load "$1" "$3.json"
}

# _set_key1_key2 - Set key1 to "a" and key2 to "b" in a store
#
# @arg $1 string Store name
_set_key1_key2() {
  kv_set "$1" "key1" "a"
  kv_set "$1" "key2" "b"
}

# _get_key1_key2 - Print the key1 and key2 values of a store as "key1,key2"
#
# @arg $1 string Store name
_get_key1_key2() {
  printf '%s,%s' "$(kv_get "$1" "key1")" "$(kv_get "$1" "key2")"
}

# _sorted_kv_all - Print the entries of a store as sorted "key=value" lines
#
# @arg $1 string Store name
_sorted_kv_all() {
  kv_all "$1" | sort
}

# _setup_changed_store - Initialize a store of key1 and key2 whose values differ from the defaults
#
# The defaults are "def1" and "def2", the current values "before1" and "before2".
#
# @arg $1 string Store name
_setup_changed_store() {
  kv_init "$1" $'key1|def1\nkey2|def2'
  kv_set "$1" "key1" "before1"
  kv_set "$1" "key2" "before2"
}

# _setup_data_tmpdir - Create the temp directory with an empty data/ in it
_setup_data_tmpdir() {
  setup_tmpdir
  mkdir "${NAMING_TMPDIR}/data"
}

# _init_saved_store - Initialize a store of key1 whose value "saved_val" differs from the default "default"
#
# @arg $1 string Store name
_init_saved_store() {
  kv_init "$1" 'key1|default'
  kv_set "$1" "key1" "saved_val"
}

# _init_ab_store - Initialize a store of a and b without defaults, holding "1" and "2"
#
# @arg $1 string Store name
_init_ab_store() {
  kv_init "$1" $'a|\nb|'
  kv_set "$1" "a" "1"
  kv_set "$1" "b" "2"
}

# _sorted_json - Print the JSON of a file compact, with sorted keys and LF line endings
#
# @arg $1 string File path
_sorted_json() {
  jq -S -c . "$1" | tr -d '\r'
}

# _snapshot_and_save - Copy the file to ${NAMING_TMPDIR}/orig, then run kv_save on it
#
# @arg $1 string Store name
# @arg $2 string File path (existing)
# @arg $@ string Segments
# @return kv_save exit code
_snapshot_and_save() {
  cp "$2" "${NAMING_TMPDIR}/orig"
  kv_save "$@"
}

# _write_data - Write a text and a newline to a file of data/
#
# @arg $1 string File name
# @arg $2 string Text of the file
_write_data() {
  printf '%s\n' "$2" > "${NAMING_TMPDIR}/data/$1"
}

# _delete_from - Write a JSON text to data/data.json and run kv_delete on it
#
# @arg $1 string Text of the file
# @arg $@ string Key and segments
# @return kv_delete exit code
_delete_from() {
  _write_data data.json "$1"
  shift
  kv_delete "${NAMING_TMPDIR}/data/data.json" "$@"
}

# _break_jq - Shadow jq so that a call fails when its arguments hold one of the texts; other calls run the real jq
#
# A failing call reads its stdin first, so the writer of a pipe gets no "Broken pipe". The probe "-n 1" does not.
#
# @arg $@ string Texts looked up literally in "$*". "-n 1" makes the probe fail too, so jq is reported as broken
_break_jq() {
  _BROKEN_JQ_CALLS=("$@")
  # shellcheck disable=SC2329 # called indirectly by the code under test
  jq() {
    local call
    for call in "${_BROKEN_JQ_CALLS[@]}"; do
      [[ $* == *"$call"* ]] || continue
      [[ $* == "-n 1" ]] || command cat > /dev/null
      return 1
    done
    command jq "$@"
  }
}

# _jq_record_args - Append every jq argument to ${NAMING_TMPDIR}/jq.args, then run the real jq; for jqexe
#
# @arg $@ string jq arguments
# @return jq exit code
_jq_record_args() {
  printf '%s\n' "$@" >> "${NAMING_TMPDIR}/jq.args"
  jq "$@"
}

# _jq_record_stdin - Append the standard input of jq to ${NAMING_TMPDIR}/jq.stdin, then run the real jq; for jqexe
#
# @arg $@ string jq arguments
# @return jq exit code
_jq_record_stdin() {
  tee -a "${NAMING_TMPDIR}/jq.stdin" | jq "$@"
}

# _jq_args_lack - Succeed if jq arguments were recorded and none of them holds a text
#
# @arg $1 string Text looked up literally
# @arg $2 string (optional) "-x": only an argument (line) that is exactly the text counts
_jq_args_lack() {
  [[ -s ${NAMING_TMPDIR}/jq.args ]] && ! grep -qF ${2:+"$2"} -- "$1" "${NAMING_TMPDIR}/jq.args"
}

# _break_printf - Shadow printf so that a call writes everything and then fails when its arguments hold a text
#
# ShellSpec prints the arguments of When with the same printf, so they must not hold the text.
#
# @arg $1 string Text looked up literally in "$*"
_break_printf() {
  _BROKEN_PRINTF_TEXT="$1"
  # shellcheck disable=SC2059,SC2329  # passes the format through; called by the code under test
  printf() {
    builtin printf "$@"
    [[ $* != *"$_BROKEN_PRINTF_TEXT"* ]]
  }
}

# _count_cr - Print the number of CR bytes of a file
#
# @arg $1 string File path
_count_cr() {
  tr -dc '\r' < "$1" | wc -c
}
