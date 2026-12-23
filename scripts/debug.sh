#!/bin/bash

set -xe

DEBUGGER_CONFIG_PATH=""
export EMULATOR_MONITOR_PIPE_PATH="/tmp/qemu-monitor"
export EMULATOR_MONITOR_PIPE_INPUT_PATH="$EMULATOR_MONITOR_PIPE_PATH.in"
export EMULATOR_MONITOR_PIPE_OUTPUT_PATH="$EMULATOR_MONITOR_PIPE_PATH.out"
export START_SCRIPT_PATH=""

cleanup() {
  trap - INT TERM EXIT KILL

  echo "quit" > "$EMULATOR_MONITOR_PIPE_INPUT_PATH"

  teardown_async_runtime

  if [[ -p "$EMULATOR_MONITOR_PIPE_INPUT_PATH" ]]; then
    rm "$EMULATOR_MONITOR_PIPE_INPUT_PATH" 
  fi

  if [[ -p "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH" ]]; then
    rm "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH"
  fi

  printf "Shutdown complete.\n"
}

init_emulator_monitor() {
  if [[ ! -p "$EMULATOR_MONITOR_PIPE_INPUT_PATH" && ! -p "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH" ]]; then
    mkfifo "$EMULATOR_MONITOR_PIPE_INPUT_PATH" "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH"
  # elif [[ ! -f "$EMULATOR_MONITOR_PIPE_INPUT_PATH" ]]; then
  #   echo "Cannot create pipe. '$EMULATOR_MONITOR_PIPE_INPUT_PATH' already exists" >&2
  #   exit 1
  # elif [[ ! -f "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH" ]]; then
  #   echo "Cannot create pipe. '$EMULATOR_MONITOR_PIPE_OUTPUT_PATH' already exists" >&2
  #   exit 1
  fi
}

launch_debugger() {
  gdb -x "$DEBUGGER_CONFIG_PATH"
}

run_emulator() {
  "$START_SCRIPT_PATH" -s -S -monitor pipe:"$EMULATOR_MONITOR_PIPE_PATH"
}

setup() {
  trap cleanup INT TERM EXIT KILL

  local CURRENT_WORKING_DIR="$(pwd)"
  local SCRIPT_DIR="$(cd $(dirname "$0") && pwd)"
  local ASYNC_SCRIPT_PATH="$SCRIPT_DIR/async.sh"
  START_SCRIPT_PATH="$SCRIPT_DIR/start.sh"
  DEBUGGER_CONFIG_PATH="$SCRIPT_DIR/../config/bootloader.gdb"

  cd "$CURRENT_WORKING_DIR"
  source "$ASYNC_SCRIPT_PATH"

  init_emulator_monitor
}

setup
export -f run_emulator
exec_async run_emulator
launch_debugger
cleanup

