-- Run from the repository root: luajit tools/tests/magecraft.lua
-- Plain-data contract regression: no engine, assets or display.
local real_dofile = dofile
function dofile(path)
	return real_dofile((path:gsub('^/data%-magecraft/', 'self_mods/tome-magecraft/data/')))
end
local Schema = dofile('/data-magecraft/lib/schema.lua')
local Formula = dofile('/data-magecraft/lib/formula.lua')
local State = dofile('/data-magecraft/lib/state.lua')
local checks = 0
local function check(value, reason)
	assert(value, reason)
	checks = checks + 1
end
local function recipe(element, system, verses)
	return { element = element or 'fire', system = system or 'interference', verses = verses or 1 }
end
local profile = { circuits = { quantity = 30, quality = 3 }, control = 0 }
local context = { heat = 0 }
local input = recipe()
local result = Formula.evaluate(profile, input, context)
check(result.valid and result.od_cost == 18 and result.power == 42 and result.cast_turns == 1, 'single verse exact values')
check(context.heat == 0 and input.verses == 1 and profile.control == 0 and profile.circuits.quality == 3, 'evaluate must preserve inputs')
result.effect.kind = 'changed'
check(Formula.evaluate(profile, input, context).effect.kind == 'bolt', 'results must not alias recipe definitions')
local count = 0
for _, element in ipairs(Schema.elements) do
	for _, system in ipairs(Schema.systems) do
		local r = recipe(element, system)
		local expected = Schema.combinations[element] and Schema.combinations[element][system] == true
		check(Schema.validRecipe(r) == expected and Formula.valid(r) == expected, 'schema/formula supported matrix')
		if expected then
			count = count + 1
			local previous
			for verses = 1, 4 do
				r.verses = verses
				local v = Formula.evaluate(profile, r, context)
				if previous then check(v.od_cost > previous.od_cost and v.power > previous.power and v.cast_turns >= previous.cast_turns, 'verse monotonicity') end
				previous = v
				for _, heat in ipairs({ 0, 16, 29, 100 }) do
					local hot = Formula.evaluate(profile, r, { heat = heat })
					check(hot.cast_turns <= 3 and hot.cast_turns >= v.cast_turns and hot.od_cost >= v.od_cost, 'heat cap and monotonicity')
				end
			end
		end
	end
end
check(count == 21, 'twenty-one distinct supported combinations')
for _, invalid in ipairs({ false, 1, 'fire', {}, { element = 'fire', system = 'interference', verses = 1.5 }, recipe('void') }) do
	check(not Schema.validRecipe(invalid) and not Formula.evaluate(profile, invalid).valid, 'invalid recipe rejection')
end
check(not Formula.evaluate(profile, nil).valid, 'nil recipe rejection')
local hot = Formula.evaluate(profile, recipe(nil, nil, 3), { heat = 29 })
check(hot.od_cost == 117 and hot.cast_turns == 3 and hot.self_damage_fraction == 0.01, 'severe heat exact values')
check(not Formula.describe(profile, input):find('bolt') and not Formula.describe(profile, input):find('burn'), 'player descriptions contain no internal effect ids')
local nan = 0/0
check(Formula.evaluate({ circuits = { quality = nan } }, input, { heat = math.huge }).valid, 'corrupt numeric profile remains finite')
local actor = { magecraft = { slot_capacity = 1, sigils = true, control = nan, heat = math.huge } }
local state = State.ensure(actor)
check(state.slot_capacity == 3 and state.control == 0 and state.heat == 0 and next(state.sigils) == nil, 'corrupt state migration')
check(State.setSigil(actor, 3, input) and not State.setSigil(actor, 4, input), 'starting slot capacity enforced')
check(not State.setSigil(actor, 1.5, input) and not State.setSigil(actor, '1', input), 'nonintegral slot rejection')
state.slot_capacity = 999
check(State.setSigil(actor, 8, input) and not State.setSigil(actor, 9, input), 'maximum slot capacity enforced')
check(not State.setSigil(actor, 1, recipe('water', 'familiar')), 'unsupported recipes cannot persist')
local rolls = 0
State.open(actor, { rng = function(low) rolls = rolls + 1 return low end })
check(actor.max_od == 30 and actor.od == 30 and actor.min_od == 0 and rolls == 3, 'opening initializes resource and innate facts')
actor.od = 7
State.open(actor, { rng = function() error('must not reroll') end })
check(actor.od == 7 and rolls == 3, 'reopening preserves spent Od and innate facts')
actor.od, actor.min_od, actor.max_od = nil, nil, nil
State.open(actor)
check(actor.od == 0 and actor.min_od == 0 and actor.max_od == 30, 'opened old save repairs missing resources without free refill')
check(State.refill(actor) and actor.od == 30, 'explicit refill restores Od')
-- Match the engine's resource arithmetic so missing od/min_od would throw.
-- vendor/t-engine4/engines/te4-1.7.6/engine/interface/ActorResource.lua:76
actor.getOd = function(self) return self.od end
actor.incOd = function(self, delta)
	self.od = math.max(self.min_od, math.min(self.max_od, self.od + delta))
