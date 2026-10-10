-- 對最近敵人開始術式槽 1，回報扣款與詠唱狀態。
local p = game.player
local Map = require "engine.Map"
local target
for uid, actor in pairs(game.level.entities) do if actor ~= p and actor.x and actor.y and p:reactionToward(actor) < 0 then if not target or core.fov.distance(p.x, p.y, actor.x, actor.y) < core.fov.distance(p.x, p.y, target.x, target.y) then target = actor end end end
local before = p:getOd()
local energy = p.energy.value
local ok = target and p:useTalent(p.T_MAGECRAFT_SIGIL_1, nil, nil, nil, target)
local state = _G.__magecraft.state.ensure(p)
print(("[PROBE.MAGECRAFT_CAST] target=%s ok=%s od_before=%s od_after=%s energy_before=%s energy_after=%s pending=%s"):format(tostring(target and target.name), tostring(ok), tostring(before), tostring(p:getOd()), tostring(energy), tostring(p.energy.value), tostring(state.pending and state.pending.remaining)))
