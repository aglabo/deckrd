#!/usr/bin/env bash
# src: ./skills/deckrd/skills/deckrd/scripts/libs/project.lib.sh
# @(#) : .project.json read / write
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: source this file, do NOT execute directly.
#   . "${DECKRD_LIB_DIR}/project.lib.sh"

if [[ -n ${_PROJECT_LOADED:-} ]]; then
  return 0
fi
readonly _PROJECT_LOADED=1

# shellcheck source=skills/deckrd/skills/deckrd/scripts/libs/session.lib.sh
# shellcheck disable=SC1091
. "${DECKRD_LIB_DIR}/session.lib.sh"

# project_load - Load created_at, project_type and ai_model of .project.json into a store
#
# A missing file loads empty values. A JSON false is loaded as empty (absent), while the
# string "false" is kept. Only a ":json" key tells them apart, so the file is loaded twice.
# An object or array value of any of the three keys rejects the file.
#
# @arg $1 string .project.json file path
# @arg $2 string Store name to load into
# @return 0 on success, 1 if session_load rejects the file
project_load() {
  local file="$1" store="$2" json_store=_project_load_json key
  session_init "$store" $'created_at\nproject_type\nai_model'
  session_init "$json_store" $'created_at:json\nproject_type:json\nai_model:json'
  session_load "$file" "$store" 2> /dev/null || return 1
  session_load "$file" "$json_store" 2> /dev/null || return 1

  for key in created_at project_type ai_model; do
    [[ $(session_get "$json_store" "$key") != false ]] || session_set "$store" "$key" ""
  done
}

# project_load_init - Load created_at and a stored ai_model of .project.json into a store
#
# A missing file loads empty values. A JSON false `created_at` is loaded as empty, while the
# string "false" is kept; only a ":json" key tells them apart, so the file is loaded twice.
# `ai_model` holds the decoded string only when the file holds a non-empty string, else empty.
# It is not a plain key in these loads, so an object or array value does not reject the file.
# An object or array `created_at` does. `project_type` is not read.
#
# @arg $1 string .project.json file path
# @arg $2 string Store name to load into
# @return 0 on success, 1 if session_load rejects the file
project_load_init() {
  local file="$1" store="$2" read_store=_project_load_init json_store=_project_load_json
  local model_store=_project_load_model created_at ai_model=""
  session_init "$read_store" $'created_at\nai_model:json'
  session_init "$json_store" created_at:json
  session_load "$file" "$read_store" 2> /dev/null || return 1
  session_load "$file" "$json_store" 2> /dev/null || return 1
  created_at=$(session_get "$read_store" created_at)
  [[ $(session_get "$json_store" created_at) != false ]] || created_at=""

  # A plain key decodes the JSON string
  if _session_is_present_string "$(session_get "$read_store" ai_model)"; then
    session_init "$model_store" ai_model
    session_load "$file" "$model_store" 2> /dev/null
    ai_model=$(session_get "$model_store" ai_model)
  fi

  session_init "$store" $'created_at\nai_model'
  session_set "$store" created_at "$created_at"
  session_set "$store" ai_model "$ai_model"
}

# project_save - Write the six project keys to .project.json
#
# The keys are merged into an existing file (session_save); other keys are kept. A missing
# file and its parent directories are created. The write goes through a temporary file and
# mv (kv_save), so a failure leaves neither a partial file nor a temporary file.
# The kv_save message is suppressed; the caller reports the failure.
#
# @arg $1 string .project.json file path
# @arg $2 string project
# @arg $3 string project_type
# @arg $4 string prog
# @arg $5 string ai_model
# @arg $6 string created_at
# @arg $7 string updated_at
# @return 0 on success, 1 if session_save fails
project_save() {
  local store=_project_save
  session_init "$store" $'project\nproject_type\nprog\nai_model\ncreated_at\nupdated_at'
  session_set "$store" project "$2"
  session_set "$store" project_type "$3"
  session_set "$store" prog "$4"
  session_set "$store" ai_model "$5"
  session_set "$store" created_at "$6"
  session_set "$store" updated_at "$7"
  session_save "$1" "$store" 2> /dev/null
}
