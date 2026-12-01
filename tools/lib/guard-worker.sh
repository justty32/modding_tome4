#!/usr/bin/env bash
# Private scoped worker: every game, Xvfb and session command stays in this cgroup.
set -uo pipefail
root=$1 job=$2 mode=$3
unset DISPLAY
export WAYLAND_DISPLAY= PULSE_SERVER=unix:/nonexistent ALSOFT_DRIVERS=null SDL_AUDIODRIVER=dummy LIBGL_ALWAYS_SOFTWARE=1
export MODKIT_ROOT="$root" MODS_DIR="$root/self_mods" MODKIT_LUA_DIR="$root/tools/lua"
export TMPDIR="$job/tmp" TOME_PLAYTEST_STATE="$job/playtest"
mkdir -p "$TMPDIR"
if [[ -z "${TOME_GAME_DIR:-}" ]]; then
    TOME_GAME_DIR="$HOME/.steam/steam/steamapps/common/TalesMajEyal"
    [[ -x "$TOME_GAME_DIR/t-engine64" ]] || TOME_GAME_DIR="$HOME/.local/share/tome4-headless"
fi
export TOME_GAME_DIR
mapfile -d '' -t args < "$job/args"
child=''
cg="/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup)"
cleanup() {
    rc=$?
    trap - EXIT INT TERM
    if [[ -n "$child" ]]; then kill -TERM "$child" 2>/dev/null || true; fi
    printf 'guard_memory_peak_bytes='; cat "$cg/memory.peak"
    cat "$cg/memory.events"
    if [[ "$mode" == playtest ]]; then
        bash "$root/tools/playtest.sh" stop >> "$job/cleanup.log" 2>&1 || { echo 'playtest 清理失敗'; rc=70; }
    fi
    scan_rc=0
    rg --hidden --no-ignore -l 'profiles\.te4\.org' "$job" --glob 'run.log' > "$job/connectivity-matches" || scan_rc=$?
    if (( scan_rc == 0 )); then
        echo '錯誤：run.log 出現 profiles.te4.org'; (( rc != 0 )) || rc=76
    fi
    if (( scan_rc > 1 )); then echo "錯誤：無法檢查連線 log" >&2; (( rc != 0 )) || rc=74; fi
    echo "worker_exit=$rc"
    exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
run() {
    bash "$root/tools/$mode.sh" "$@" & child=$!
    wait "$child"; rc=$?; child=''; return "$rc"
}
if [[ "$mode" != playtest ]]; then
    [[ "$mode" != verify ]] || args+=(--keep)
    run "${args[@]}"; exit "$?"
fi
run "${args[@]}" > "$job/start.log" 2>&1
rc=$?; cat "$job/start.log"
(( rc == 0 )) || exit "$rc"
touch "$job/ready"
while :; do
    for req in "$job"/request.*; do
        [[ -f "$req/pending" ]] || continue
        if ! kill -0 "$(cat "$req/client")" 2>/dev/null; then
            echo 'client 消失，取消尚未執行的請求' > "$req/output"
            echo 69 > "$req/result"; rm -f "$req/pending"; continue
        fi
        mapfile -d '' -t cmd < "$req/args"
        run "${cmd[@]}" > "$req/output" 2>&1; rc=$?
        printf '%s\n' "$rc" > "$req/result.tmp"; mv "$req/result.tmp" "$req/result"
        rm -f "$req/pending"
        [[ "${cmd[0]}" != stop ]] || exit "$rc"
    done
    scan_rc=0
    rg -l 'profiles\.te4\.org' "$TOME_PLAYTEST_STATE/run.log" > /dev/null || scan_rc=$?
    if (( scan_rc == 0 )); then exit 76; fi
    if (( scan_rc > 1 )); then echo '錯誤：無法檢查連線 log' >&2; exit 74; fi
    sleep 0.2
done
