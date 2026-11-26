#!/usr/bin/env bash
# Private supervisor: owns the machine lock until the entire scope is stopped.
set -uo pipefail
root=$1 job=$2 unit=$3 mode=$4 wait_s=$5 seconds=$6
printf '%s %s\n' "$$" "$(awk '{print $22}' /proc/$$/stat)" > "$job/supervisor.tmp"
mv "$job/supervisor.tmp" "$job/supervisor"
trap 'touch "$job/cancel"' TERM INT HUP
finish() { printf '%s\n' "$1" > "$job/result.tmp"; mv "$job/result.tmp" "$job/result"; }
if [[ "$mode" != lint ]]; then
    mkdir -p /tmp/aos/arena_cheater/locks
    exec 9>/tmp/aos/arena_cheater/locks/node.lock
    deadline=$((SECONDS + wait_s))
    until flock -n 9; do
        if [[ -f "$job/cancel" ]]; then finish 143; exit 143; fi
        if (( SECONDS >= deadline )); then echo '重工作鎖等待逾時，未啟動'; finish 75; exit 75; fi
        sleep 0.2
    done
fi
if [[ -f "$job/cancel" ]]; then finish 143; exit 143; fi
mem=3G cpu=200% tasks=256
[[ "$mode" != lint ]] || { mem=2G; cpu=100%; tasks=64; }
systemd-run --user --scope --collect --unit="$unit" -p MemoryMax="$mem" -p CPUQuota="$cpu" -p TasksMax="$tasks" -p RuntimeMaxSec="$((seconds + 15))" -p TimeoutStopSec=10 -- \
  bash "$root/tools/lib/guard-worker.sh" "$root" "$job" "$mode" > "$job/worker.log" 2>&1 &
runner=$!
deadline=$((SECONDS + seconds)); forced=0
cg=''
while kill -0 "$runner" 2>/dev/null; do
    if [[ -z "$cg" ]]; then cg="$(systemctl --user show "$unit.scope" -p ControlGroup --value 2>/dev/null)"; fi
    if [[ -n "$cg" && -r "/sys/fs/cgroup$cg/memory.peak" ]]; then
        read -r peak < "/sys/fs/cgroup$cg/memory.peak"
        printf 'guard_memory_peak_bytes=%s\n' "$peak" > "$job/peak"
    fi
    if [[ -f "$job/cancel" ]] || (( SECONDS >= deadline )); then
        forced=143; [[ -f "$job/cancel" ]] || forced=124
        echo "工作中止 code=$forced"
        systemctl --user kill --kill-whom=all --signal=TERM "$unit.scope" 2>/dev/null || true
        for ((i=0; i<50; i++)); do kill -0 "$runner" 2>/dev/null || break; sleep 0.2; done
        systemctl --user kill --kill-whom=all --signal=KILL "$unit.scope" 2>/dev/null || true
        break
    fi
    sleep 0.2
done
wait "$runner"; rc=$?
# Background game children must not outlive the lock, even if normal cleanup failed.
if systemctl --user is-active --quiet "$unit.scope"; then
    if ! systemctl --user kill --kill-whom=all --signal=KILL "$unit.scope"; then
        # A naturally completed scope may disappear between is-active and kill.
        systemctl --user is-active --quiet "$unit.scope" && rc=70
    fi
fi
for ((i=0; i<50; i++)); do
    systemctl --user is-active --quiet "$unit.scope" || break
    sleep 0.2
done
if systemctl --user is-active --quiet "$unit.scope"; then
    echo '清理失敗：scope 仍存活；保留鎖直到 scope 停止'
    while systemctl --user is-active --quiet "$unit.scope"; do sleep 1; done
    rc=70
fi
if (( forced != 0 && rc != 70 )); then rc=$forced; fi
cat "$job/peak" 2>/dev/null || true
echo "guard_exit=$rc"
finish "$rc"
exit "$rc"
