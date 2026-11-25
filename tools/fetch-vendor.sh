#!/usr/bin/env bash
# 從 Steam 安裝或官方 1.7.6 原始碼樹把素材解進 vendor/。
#
# 用法：
#   tools/fetch-vendor.sh                       # 全部四步，已存在且完整的自動跳過
#   tools/fetch-vendor.sh --only gfx            # 只跑一步（gfx 306MB 最慢，單獨跑方便重試）
#   tools/fetch-vendor.sh --only dlc-ashes-urhrok --force   # 只重解一個最小的 DLC（35MB）
#   tools/fetch-vendor.sh --steam-dir /path/to/TalesMajEyal # 手動指定 Steam 安裝目錄
#   tools/fetch-vendor.sh --steam-dir vendor/t-engine4-src-1.7.6 # 也接受原始碼樹
#   tools/fetch-vendor.sh --force                # 忽略已存在標記，全部重解
#
# 步驟名（--only 可重複給多個）：
#   engine           game/engines/te4-1.7.6.teae     → vendor/t-engine4/engines/te4-1.7.6/
#   tome             game/modules/tome.team          → vendor/t-engine4/modules/tome/（35MB）
#   gfx              game/modules/tome-gfx.team       → vendor/t-engine4/modules/tome/（疊上去，306MB）
#   dlc              三包 DLC 一次解（等於 dlc-orcs + dlc-cults + dlc-ashes-urhrok）
#   dlc-orcs         game/dlcs/orcs.teaac             → vendor/dlc/（151MB）
#   dlc-cults        game/dlcs/cults.teaac            → vendor/dlc/（146MB）
#   dlc-ashes-urhrok game/dlcs/ashes-urhrok.teaac     → vendor/dlc/（35MB，四包裡最小）
#
# 全部都是純 zip，用 unzip -qo 解，不執行、不改動來源檔——只從 Steam 目錄讀，絕不寫進去
# （AGENTS.md 鐵律 3）。
# 也接受 tome-1.7.6.team、tome-1.7.6-gfx.team；同時存在時優先 Steam 檔名。
# engine、tome、gfx 缺少就失敗；預設流程缺 DLC 時警告並跳過。
# --only 明確指定的步驟（含 DLC）缺檔就失敗。
#
# 冪等：每一步在解壓前先檢查目的地是否已有該步驟獨有的標記檔／目錄，有就印「已存在，跳過」
# 並直接下一步；--force 忽略標記、強制重解該步驟。
# 解壓前寫入 pending 狀態，成功後才改為 complete；中斷／失敗後下次會重解。
#
# Steam 安裝目錄的偵測順序：
#   1. --steam-dir 參數
#   2. TOME_GAME_DIR 環境變數（與其他 tools/ 腳本共用同一個變數，見 lib/paths.sh）
#   3. 幾個常見的固定安裝路徑（原生 Steam / Flatpak Steam）
#   都找不到就報錯並列出試過的路徑，同時提示怎麼手動指定。

source "$(dirname "$0")/lib.sh"
handle_help_flag "$@"
require_cmd unzip "pacman -S unzip"

VENDOR_DIR="$MODKIT_ROOT/vendor"
DLC_DIR="$VENDOR_DIR/dlc"
# TOME_SRC 來自 lib/paths.sh，預設就是 vendor/t-engine4，可被同名環境變數蓋掉
ENGINE_DST="$TOME_SRC/engines/te4-1.7.6"
MODULE_DST="$TOME_SRC/modules/tome"

STEAM_DIR_ARG=""
FORCE=0
declare -a ONLY_STEPS=()
declare -a SKIPPED_STEPS=()
EXPLICIT_ONLY=0

while [ "$#" -gt 0 ]; do
    case "$1" in
        --steam-dir) [ "$#" -ge 2 ] || die "--steam-dir 缺少路徑"; STEAM_DIR_ARG="$2"; shift ;;
        --only) EXPLICIT_ONLY=1; [ "$#" -ge 2 ] || die "--only 缺少步驟"; ONLY_STEPS+=("$2"); shift ;;
        --force) FORCE=1 ;;
        -h|--help) usage_from_header "$0"; exit 0 ;;
        *) die "未知參數: $1（-h 看說明）" ;;
    esac
    shift
done

# ---- 偵測 Steam 安裝目錄 ----------------------------------------------------

resolve_steam_dir() {
    local candidates=() c
    if [ -n "$STEAM_DIR_ARG" ]; then
        candidates=("$STEAM_DIR_ARG")
    else
        candidates=(
            "$TOME_GAME_DIR"
            "$HOME/.steam/steam/steamapps/common/TalesMajEyal"
            "$HOME/.local/share/Steam/steamapps/common/TalesMajEyal"
            "$HOME/.steam/root/steamapps/common/TalesMajEyal"
            "$HOME/.var/app/com.valvesoftware.Steam/data/Steam/steamapps/common/TalesMajEyal"
            "/usr/share/steam/steamapps/common/TalesMajEyal"
        )
    fi
    TRIED_STEAM_DIRS=()
    for c in "${candidates[@]}"; do
        [ -n "$c" ] || continue
        # 去重，避免同一個路徑在錯誤訊息裡印兩次
        case " ${TRIED_STEAM_DIRS[*]} " in *" $c "*) continue ;; esac
        TRIED_STEAM_DIRS+=("$c")
        if [ -d "$c/game" ]; then
            STEAM_DIR="$c"
            return 0
        fi
    done
    return 1
}

