-- 生長式天賦狀態；程式碼保持純 ASCII，供 flatten_probe.lua 壓平。
local p = game.player
local s = p.organic or {}
local grown = s.grown or {}
local shown = p.__show_special_talents or {}
local names = {}
for id, source in pairs(grown) do names[#names + 1] = id .. ":" .. tostring(source) end
table.sort(names)
local visible = 0
for tid, value in pairs(shown) do local def = p:getTalentFromId(tid) if value and def and def.short_name:match("^OG_HERB_") then visible = visible + 1 end end
local known = 0
for tid in pairs(p.talents or {}) do local def = p:getTalentFromId(tid) if def and def.short_name:match("^OG_HERB_") then known = known + 1 end end
local uses = s.practice and s.practice.herbalism_uses or 0
print("[PROBE.ORGANIC] tree=" .. tostring(p.talents_types and p.talents_types["organic/herbalism"]) .. " grown=" .. #names .. " shown=" .. visible .. " known=" .. known .. " practice=" .. tostring(uses) .. " nodes=" .. table.concat(names, ","))