end
actor.od, actor.min_od = nil, nil
State.open(actor)
actor:incOd(10)
check(actor.od == 10, 'migrated save supports engine resource arithmetic')
check(State.refill(actor) and actor.od == 30, 'engine-method refill restores Od')

actor.magecraft.sigils[1] = recipe('earth', 'familiar')
actor.magecraft.pending = { recipe = recipe(), remaining = 1, tx = nan, ty = 1 }
State.ensure(actor)
check(actor.magecraft.sigils[1] == nil and actor.magecraft.pending == nil, 'invalid persisted recipes and target discarded')
-- Save extensions retain object identity and the paid supply reservation.
local extensions = { progression = { rank = 7 }, summoning = { reserved_od = 12 }, equipment = { active = "lens" } }
actor.magecraft.progression, actor.magecraft.summoning, actor.magecraft.equipment = extensions.progression, extensions.summoning, extensions.equipment
actor.magecraft.od_bonus = 110
State.ensure(actor)
check(actor.max_od == 128 and actor.magecraft.summoning == extensions.summoning and actor.magecraft.progression == extensions.progression and actor.magecraft.equipment == extensions.equipment, 'migration preserves extensions and reserved supply')
State.refill(actor)
check(actor.od == 128 and actor.magecraft.summoning.reserved_od == 12, 'refill respects supplied servant')
actor.magecraft.summoning.reserved_od = 999
State.refresh(actor)
check(actor.max_od == 0 and actor.od == 0, 'overcommitted supply cannot create negative resources')
actor.magecraft.summoning.reserved_od = 0
State.refresh(actor)
check(actor.max_od == 140 and actor.od == 0, 'supply release raises cap without a free refill')
local novice = { circuits = { quantity = 10, quality = 1 }, control = 0 }
local expert = { circuits = { quantity = 10, quality = 1 }, control = 100 }
check(Formula.evaluate(expert, input).od_cost < Formula.evaluate(novice, input).od_cost, 'control mastery improves efficiency')
expert.affinity = 'fire'
local aligned = Formula.evaluate(expert, input)
expert.affinity = 'water'
local unaligned = Formula.evaluate(expert, input)
check(aligned.od_cost < unaligned.od_cost and aligned.heat > unaligned.heat, 'affinity efficiency has heat tradeoff')
for _, origin in ipairs(Schema.origins) do
 local p = { origin = origin }
 local v = Formula.evaluate(p, recipe(nil,nil,4))
 local neutral = Formula.evaluate({}, recipe(nil,nil,4))
 if origin == 'preservation' then check(v.heat < neutral.heat and v.power < neutral.power, 'preservation tradeoff')
 elseif origin == 'flow' then check(v.heat > neutral.heat and v.od_cost < neutral.od_cost, 'flow tradeoff')
 else check(v.penetration > neutral.penetration and v.duration_bonus < neutral.duration_bonus, 'destruction tradeoff') end