resolve_steam_dir || {
    info "試過以下路徑，都找不到 game/ 子目錄："
    for c in "${TRIED_STEAM_DIRS[@]}"; do info "  - $c"; done
    die "找不到 Tales of Maj'Eyal 的來源。用 --steam-dir <Steam 安裝或原始碼樹> 或 export TOME_GAME_DIR=<路徑> 指定。"
}
ok "素材來源目錄: $STEAM_DIR"

# ---- 單步解壓的共用邏輯 ------------------------------------------------------

# extract_one <來源.zip 絕對路徑> <解到哪個目錄> <完成標記檔/目錄(相對解到目錄)> <人看的名字>
extract_one() {
    local src="$1" dst="$2" marker="$3" label="$4"
    local state="$dst/.fetch-vendor-${marker//\//_}.state"
    if [ "$FORCE" -ne 1 ] && [ -e "$dst/$marker" ] &&
        { [ ! -e "$state" ] || [ "$(cat "$state")" = complete ]; }; then
        ok "$label 已存在，跳過（$dst/$marker）"
        return 0
    fi
    mkdir -p "$dst"
    printf 'pending\n' > "$state"
    info "$label 解壓中：$src → $dst"
    unzip -qo "$src" -d "$dst" || die "$label 解壓失敗；保留 pending 狀態，下次執行會重試"
    [ -e "$dst/$marker" ] || die "$label 解壓完但沒看到預期的 $marker，解壓可能不完整"
    printf 'complete\n' > "$state"
    ok "$label 完成"
}

# fetch_one <目的地> <標記> <名稱> <必要:1/0> <候選來源...>
fetch_one() {
    local dst="$1" marker="$2" label="$3" required="$4" src
    shift 4
    for src in "$@"; do
        if [ -f "$src" ]; then
            extract_one "$src" "$dst" "$marker" "$label"
            return 0
        fi
    done
    info "$label 來源不存在，試過："
    for src in "$@"; do info "  - $src"; done
    if [ "$EXPLICIT_ONLY" -eq 1 ]; then
        die "$label 明確指定的步驟缺來源"
    fi
    [ "$required" -ne 1 ] || die "$label 是必要的素材，來源可能不完整或不是 1.7.6"
    warn "$label 是可選素材，來源未提供，跳過"
    SKIPPED_STEPS+=("$label")
}

step_engine() {
    fetch_one "$ENGINE_DST" "engine" "engine" 1 "$STEAM_DIR/game/engines/te4-1.7.6.teae"
}

step_tome() {
    fetch_one "$MODULE_DST" "mod" "tome 模組 Lua" 1 \
        "$STEAM_DIR/game/modules/tome.team" "$STEAM_DIR/game/modules/tome-1.7.6.team"
}

step_gfx() {
    fetch_one "$MODULE_DST" "data/gfx" "tome 美術資產(gfx)" 1 \
        "$STEAM_DIR/game/modules/tome-gfx.team" "$STEAM_DIR/game/modules/tome-1.7.6-gfx.team"
}

step_dlc_one() {
    local name="$1" label="$2"
    fetch_one "$DLC_DIR" "tome-$name" "DLC $label" 0 "$STEAM_DIR/game/dlcs/$name.teaac"
}
step_dlc_orcs()          { step_dlc_one "orcs" "orcs"; }
step_dlc_cults()         { step_dlc_one "cults" "cults"; }
step_dlc_ashes_urhrok()  { step_dlc_one "ashes-urhrok" "ashes-urhrok"; }
step_dlc() { step_dlc_orcs; step_dlc_cults; step_dlc_ashes_urhrok; }

# ---- 決定要跑哪些步驟 --------------------------------------------------------

if [ "${#ONLY_STEPS[@]}" -eq 0 ]; then
    ONLY_STEPS=(engine tome gfx dlc)
fi

for step in "${ONLY_STEPS[@]}"; do
    case "$step" in
        engine)            step_engine ;;
        tome)               step_tome ;;
        gfx)                step_gfx ;;
        dlc)                step_dlc ;;
        dlc-orcs)           step_dlc_orcs ;;
        dlc-cults)          step_dlc_cults ;;
        dlc-ashes-urhrok)   step_dlc_ashes_urhrok ;;
        *) die "未知步驟: $step（可用: engine tome gfx dlc dlc-orcs dlc-cults dlc-ashes-urhrok）" ;;
    esac
done

if [ "${#SKIPPED_STEPS[@]}" -gt 0 ]; then
    warn "vendor/ 可用素材已還原；跳過：${SKIPPED_STEPS[*]}"
else
    ok "vendor/ 還原完成（$(du -sh "$VENDOR_DIR" 2>/dev/null | cut -f1)）"
fi
