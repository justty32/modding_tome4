-- 僅供 scratch：以原 Player 在記憶體關卡驗證真正休息路徑，不呼叫存檔或 caster.tick。
local lib, p = rawget(_G, "__magecraft"), game.player
if not lib or not p or not p.magecraft or not p.magecraft.opened then print("[PROBE.MAGECRAFT_REST] FAIL requires opened player") return end
if p.resting or p.magecraft.pending then print("[PROBE.MAGECRAFT_REST] FAIL requires idle player") return end
local Map, Level = require("engine.Map"), require("engine.Level")
local Grid, Actor = require("mod.class.Grid"), require("mod.class.Actor")
local oldlevel, olddialogs, oldpaused, oldturn = game.level, game.dialogs, game.paused, game.turn
local oldwild, oldmembers = game.zone.wilderness, game.party.members
local saved = {} for k, v in pairs(p) do saved[k] = v end
local passed, failed = 0, 0
local function check(name, value) if value then passed = passed + 1 print("[PROBE.MAGECRAFT_REST] PASS " .. name) else failed = failed + 1 print("[PROBE.MAGECRAFT_REST] FAIL " .. name) end end
local ok, err = pcall(function()
local lev = Level.new(1, Map.new(12, 12))
lev.zone = game.zone
for x = 0, 11 do for y = 0, 11 do lev.map(x, y, Map.TERRAIN, Grid.new{name="rest probe floor",type="floor",subtype="floor",display=".",color=colors.WHITE}) lev.map.seens(x,y,true) end end
for _, key in ipairs({"magecraft", "energy", "talents_cd", "turn_procs", "tmp", "tmp_values", "temporary_values", "resources", "resists", "sustain_talents", "talents_auto", "fov", "changed", "particles"}) do if type(p[key]) == "table" then p[key] = table.clone(p[key], true) end end
p.tmp, p.talents_cd, p.inven, p.sustain_talents = {}, {}, {}, {}
p.resting, p.running, p.summon_time = nil, nil, nil
p.life, p.air = p.max_life, p.max_air
p.life_regen = math.max(p.life_regen or 0, 1)
p.magecraft.pending = nil
p.energyBase = p.energyBase or 0
for _, def in ipairs(p.resources_def) do local limit = (def.invert_values or def.switch_direction) and def.minname or def.maxname if limit and p[limit] then p[def.short_name] = p[limit] end end
game.level, game.dialogs, game.zone.wilderness = lev, {}, false
game.party.members = { [p] = oldmembers[p] or {} }
p.x, p.y = 3, 3
lev.map(3,3,Map.ACTOR,p) lev:addEntity(p)
local function reset() if p.resting then p:restStop() end p:incOd(1-p:getOd()) p.magecraft.heat = 5 end
reset()
local od = p:getOd()
p:actBase()
check("ordinary-actbase-no-od", p:getOd() == od)
local enemy = Actor.new{name="rest probe enemy",type="humanoid",subtype="human",faction="enemies",level=1,max_life=100,life=100,combat={dam=1},energy={value=0},no_drops=true}
enemy:move(4,3,true) lev:addEntity(enemy)
lev.map.seens(4,3,true)
check("enemy-visible", #p:spotHostiles() > 0)
reset()
od = p:getOd()
local heat, energy = p.magecraft.heat, p.energy.value
p:restInit()
check("hostile-start-no-recovery", p:getOd() == od and p.magecraft.heat == heat)
check("hostile-rest-stops", not p.resting and p.energy.value == energy)
lev:removeEntity(enemy) lev.map(4,3,Map.ACTOR,nil)
check("safe-no-hostile", #p:spotHostiles() == 0)
local function exercise(wilderness, prefix)
game.zone.wilderness = wilderness
reset()
local startod, startheat = p:getOd(), p.magecraft.heat
p:restInit()
check(prefix .. "-start-not-instant", p:getOd() == startod and p.magecraft.heat == startheat)
check(prefix .. "-rest-started", p.resting ~= nil)
local steps = 0
while p.resting and steps < 60 do
p:actBase()
steps = steps + 1
p:restStep()
end
check(prefix .. "-recovered", p:getOd() == p:getMaxOd() and p.magecraft.heat == 0)
check(prefix .. "-bounded-completion", not p.resting and steps > 0 and steps < 60)
print("[PROBE.MAGECRAFT_REST] " .. prefix .. " steps=" .. steps)
if p.resting then p:restStop() end
end
exercise(false, "dungeon")
exercise(true, "wilderness")
end)
if p.resting and p.resting ~= saved.resting then pcall(function() p:restStop() end) end
for i = #game.dialogs, 1, -1 do local dialog = game.dialogs[i] pcall(function() game:unregisterDialog(dialog) end) end
local remove = {} for k in pairs(p) do if saved[k] == nil then remove[#remove+1] = k end end
for _, k in ipairs(remove) do p[k] = nil end
for k, v in pairs(saved) do p[k] = v end
game.level, game.dialogs, game.paused, game.turn = oldlevel, olddialogs, oldpaused, oldturn
game.zone.wilderness, game.party.members = oldwild, oldmembers
local top = olddialogs[#olddialogs] or game
if top.key then top.key:setCurrent() end
if top.mouse then top.mouse:setCurrent() end
if top.on_recover_focus then top:on_recover_focus() end
if not ok then failed = failed + 1 print("[PROBE.MAGECRAFT_REST] FAIL exception=" .. tostring(err)) end
check("restored-location-resource-state", p.x == saved.x and p.y == saved.y and p.magecraft == saved.magecraft and p.od == saved.od and p.energy == saved.energy and game.level == oldlevel and game.dialogs == olddialogs and game.zone.wilderness == oldwild)
print("[PROBE.MAGECRAFT_REST] SUMMARY passed=" .. passed .. " failed=" .. failed)
assert(failed == 0, "magecraft rest probe failed")
