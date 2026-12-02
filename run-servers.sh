#!/usr/bin/env bash
set -eu

root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
cd "$root"
target_dir=${CARGO_TARGET_DIR:-"$root/target"}

cargo build --locked --package server --target-dir "$target_dir" \
    --bin server --bin rocket-tls --bin socket --bin socket-tls

pids=()
cleanup() {
    if ((${#pids[@]})); then
        kill "${pids[@]}" 2>/dev/null || true
        wait "${pids[@]}" 2>/dev/null || true
    fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

unset ROCKET_PORT
for bin in server rocket-tls socket socket-tls; do
    "$target_dir/debug/$bin" &
    pids+=("$!")
    printf '[run-servers] Started %s (PID %s)\n' "$bin" "$!"
done

wait -n
