#!/bin/bash


export ASYNC_RUNTIME_OWNER_PROCESS_ID=$$
export ASYNC_RUNTIME_TRACKED_BACKGROUND_PROCESS_GROUP_IDS=""
export ASYNC_RUNTIME_UNTRACKED_BACKGROUND_PROCESS_GROUP_IDS=""

exec_async() {
  set -m

  local ASYNC_FUNCTION="$1"
  shift

  call_async() {

  }

  (
    "$ASYNC_FUNCTION" "$@"
    local STATUS=$?
    teardown
    exit "$STATUS"
  ) &

  local ASYNC_CALL_PROCESS_ID=$!
  local ASYNC_CALL_PROCESS_GROUP_ID=$(ps -o pgid= -p "$ASYNC_CALL_PROCESS_ID" | tr -d ' ')

  ASYNC_RUNTIME_TRACKED_BACKGROUND_PROCESS_GROUP_IDS="$ASYNC_RUNTIME_TRACKED_BACKGROUND_PROCESS_GROUP_IDS $ASYNC_CALL_PROCESS_GROUP_ID"
  ASYNC_RUNTIME_TRACKED_BACKGROUND_PROCESS_GROUP_IDS=${ASYNC_RUNTIME_TRACKED_BACKGROUND_PROCESS_GROUP_IDS# } 
  set +m
}

init_async_runtime() {
  are_async_processes_healthy() {
    local ALL_PROCESSES_ALIVE=$(true)

    for PROCESS_GROUP_ID in "$ASYNC_RUNTIME_TRACKED_BACKGROUND_PROCESS_GROUP_IDS"; do
      is_process_alive $PROCESS_GROUP_ID
      if [[ $? > 0 ]]; then
        ALL_PROCESSES_ALIVE=$(false)
        break
      fi
    done

    return $ALL_PROCESSES_ALIVE;
  }

  is_owner_alive() {
    is_process_alive "$ASYNC_RUNTIME_OWNER_PROCESS_ID"
    return $?
  }

  is_process_alive() {
    kill -0 "$1" 2>/dev/null
    return $?
  }

  kill_process() {
    local PID="$1"

    if [[ -n "$PID" ]]; then
    is_process_alive "$PID"

    if [[ $? == 0 ]]; then
      kill -s EXIT $PID 2>/dev/null
      wait $PID
    fi
  }

  kill_owner() {
    kill_process "$ASYNC_RUNTIME_OWNER_PROCESS_ID"
  }

  kill_tracked_calls() {
    for PID in "$ASYNC_RUNTIME_TRACKED_BACKGROUND_PROCESS_GROUP_IDS"; do
      kill_process "$PID"
    done
  }

  kill_untracked_calls() {
    for PID in "$ASYNC_RUNTIME_UNTRACKED_BACKGROUND_PROCESS_GROUP_IDS"; do
      kill_process "$PID"
    done
  }

  poll() {
    local PREDICATE="$1"
    local INTERVAL="$2"

    while $(true); do
      sleep "$INTERVAL"
      if ! "$PREDICATE"; then
        break
      fi
    done
  }

  poll_async_processes() {
    poll are_async_processes_healthy 0.5
    teardown
  }

  poll_owner_process() {
    poll is_owner_alive 0.5
    teardown
  }

  teardown() {
    trap - INT TERM EXIT KILL

    kill_owner
    kill_tracked_calls
    kill_untracked_calls
  }

  trap teardown INT TERM EXIT KILL

  (
    poll_async_processes
    local STATUS=$?
    teardown
    exit "$STATUS"
  ) &

  ASYNC_RUNTIME_UNTRACKED_BACKGROUND_PROCESS_GROUP_IDS=$!

  (
    poll_owner_process 
    local STATUS=$?
    teardown
    exit "$STATUS"
  ) &

  ASYNC_RUNTIME_UNTRACKED_BACKGROUND_PROCESS_GROUP_IDS="$ASYNC_RUNTIME_UNTRACKED_BACKGROUND_PROCESS_GROUP_IDS $!"
}

export -f init_async_runtime
export -f exec_async

setsid bash -c "init_async_runtime" >/dev/null 2>&1 < /dev/null &
ASYNC_RUNTIME_UNTRACKED_BACKGROUND_PROCESS_GROUP_IDS="$ASYNC_RUNTIME_UNTRACKED_BACKGROUND_PROCESS_GROUP_IDS $!"
