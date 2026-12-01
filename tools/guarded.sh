#!/usr/bin/env bash
# 受限入口：lint／verify 為一次工作；playtest start 建立持鎖的 scope session。
# 用法：tools/guarded.sh lint <addon>
#       tools/guarded.sh verify <addon> [--keep]
#       tools/guarded.sh playtest start <addon> --cheat --birth default
#       tools/guarded.sh playtest <probe|do|shot|zoom|log|status|stop> [參數...]
# TOME_GUARD_ROOT：本席位私有 state/log 根目錄（必填，不共用預設值）。
# TOME_GAME_DIR：可覆寫；否則優先既有 Steam，再找 ~/.local/share/tome4-headless。
# TOME_GUARD_WAIT：等鎖秒數，預設/上限 600。
# TOME_GUARD_SECONDS：工作/整段 session 秒數；預設 lint120、verify300、playtest1800。
# 上限 lint300、verify600、playtest3600。時間值是提案，可往下調。
# 退出碼：原指令碼；73 session 衝突、75 鎖逾時、124 工作逾時、129/130/143 取消、
#         64 參數錯誤、69 session不存在/失聯、70 清理失敗、74 連線檢查錯誤、76 連線域名。
# systemd-run 啟動失敗保留原退出碼；75 也表示 client 序列鎖逾時。
# 有 shell 的人仍可直接跑其他程式；本工具不是安全沙箱。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
    sed -n '2,/^set /p' "$0" | sed '$d;s/^# \?//'; exit 0
