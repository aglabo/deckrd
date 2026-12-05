#!/usr/bin/env bash
# scripts/libs/ai-runner.sh - Run AI model with prompt and return response
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT
#
# @version 0.1.0
# USAGE: dot-source this file, do NOT execute directly.
#   . "$(dirname "${BASH_SOURCE[0]}")/ai-runner.lib.sh"

if [[ -n ${_AI_RUNNER_LOADED:-} ]]; then
  return 0
fi
readonly _AI_RUNNER_LOADED=1

# resolve_ai_cli - Resolve AI model name to CLI command name
#
# @arg $1  string  AI model identifier: "<org>/<model>" or "<model>"
# @stdout  string  CLI command name (e.g. "claude", "codex", "gemini")
# @exitcode 0  Success
# @exitcode 1  Unknown model / empty argument
resolve_ai_cli() {
  local model="${1:-}"

  if [[ -z $model ]]; then
    return 1
  fi

  case "$model" in
    anthropic/* | claude-* | default | sonnet | opus | haiku | sonnet-1m | opusplan)
      echo "claude"
      ;;
    openai/* | gpt-* | o1-* | o3-*)
      echo "codex"
      ;;
    googleai/* | google/* | gemini-*)
      echo "gemini"
      ;;
    github/* | github-copilot/* | copilot/*)
      echo "copilot"
      ;;
    opencode/*)
      echo "opencode"
      ;;
    *)
      return 1
      ;;
  esac

  return 0
}

# validate_ai_model - Validate AI model identifier
#
# @arg $1  string  AI model identifier: "<org>/<model>" or "<model>"
# @stdout  string  The identifier as given (when valid)
# @stderr  string  Error message (when invalid)
# @exitcode 0  Valid model identifier
# @exitcode 1  Invalid model identifier or empty argument
validate_ai_model() {
  local model="${1:-}"

  if [[ -z $model ]]; then
    echo "Error: AI model is required" >&2
    return 1
  fi

  # <provider>/ with an empty model is invalid
  if [[ $model == */ ]]; then
    echo "Error: unknown AI model: ${model}" >&2
    return 1
  fi

  if resolve_ai_cli "$model" > /dev/null 2>&1; then
    echo "$model"
    return 0
  fi

  echo "Error: unknown AI model: ${model}" >&2
  return 1
}

