-- 執行已複製到 scratch addon data/probes/ 的 Magecraft 測試；可用名稱見下方白名單。
local name = ARG1
assert(({residue=true, journey=true, visuals=true, assets=true, effect_visuals=true, services=true, kills=true, prepare=true, selftest=true, save=true, ui=true, edges=true, rest=true, mechanics=true, progression=true, contracts=true, world=true, content_selftest=true})[name], "unknown magecraft suite")
local old = print
print = function(...) if tostring(select(1, ...)):find("MAGECRAFT", 1, true) then old("[PROBE.MAGECRAFT_SUITE]", ...) else old(...) end end
local ok, err = pcall(dofile, "/data-magecraft/probes/magecraft_" .. name .. ".lua")
print = old
old("[PROBE.MAGECRAFT_SUITE]", name, ok and "EXECUTED" or tostring(err))