end
check(Formula.evaluate(novice, recipe(nil,nil,4)).od_cost <= actor.max_od, 'research storage lets lowest innate roll cast fourth verse')
check(actor.magecraft.circuits.quantity == 10 and actor.magecraft.circuits.quality == 1, 'extensions never grow innate circuits')
local supported_kinds = { bolt=true, burst=true, reinforcement=true, ward=true, familiar=true, transmutation=true }
for _, e in ipairs(Schema.elements) do
 for _, system in ipairs(Schema.systems) do
  local r = recipe(e,system,4)
  if Schema.validRecipe(r) then
   local v = Formula.evaluate({},r)
   check(supported_kinds[v.effect.kind] and type(v.effect.description)=='string' and #v.effect.description>0, 'every recipe has a resolver kind and description')
   check(v.cast_turns<=3 and v.od_cost>0 and v.heat>=0, 'fourth verse remains bounded')
   v.effect.rider='corrupted'
   check(Formula.evaluate({},r).effect.rider~='corrupted', 'all recipe results are isolated')
  end
 end
end
actor.magecraft.progression = { elements={fire=true}, systems={interference=true}, max_verses=1 }
check(State.setSigil(actor,1,recipe()) and not State.setSigil(actor,2,recipe(nil,nil,4)), 'research gates editing but preserves available recipes')
actor.magecraft_power_bonus, actor.magecraft_od_discount, actor.magecraft_heat_reduction = 25, 10, 2
local saved_circuits, saved_sigils, saved_od = actor.magecraft.circuits, actor.magecraft.sigils, actor.od
local equipped = State.profile(actor)
check(saved_circuits == actor.magecraft.circuits and saved_sigils == actor.magecraft.sigils and saved_od == actor.od, 'preview profile has no actor side effects')
local equipped_result = Formula.evaluate(equipped,recipe(nil,nil,4))
equipped.equipment = nil
local unequipped_result = Formula.evaluate(equipped,recipe(nil,nil,4))
check(equipped_result.power > unequipped_result.power and equipped_result.od_cost < unequipped_result.od_cost and equipped_result.heat < unequipped_result.heat, 'equipment profile feeds exact same formula as combat')
local worst = Formula.evaluate({equipment={power_bonus=math.huge,od_discount=0/0,heat_reduction=-99}},recipe(nil,nil,4))
check(worst.power==330 and worst.od_cost==120 and worst.heat==15, 'corrupt equipment modifiers remain finite')
-- A serialized save may only contain plain values. Recursively copy to emulate
-- save/load while rejecting function/userdata references in persisted state.
local function savecopy(value)
 local kind = type(value)
 check(kind=='table' or kind=='nil' or kind=='number' or kind=='string' or kind=='boolean', 'state is plain save data')
 if kind~='table' then return value end
 local out={}
 for key,v in pairs(value) do out[savecopy(key)]=savecopy(v) end
 return out
end
local loaded = { magecraft=savecopy(actor.magecraft), od=19 }
State.ensure(loaded)
check(loaded.od==19 and loaded.magecraft.origin==actor.magecraft.origin and loaded.magecraft.circuits.quantity==10, 'save reload preserves resources and immutable identity')
local previous_game, previous_core, previous_map = game, core, package.loaded['engine.Map']
package.loaded['engine.Map'] = {ACTOR=1}
local enemy
local map=setmetatable({isBound=function() return true end},{__call=function(_,x,y) if enemy and x==1 and y==0 then return enemy end end})
game={level={map=map},energy_to_act=1000}
core={fov={distance=function(x,y,a,b) return math.sqrt((x-a)^2+(y-b)^2) end}}
actor.x, actor.y = 0,0
actor.reactionToward=function() return -1 end
actor.useEnergy=function(self,n) self.energy_spent=(self.energy_spent or 0)+n end
check(State.rewrite(actor,1,recipe()) and actor.energy_spent==1000, 'safe rewrite consumes one actual turn')
enemy={}
check(not State.rewrite(actor,1,recipe()) and actor.energy_spent==1000, 'unsafe rewrite cannot mutate or spend time')
enemy=nil
check(not State.rewrite(actor,1,recipe(nil,nil,4)) and actor.energy_spent==1000, 'locked rewrite cannot spend time')
actor.magecraft.pending={recipe=recipe(),remaining=1,tx=0,ty=0}
check(not State.rewrite(actor,1,recipe()) and actor.energy_spent==1000, 'chanting prohibits rewrite')
game,core,package.loaded['engine.Map']=previous_game,previous_core,previous_map
print(('MAGECRAFT PURE PASS (%d assertions)'):format(checks))
