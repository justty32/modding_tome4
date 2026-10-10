-- 魔術刻印盤實機互動驗證：独立選擇、預覽、確認／取消、鎖槽，預覽零時間／資源消耗與確認的一回合開銷。
local lib, actor = rawget(_G, "__magecraft"), game.player
if not lib or not actor or not actor.magecraft or not actor.magecraft.opened then print("[PROBE.MAGECRAFT_UI] FAIL requires opened magecraft player") return end
local saved = table.clone(actor.magecraft, true)
local energy, turn, od = actor.energy.value, game.turn, actor:getOd()
local oldlevel, oldx, oldy = game.level, actor.x, actor.y
local Map, Level = require("engine.Map"), require("engine.Level")
local Grid, Actor = require("mod.class.Grid"), require("mod.class.Actor")
local dialogs, passed, failed = {}, 0, 0
local function check(name, value) if value then passed = passed + 1 print("[PROBE.MAGECRAFT_UI] PASS " .. name) else failed = failed + 1 print("[PROBE.MAGECRAFT_UI] FAIL " .. name) end end
local function equal(a, b) return a and b and a.element == b.element and a.system == b.system and a.verses == b.verses end
local function unchanged(name) check(name, actor.energy.value == energy and game.turn == turn and actor:getOd() == od) end
local function register(dialog) dialogs[#dialogs + 1] = dialog game:registerDialog(dialog) return dialog end
local ok, err = pcall(function()
local lev=Level.new(1,Map.new(24,24))
lev.zone=game.zone
for x=0,23 do for y=0,23 do lev.map(x,y,Map.TERRAIN,Grid.new{name="UI fixture floor",type="floor",subtype="floor",display=".",color=colors.WHITE}) end end
game.level=lev
actor.x,actor.y=12,12
lev.map(12,12,Map.ACTOR,actor) lev:addEntity(actor)
local Sigil, Circuit = require("mod.dialogs.MagecraftSigilDialog"), require("mod.dialogs.MagecraftCircuitDialog")
actor.magecraft.slot_capacity = 3
local p = lib.progression.ensure(actor)
p.elements = {fire=true,water=true,earth=true,air=true,ether=true,imaginary=true}
p.systems = {interference=true,reinforcement=true,projection=true,familiar=true,ward=true,transmutation=true}
p.max_verses = 4
check("safe-rewrite-location", lib.state.canRewrite(actor))
check("seed-slot", lib.state.setSigil(actor, 1, { element = "water", system = "projection", verses = 3 }))
local old = lib.schema.copyRecipe(actor.magecraft.sigils[1])
local enemy=Actor.new{name="UI probe enemy",type="humanoid",subtype="human",faction="enemies",level=1,life=100,max_life=100,combat={dam=1},energy={value=0},no_drops=true}
enemy.x,enemy.y=13,12
lev.map(13,12,Map.ACTOR,enemy) lev:addEntity(enemy)
check("hostile-fixture-is-enemy",actor:reactionToward(enemy)<0)
local unsafe=register(Sigil.new(actor,1))
unsafe:selectPart("verses",2)
check("nearby-hostile-rewrite-rejected",not lib.state.canRewrite(actor) and not unsafe:confirm() and equal(actor.magecraft.sigils[1],old))
unsafe:cancel()
unchanged("hostile-rejection-free")
lev.map(13,12,Map.ACTOR,nil) lev:removeEntity(enemy)
check("hostile-removed-safety-restored",lib.state.canRewrite(actor))
local sigils_identity, circuits_identity = actor.magecraft.sigils, actor.magecraft.circuits
local circuit = register(Circuit.new(actor))
check("circuit-eight-slots", #circuit.rows == 8)
check("circuit-locked-slot", circuit.rows[4].slot > actor.magecraft.slot_capacity)
local before = #game.dialogs
circuit:rewrite(circuit.rows[4])
check("circuit-locked-rewrite-rejected", #game.dialogs == before)
game:unregisterDialog(circuit)
unchanged("circuit-open-close-free")
local done = 0
local d = register(Sigil.new(actor, 1, function() done = done + 1 end))
check("existing-draft-preserved", equal(d.draft, old) and d.c_element.sel == 2 and d.c_system.sel == 3 and d.c_verses.sel == 3)
check("layout-positive-preview", d.c_desc.h > 80 and d.c_element.w > 100 and d.c_system.w == d.c_element.w and d.c_verses.w == d.c_element.w)
check("three-independent-selectors", #d.c_element.list == 6 and #d.c_system.list == 6 and #d.c_verses.list == 4)
d:selectPart("element", "fire")
d:selectPart("system", "interference")
d:selectPart("verses", 1)
check("draft-not-persisted", equal(actor.magecraft.sigils[1], old))
local expected = lib.formula.diff(lib.state.profile(actor), old, d.draft, { heat = actor.magecraft.heat })
check("preview-diff", d.preview.after.valid and d.preview.od_cost == expected.od_cost and d.preview.power == expected.power and d.preview.cast_turns == expected.cast_turns)
check("preview-turn-bound", d.preview.after.cast_turns >= 1 and d.preview.after.cast_turns <= 3)
check("preview-description", type(d.preview_text) == "string" and #d.preview_text > 100)
d:cancel()
check("cancel-no-write", equal(actor.magecraft.sigils[1], old) and done == 0)
check("cancel-cannot-confirm-later", not d:confirm())
unchanged("cancel-free")
check("preview-preserves-state-identities", actor.magecraft.sigils == sigils_identity and actor.magecraft.circuits == circuits_identity)
d = register(Sigil.new(actor, 1))
p = actor.magecraft.progression
p.elements.ether = nil
d:selectPart("element", "ether")
d:selectPart("system", "interference")
check("valid-but-unresearched-rejected", d.preview.after.valid and not d:confirm() and equal(actor.magecraft.sigils[1], old))
d:cancel()
p.elements.ether = true
unchanged("research-rejection-free")
d = register(Sigil.new(actor, 1))
actor.magecraft.pending = {recipe=old, slot=1, remaining=1, tx=actor.x, ty=actor.y, heat=0}
check("chanting-rewrite-rejected", not d:confirm() and equal(actor.magecraft.sigils[1], old))
actor.magecraft.pending = nil
d:cancel()
unchanged("chanting-rejection-free")
d = register(Sigil.new(actor, 1, function() done = done + 1 end))
d:selectPart("element", "fire")
d:selectPart("system", "ward")
check("fire-ward-rejected", not d.preview.after.valid and not d:confirm() and equal(actor.magecraft.sigils[1], old))
d:selectPart("element", "earth")
check("earth-ward-rejected", not d.preview.after.valid and not d:confirm() and equal(actor.magecraft.sigils[1], old))
d:selectPart("system", "projection")
d:selectPart("element", "water")
d:selectPart("verses", 2)
check("confirm-write", d:confirm() and equal(actor.magecraft.sigils[1], { element = "water", system = "projection", verses = 2 }) and done == 1)
check("confirm-once", not d:confirm() and done == 1)
check("confirm-costs-one-turn", actor.energy.value == energy - game.energy_to_act and actor:getOd() == od and game.turn == turn)
d = register(Sigil.new(actor, 1))
d:selectPart("system", "reinforcement")
d:selectPart("verses", 1)
check("same-slot-rewrite", d:confirm() and equal(actor.magecraft.sigils[1], { element = "water", system = "reinforcement", verses = 1 }))
local locked = lib.schema.copyRecipe(actor.magecraft.sigils[4])
d = register(Sigil.new(actor, 4))
check("locked-confirm-rejected", not d:confirm() and ((not locked and not actor.magecraft.sigils[4]) or equal(locked, actor.magecraft.sigils[4])))
d:cancel()
check("two-confirmations-cost-two-turns", actor.energy.value == energy - 2 * game.energy_to_act and actor:getOd() == od and game.turn == turn)
end)
for _, dialog in ipairs(dialogs) do game:unregisterDialog(dialog) end
game.level=oldlevel
actor.x,actor.y=oldx,oldy
actor.magecraft = saved
actor.energy.value = energy
actor.od = od
if not ok then failed = failed + 1 print("[PROBE.MAGECRAFT_UI] FAIL exception=" .. tostring(err)) end
print("[PROBE.MAGECRAFT_UI] SUMMARY passed=" .. passed .. " failed=" .. failed)
assert(failed == 0, "magecraft ui probe failed")
