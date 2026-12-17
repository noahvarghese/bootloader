#!/bin/bash

local BACKGROUND_PGIDS=""
local CURRENT_WORKING_DIR="$(pwd)"
local DEBUGGER_CONFIG_FILE_NAME="config/bootloader.gdb"
local DEBUGGER_CONFIG_PATH=""
local EMULATOR_MONITOR_PIPE_PATH="/tmp/qemu-monitor"
local EMULATOR_MONITOR_PIPE_INPUT_PATH="$EMULATOR_MONITOR_PIPE_PATH.in"
local EMULATOR_MONITOR_PIPE_OUTPUT_PATH="$EMULATOR_MONITOR_PIPE_PATH.out"
local EMULATOR_PID=""
local EMULATOR_WATCHER_PID=""
local MAIN_PID=$$
local SCRIPT_DIR=""
local START_SCRIPT_PATH=""

async() {
  set -m

  local ASYNC_FUNCTION="$1"
  shift

  (
    "$ASYNC_FUNCTION" "$@"
    local STATUS=$?
    kill -s KILL "$MAIN_PID" 2>/dev/null
    exit "$STATUS"
  ) &

  local PROCESS_ID=$!
  local GROUP_ID=$(ps -o pgid= -p "$PROCESS_ID" | tr -d ' ')

  if [[ -z "$BACKGROUND_PGIDS" ]]; then
    BACKGROUND_PGIDS="$GROUP_ID"
  else
    BACKGROUND_PGIDS="$BACKGROUND_PGIDS $GROUP_ID"
  fi

  set +m
}

cleanup() {
  trap - INT TERM EXIT KILL

  if [[ -n "$EMULATOR_WATCHER_PID" && $(kill -n 0 "$EMULATOR_WATCHER_PID" 2>/dev/null) ]]; then
    kill -s TERM "$EMULATOR_WATCHER_PID"
    wait "$EMULATOR_WATCHER_PID"
  fi

  if [[ -n "$EMULATOR_PID" && $(kill -n 0 "$EMULATOR_PID" 2>/dev/null) ]]; then
    kill -s TERM "$EMULATOR_PID"
    wait "$EMULATOR_PID"
  fi

  if [[ -f "$EMULATOR_MONITOR_PIPE_INPUT_PATH" ]]; then
    rm "$EMULATOR_MONITOR_PIPE_INPUT_PATH" 
  fi

  if [[ -f "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH" ]]; then
    rm "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH"
  fi

  printf "Shutdown complete.\n"
}

init_emulator_monitor() {
  if [[ ! -f "$EMULATOR_MONITOR_PIPE_INPUT_PATH" && ! -f "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH" ]]; then
    mkfifo "$EMULATOR_MONITOR_PIPE_INPUT_PATH" "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH"
  elif [[ ! -f "$EMULATOR_MONITOR_PIPE_INPUT_PATH" ]]; then
    echo "Cannot create pipe. '$EMULATOR_MONITOR_PIPE_INPUT_PATH' already exists" >&2
    exit 1
  elif [[ ! -f "$EMULATOR_MONITOR_PIPE_OUTPUT_PATH" ]]; then
    echo "Cannot create pipe. '$EMULATOR_MONITOR_PIPE_OUTPUT_PATH' already exists" >&2
    exit 1
  fi
}

launch_debugger() {
  gdb -x "$DEBUGGER_CONFIG_PATH"
}

run_emulator() {
  "$START_SCRIPT_PATH" -s -S -monitor pipe:$EMULATOR_MONITOR_PIPE_PATH,server,nowait
  echo "$START_SCRIPT_PATH" -s -S -monitor pipe:$EMULATOR_MONITOR_PIPE_PATH,server,nowait
  # "$START_SCRIPT_PATH" -s -S &
}

setup() {
  trap cleanup INT TERM EXIT KILL

  SCRIPT_DIR="$(cd $(dirname "$0") && pwd)"
  START_SCRIPT_PATH="$SCRIPT_DIR/start.sh"
  DEBUGGER_CONFIG_PATH="$SCRIPT_DIR/../$DEBUGGER_CONFIG_FILE_NAME"

  cd "$CURRENT_WORKING_DIR"

  init_emulator_monitor
}

watch_emulator() {
  while kill -0 "$EMULATOR_PID" 2>/dev/null; do
    sleep 0.5
  done
}

setup
async run_emulator
async watch_emulator
sleep 3
launch_debugger

wait 