# resolve_ai_model - Validate and normalize AI model identifier per provider rules
#
# Validates the model name per provider and strips the provider prefix.
# Providers without a known format (copilot, opencode) return the model part as is.
#
# @arg $1  string  AI model identifier: "<provider>/<model>" or "<model>"
# @stdout  string  Normalized model name (when valid)
# @stderr  string  Error message (when invalid)
# @exitcode 0  Valid
# @exitcode 1  Invalid or empty argument
resolve_ai_model() {
  local model="${1:-}"

  if [[ -z $model ]]; then
    echo "Error: AI model is required" >&2
    return 1
  fi

  # <provider>/ with an empty model is invalid
  if [[ $model == */ ]]; then
    local provider="${model%/}"
    echo "Error: model name is required after provider: ${provider}" >&2
    return 1
  fi

  local raw_model
  case "$model" in
    anthropic/*)
      raw_model="${model#anthropic/}"
      case "$raw_model" in
        claude-*) echo "$raw_model" ;;
        *)
          echo "Error: invalid model for anthropic: ${raw_model}" >&2
          return 1
          ;;
      esac
      ;;
    claude-* | default | sonnet | opus | haiku | sonnet-1m | opusplan)
      echo "$model"
      ;;
    openai/*)
      raw_model="${model#openai/}"
      case "$raw_model" in
        gpt-* | o1-* | o3-*) echo "$raw_model" ;;
        *)
          echo "Error: invalid model for openai: ${raw_model}" >&2
          return 1
          ;;
      esac
      ;;
    gpt-* | o1-* | o3-*)
      echo "$model"
      ;;
    googleai/*)
      raw_model="${model#googleai/}"
      case "$raw_model" in
        gemini-*) echo "$raw_model" ;;
        *)
          echo "Error: invalid model for google: ${raw_model}" >&2
          return 1
          ;;
      esac
      ;;
    google/*)
      raw_model="${model#google/}"
      case "$raw_model" in
        gemini-*) echo "$raw_model" ;;
        *)
          echo "Error: invalid model for google: ${raw_model}" >&2
          return 1
          ;;
      esac
      ;;
    gemini-*)
      echo "$model"
      ;;
    github/*)
      raw_model="${model#github/}"
      case "$raw_model" in
        claude-* | gpt-* | gemini-* | grok-*) echo "$raw_model" ;;
        *)
          echo "Error: invalid model for copilot: ${raw_model}" >&2
          return 1
          ;;
      esac
      ;;
    github-copilot/*)
      raw_model="${model#github-copilot/}"
      case "$raw_model" in
        claude-* | gpt-* | gemini-* | grok-*) echo "$raw_model" ;;
        *)
          echo "Error: invalid model for copilot: ${raw_model}" >&2
          return 1
          ;;
      esac
      ;;
    copilot/*)
      raw_model="${model#copilot/}"
      case "$raw_model" in
        claude-* | gpt-* | gemini-* | grok-*) echo "$raw_model" ;;
        *)
          echo "Error: invalid model for copilot: ${raw_model}" >&2
          return 1
          ;;
      esac
      ;;
    opencode/*)
      raw_model="${model#opencode/}"
      echo "$raw_model"
      ;;
    *)
      echo "Error: unknown AI model: ${model}" >&2
      return 1
      ;;
  esac

  return 0
}

# _build_ai_command - Build CLI command array for given CLI and model
#
# Prompt is passed via stdin (pipe). Do NOT include prompt in the array.
#
# The argv must not depend on the caller's cwd: run_ai does not cd, so a CLI with
# cwd restrictions gets the flags that lift them here.
#
# codex flags (never conditional):
# - --skip-git-repo-check: codex exec refuses to start outside a trusted directory,
#   and codex-cli 0.157 does so with exit 0 and empty stdout.
# - --ignore-user-config: keeps the MCP servers of ~/.codex/config.toml from starting
#   and writing into the cwd; -c 'mcp_servers={}' does not stop them (tables merge).
#   Auth stays (CODEX_HOME); ~/.codex/AGENTS.md is still read. Every config.toml
#   setting is dropped, including those that permit command execution, so never use
#   this flag where codex must run commands (deckrd-review / code-reviewer).
#   See docs/specs/mcp-servers.md, "Isolating Codex from the user's MCP servers".
# - -s read-only: the CLI needs no write access; only the caller of run_ai writes files.
# - --color never: stdout holds the response only, without ANSI codes.
#
# @arg $1  string   CLI name (e.g. "claude", "codex")
# @arg $2  string   AI model identifier
# @arg $3  nameref  Array variable to store the command (passed by name)
# @exitcode 0  Success
# @exitcode 1  Unknown CLI
_build_ai_command() {
  local cli="$1"
  local model="$2"
  local -n _cmd_ref="$3"
  local _ai_options=()

  case "$cli" in
    claude)
      # Claude aliases are passed as-is; claude CLI resolves them natively.
      case "$model" in
        default)
          _ai_options=()
          ;;
        sonnet-1m)
          _ai_options=("--model" "sonnet" "--context-window" "1000000")
          ;;
        opusplan)
          _ai_options=("--model" "opusplan" "--thinking")
          ;;
        *)
          _ai_options=("--model" "$model")
          ;;
      esac
      _ai_options+=("--strict-mcp-config" "--mcp-config" '{"mcpServers":{}}')
      _cmd_ref=("claude" "${_ai_options[@]}" "-p")
      ;;
    codex)
      # See the header for these flags
      _cmd_ref=("codex" "exec" "--model" "$model" "--skip-git-repo-check" "--ignore-user-config" "-s" "read-only" "--color" "never")
      ;;
    gemini)
      _cmd_ref=("gemini" "--model" "$model")
      ;;
    copilot)
      # Extract model name after prefix (github/<model>, github-copilot/<model>, copilot/<model>)
      local copilot_model="${model#*/}"
      case "$copilot_model" in
        claude-* | gpt-* | gemini-* | grok-*)
          _cmd_ref=("copilot" "--model" "$copilot_model")
          ;;
        *)
          return 1
          ;;
      esac
      ;;
    opencode)
      _cmd_ref=("opencode" "run" "--model" "$model")
      ;;
    *)
      return 1
      ;;
  esac
}

# resolve_ai_timeout - Resolve the timeout (in seconds) used to run an AI CLI
#
# Priority: positional arg > DECKRD_AI_TIMEOUT > default (300).
# The only place that defines the default.
#
# @arg $1  int     Timeout in seconds. Empty or omitted falls back to DECKRD_AI_TIMEOUT
# @stdout  int     Resolved timeout in seconds (no trailing newline)
# @exitcode 0  Always succeeds; the value itself is validated by timeout(1)
resolve_ai_timeout() {
  printf '%s' "${1:-${DECKRD_AI_TIMEOUT:-300}}"
}

