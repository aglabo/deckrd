#!/usr/bin/env bash
# src: runners/run-actionlint.sh
# @(#) : action lint runner
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1091

set -euo pipefail

# Init directory variables
# shellcheck source=runners/libs/init-vars.lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/libs/init-vars.lib.sh"

# load utility library
# shellcheck source=runners/libs/utils.lib.sh
. "${_AGLA_LIB_DIR}/utils.lib.sh"

# load argument parser library
# shellcheck source=runners/libs/args.lib.sh
. "${_AGLA_LIB_DIR}/args.lib.sh"

# @description Parse arguments: every argument is passed through
# @arg $@ Command line arguments
# @set ARGS_REST All arguments, unmodified
_parse_args() {
  args_init
  args_passthrough
  parse_args "$@"
}

# @description Run arbitre with the checked-in config,
#              or with the global config when the checked-in one is absent
# @arg $@ Arguments forwarded to arbitre
# @exitcode 1 A config path is rejected
# @exitcode 78 No config file
# @exitcode Exit code of arbitre otherwise
main() {
  _parse_args "$@"
  local configFile
  # shellcheck disable=SC2016 # ${NAME} is expanded by resolve_configs
  configFile="$(resolve_configs strict \
    configs/arbitre.yaml \
    arbitre.yaml \
    '${XDG_CONFIG_HOME}/global-configs/arbitre.yaml' \
    '${HOME}/.config/global-configs/arbitre.yaml')" || report_config_error $? arbitre.yaml || return

  arbitre --config-file "$configFile" "${ARGS_REST[@]+"${ARGS_REST[@]}"}"
}

if [[ ${BASH_SOURCE[0]} == "${0}" ]]; then
  main "$@"
  exit $?
fi
