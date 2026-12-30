#!/usr/bin/env bash
# src: ./skills/bdd-coder/skills/bdd-coder/scripts/__tests__/helpers/bdd-session.helper.sh
# @(#) : fixture helpers of the bdd-session.sh specs; the spec sets _SCRIPT
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# Arguments of a full set command
_SET_ARGS=(set --tasklist t.md --item L-01 --checklist c.md --status in-progress)

# Functions
# Creates an empty fixture directory, used as the data directory.
# Sets _D to its absolute path
_setup_fixture() {
  _D="$(make_spec_tmpdir)"
}

# Removes the fixture directory
_teardown_fixture() {
  rm -rf "$_D"
}

# Creates a fixture file with the given content.
# $1: path relative to the fixture directory
# $2: content of the file
_fixture_file() {
  local path="${_D}/$1"
  mkdir -p "${path%/*}"
  printf '%s\n' "$2" > "$path"
}

# Runs a command in the fixture: it is the current directory and PROJECT_ROOT, and no data
# or skill directory is inherited. Every run of the script goes through here, so that a
# defect of the script cannot reach the .local/deckrd of the real project.
# $@: NAME=value settings and the command, as arguments of env
_in_fixture() {
  (cd "$_D" && env -u DECKRD_LOCAL_DATA -u DECKRD_ROOT -u DECKRD_LIB_DIR PROJECT_ROOT="$_D" "$@")
}

# Runs the script with a data directory.
# $1: data directory
# $@: arguments of the script
_session_in() {
  local data="$1"
  shift
  _in_fixture DECKRD_LOCAL_DATA="$data" bash "$_SCRIPT" "$@"
}

# Runs the script with the fixture as the data directory.
# $@: arguments of the script
_session() {
  _session_in "$_D" "$@"
}