# _ai_stdin_is_tty - Check whether stdin is a terminal (a function so ShellSpec can replace it)
#
# @exitcode 0  stdin is a terminal
# @exitcode 1  stdin is not a terminal (pipe, redirect, closed)
_ai_stdin_is_tty() {
  [[ -t 0 ]]
}

# run_ai - Run AI model with prompt via stdin pipe and return response
#
# @arg $1  string  AI model identifier: "<org>/<model>" or "<model>"
# @arg $2  int     Timeout in seconds. Empty or omitted falls back to DECKRD_AI_TIMEOUT,
#                  then to 300. See resolve_ai_timeout. It bounds the stdin read and the
#                  CLI run separately, so the worst-case total wait is 2 x this value
# @stdin   string  Prompt text. Required: it MUST be piped in. A terminal stdin or an
#                  empty pipe is an error, never a request with an empty prompt
# @stdout  string  AI response only. The 1 / 2 / 3 / 4 / 124 error branches write nothing
# @stderr  string  Error reason on failure
# @exitcode 0    Success
# @exitcode 1    Unknown model / empty argument
# @exitcode 2    CLI command not found
# @exitcode 3    stdin is a terminal, is empty, or cannot be read
# @exitcode 4    The CLI exited 0 with an empty response
# @exitcode 124  Timeout exceeded (while reading stdin or running the CLI)
#
# The timeout bounds only the wait of run_ai. A producer that never sends EOF
# (e.g. `{ printf p; sleep infinity; } | run_ai sonnet 1`) makes run_ai return 124,
# but the pipeline waits for the producer. Bounding it is the job of the pipeline owner.
#
# Usage:
#   # source and call must be separate commands
#   . "<path>/ai-runner.lib.sh"
#   echo "prompt" | run_ai "sonnet"
#   echo "prompt" | run_ai "openai/gpt-4o" 30
#
#   # NG: `.` takes echo as an argument, and stdin is empty
#   #   . "<path>/ai-runner.lib.sh" echo "prompt" | run_ai "sonnet"
run_ai() {
  local model="${1:-}"
  local timeout_sec
  timeout_sec="$(resolve_ai_timeout "${2:-}")"

  if [[ -z $model ]]; then
    echo "Error: model is required" >&2
    return 1
  fi

  local cli
  cli=$(resolve_ai_cli "$model") || {
    echo "Error: unknown model: $model" >&2
    return 1
  }

  if ! command -v "$cli" > /dev/null 2>&1; then
    echo "Error: CLI not found: $cli" >&2
    return 2
  fi

  local _AI_CMD=()
  _build_ai_command "$cli" "$model" _AI_CMD || {
    echo "Error: unsupported model for $cli: $model" >&2
    return 1
  }

  # A terminal would block cat; an empty stdin would hide the cause in a CLI error
  if _ai_stdin_is_tty; then
    echo "Error: prompt must be piped via stdin (model: $model)" >&2
    return 3
  fi

  # The read is under timeout too, as a stalled producer would block forever.
  # Assign apart from local (keeps the status of cat), inside an if condition
  # (keeps the caller's errexit from exiting before the diagnostics)
  local prompt read_status
  if prompt=$(timeout "$timeout_sec" cat); then
    read_status=0
  else
    read_status=$?
  fi

  if [[ $read_status -eq 124 ]]; then
    echo "Error: timeout after ${timeout_sec}s while reading the prompt from stdin (model: $model)" >&2
    return 124
  fi

  if [[ $read_status -ne 0 ]]; then
    echo "Error: failed to read prompt from stdin (model: $model)" >&2
    return 3
  fi

  if [[ -z $prompt ]]; then
    echo "Error: empty prompt on stdin (model: $model)" >&2
    return 3
  fi

  # In a condition for the same errexit reason as the read above
  local output exit_code
  if output=$(timeout "$timeout_sec" "${_AI_CMD[@]}" <<< "$prompt"); then
    exit_code=0
  else
    exit_code=$?
  fi

  if [[ $exit_code -eq 124 ]]; then
    echo "Error: timeout after ${timeout_sec}s (model: $model)" >&2
    return 124
  fi

  # Exit 0 with no response is a failure (codex-cli 0.157 refuses to start that way).
  # Nothing on stdout; stderr alone gives the reason
  if [[ $exit_code -eq 0 && -z $output ]]; then
    echo "Error: ${cli} exited 0 without a response (model: $model); see its stderr above" >&2
    return 4
  fi

  echo "$output"
  return $exit_code
}
