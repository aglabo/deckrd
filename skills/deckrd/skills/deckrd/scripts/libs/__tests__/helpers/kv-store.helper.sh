#!/usr/bin/env bash
# kv-store.helper.sh - helpers of the kv-store.lib.store.*.unit.spec.sh files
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
# @arg $3 string Path passed to kv_save and kv_load
# @return kv_save exit code if it fails, otherwise kv_load exit code
_round_trip_key1() {
  kv_set "$1" "key1" "$2"
  kv_save "$1" "$3" || return
  kv_init "$1" 'key1|default'
  kv_load "$1" "$3"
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