fi
[[ -n "${TOME_GUARD_ROOT:-}" && "$TOME_GUARD_ROOT" == /tmp/* ]] || { echo "請指定 /tmp 下的私有 TOME_GUARD_ROOT" >&2; exit 64; }
TOME_GUARD_ROOT="$(realpath -m -- "$TOME_GUARD_ROOT")"
[[ "$TOME_GUARD_ROOT" == /tmp/* ]] || { echo "TOME_GUARD_ROOT 正規化後必須在 /tmp 下" >&2; exit 64; }
export TOME_GUARD_ROOT
mkdir -p "$TOME_GUARD_ROOT"
TOME_GUARD_ROOT="$(cd "$TOME_GUARD_ROOT" && pwd)"; export TOME_GUARD_ROOT
# Only new job directories are private; never chmod a caller's existing root.
job_alive() {
    local pid='' token='' state='' actual=''
    if [[ -r "$job/supervisor" ]]; then
        read -r pid token < "$job/supervisor"
        if [[ -r "/proc/$pid/stat" ]]; then
            read -r state actual < <(awk '{print $3, $22}' "/proc/$pid/stat" 2>/dev/null)
            [[ "$state" != Z && "$actual" == "$token" ]] && return 0
        fi
    fi
    return 1
}
check_job() {
    [[ ! -f "$job/result" ]] || return 0
    job_alive && return 0
    if [[ ! -f "$job/supervisor" && -n "${supervisor:-}" ]]; then
        kill -0 "$supervisor" 2>/dev/null && return 0
    fi
    job_alive && return 0
    [[ ! -f "$job/result" ]] || return 0
    echo 'supervisor 已失聯；等待既有 scope 自動到期，未啟動新工作' >&2
    return 69
}
mode="${1:-}"; shift || true
case "$mode" in lint|verify|playtest) ;; *) echo '需要 lint、verify 或 playtest' >&2; exit 64;; esac
# Each playtest command goes to the same scoped broker, never a second game scope.
if [[ "$mode" == playtest && "${1:-}" != start ]]; then
    [[ -f "$TOME_GUARD_ROOT/session" ]] || { echo '沒有受限 session' >&2; exit 69; }
    job="$(cat "$TOME_GUARD_ROOT/session")"
    [[ "$job" == "$TOME_GUARD_ROOT"/job.* && -f "$job/ready" && ! -f "$job/result" ]] || { echo 'session 已結束' >&2; exit 69; }
    case "${1:-}" in probe|do|shot|zoom|log|status|stop) ;; *) echo '不允許的 playtest 子命令' >&2; exit 64;; esac
    exec 8>"$job/client.lock"; flock -w 10 8 || { echo "client 序列鎖等待逾時" >&2; exit 75; }
    case "${1:-}" in
        shot|zoom|do) [[ "${2:-}" =~ ^[A-Za-z0-9_-]+$ ]] || { echo '截圖名只能含英數、底線、連字號' >&2; exit 64; };;
        probe) [[ "${2:---list}" =~ ^[A-Za-z0-9_-]+$ ]] || { echo "不合法 probe 名稱" >&2; exit 64; };;
    esac
    req="$(mktemp -d "$job/request.XXXXXX")"
    printf '%s\0' "$@" > "$req/args"; printf '%s\n' "$$" > "$req/client"; touch "$req/pending"
    trap 'touch "$job/cancel"; exit 130' INT
    trap 'touch "$job/cancel"; exit 143' TERM
    trap 'touch "$job/cancel"; exit 129' HUP
    while [[ ! -f "$req/result" ]]; do
        check_job || exit 69
        [[ ! -f "$job/result" ]] || { cat "$job/worker.log"; rc="$(cat "$job/result")"; (( rc != 0 )) || rc=69; exit "$rc"; }
        sleep 0.2
    done
    cat "$req/output"; rc="$(cat "$req/result")"
    if [[ "${1:-}" == stop ]]; then
        while [[ ! -f "$job/result" ]]; do check_job || exit 69; sleep 0.2; done
        cat "$job/worker.log"; cat "$job/supervisor.log"; rc="$(cat "$job/result")"
    fi
    echo "guard_log=$job"; exit "$rc"
fi
wait_s="${TOME_GUARD_WAIT:-600}"
case "$mode" in lint) seconds="${TOME_GUARD_SECONDS:-120}"; max=300;; verify) seconds="${TOME_GUARD_SECONDS:-300}"; max=600;; playtest) seconds="${TOME_GUARD_SECONDS:-1800}"; max=3600;; esac
[[ "$wait_s" =~ ^[0-9]+$ && "$seconds" =~ ^[0-9]+$ ]] || { echo "時間必須是非負整數" >&2; exit 64; }
(( wait_s <= 600 && seconds >= 1 && seconds <= max )) || { echo '時間超過允許範圍' >&2; exit 64; }
# Do not permit a caller-supplied display or path outside the addon tree.
args=("$@")
for arg in "${args[@]}"; do
    [[ "$arg" != -h && "$arg" != --help ]] || { echo "help 只能放在入口第一個參數" >&2; exit 64; }
    [[ "$arg" != --display* ]] || { echo 'display 由 Xvfb 自動管理' >&2; exit 64; }; done
addon="${1:-}"; [[ "$mode" != playtest ]] || addon="${2:-}"
[[ "$addon" =~ ^[A-Za-z0-9_-]+$ && -d "$ROOT/self_mods/${addon}" || "$addon" =~ ^[A-Za-z0-9_-]+$ && -d "$ROOT/self_mods/tome-${addon}" ]] || { echo 'addon 必須是 self_mods 下的名稱' >&2; exit 64; }
if [[ "$mode" == playtest ]]; then
    exec 8>"$TOME_GUARD_ROOT/start.lock"; flock -w 1 8 || { echo "session 啟動鎖仍被持有" >&2; exit 73; }
    if [[ -f "$TOME_GUARD_ROOT/session" ]]; then
        old="$(cat "$TOME_GUARD_ROOT/session")"
        if [[ ! -f "$old/result" ]]; then
            job="$old"
            if job_alive || systemctl --user is-active --quiet "$(cat "$old/unit")"; then
                echo 'session 尚未結束（或 scope 等待自動到期）' >&2; exit 73
            fi
            # Preserve the old job and record recovery; never delete scratch.
            echo 69 > "$old/result"
            echo '舊 supervisor/scope 均已結束，保留 log 並恢復 session' >&2
        fi
    fi
fi
job="$(mktemp -d "$TOME_GUARD_ROOT/job.XXXXXX")"
printf '%s\0' "${args[@]}" > "$job/args"
unit="tome4-guard-${UID}-${job##*.}"
printf '%s\n' "$unit.scope" > "$job/unit"
printf '%s\n' "$mode" > "$job/mode"
setsid nohup bash "$ROOT/tools/lib/guard-supervisor.sh" "$ROOT" "$job" "$unit" "$mode" "$wait_s" "$seconds" > "$job/supervisor.log" 2>&1 < /dev/null &
supervisor=$!
cancel() { touch "$job/cancel"; wait "$supervisor" || true; cat "$job/worker.log" 2>/dev/null || true; cat "$job/supervisor.log" || true; echo "guard_log=$job" || true; exit "$1"; }
trap 'cancel 130' INT
trap 'cancel 143' TERM
trap 'cancel 129' HUP
# The supervisor also writes this itself before touching the lock.
for ((i=0; i<50; i++)); do [[ -r "$job/supervisor" ]] && break; sleep 0.02; done
if [[ "$mode" == playtest ]]; then printf '%s\n' "$job" > "$TOME_GUARD_ROOT/session"; fi
while [[ ! -f "$job/result" ]]; do
    check_job || exit 69
    if [[ "$mode" == playtest && -f "$job/ready" ]]; then cat "$job/start.log"; echo "guard_log=$job"; exit 0; fi
    sleep 0.2
done
cat "$job/worker.log" 2>/dev/null || true
cat "$job/supervisor.log"
echo "guard_log=$job"
exit "$(cat "$job/result")"
