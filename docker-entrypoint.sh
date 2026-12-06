#!/bin/bash
# Runs aircast and airupnp side by side. Same environment variables as the
# 1activegeek/airconnect image:
#   AIRCAST_VAR / AIRUPNP_VAR  extra command-line options; the value "kill" skips that program.
# If either program exits, the container exits so Kubernetes restarts it.
set -u

AIRCAST_VAR="${AIRCAST_VAR-}"
AIRUPNP_VAR="${AIRUPNP_VAR--l 1000:2000}"

pids=()
start() {
  local name=$1 bin=$2 opts=$3
  if [ "$opts" = "kill" ]; then
    echo "[entrypoint] $name disabled (set to kill)"
    return
  fi
  echo "[entrypoint] starting $name with: -Z -k $opts"
  # shellcheck disable=SC2086  # options are intentionally split into words
  "$bin" -Z -k $opts &
  pids+=("$!")
}

stop() { kill "${pids[@]}" 2>/dev/null; wait; exit 0; }
trap stop TERM INT

start aircast /usr/local/bin/aircast "$AIRCAST_VAR"
start airupnp /usr/local/bin/airupnp "$AIRUPNP_VAR"

if [ "${#pids[@]}" -eq 0 ]; then
  echo "[entrypoint] nothing to run" >&2
  exit 1
fi

wait -n
code=$?
echo "[entrypoint] a process exited with code $code, shutting down" >&2
kill "${pids[@]}" 2>/dev/null
wait
exit "$((code == 0 ? 1 : code))"
