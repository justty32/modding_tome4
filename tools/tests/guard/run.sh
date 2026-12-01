#!/usr/bin/env bash
# 重產受限入口情況表（含真遊戲，僅私有 Xvfb）。
# 用法：bash tools/tests/guard/run.sh [輸出目錄] [addon] [--fixtures-only]
# 預設用 mktemp 建立新輸出目錄；明確指定的目錄必須尚不存在。
# driver 自包輕工作 scope；真遊戲經 guarded.sh 拿共用鎖並開遊戲 scope。
set -euo pipefail
root="$(cd "$(dirname "$0")/../../.." && pwd)"
out="$(realpath -m -- "${1:-/tmp/aos/modding_tome4/tools/guard-new}")"
addon="${2:-tome-magecraft}"
if [[ -n "${1:-}" && ( "$out" != /tmp/aos/modding_tome4/tools/* || -e "$out" ) ]]; then
    echo '輸出須為 /tmp/aos/modding_tome4/tools 下尚不存在的目錄' >&2; exit 64
fi
if [[ -z "${1:-}" ]]; then
    mkdir -p /tmp/aos/modding_tome4/tools
    out="$(mktemp -d /tmp/aos/modding_tome4/tools/guard.XXXXXXXX)"
else
    mkdir -p "$out"
fi
echo "guard_test_output=$out"
exec systemd-run --user --scope --collect -p MemoryMax=2G -p CPUQuota=100% -p TasksMax=128 -- \
    python3 "$root/tools/tests/guard/suite.py" "$root" "$out" "$addon" "${3:-}"
