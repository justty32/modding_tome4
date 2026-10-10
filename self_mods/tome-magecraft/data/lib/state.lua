-- The only writer for actor.magecraft.  Persisted data remains plain Lua values.
local Schema = dofile("/data-magecraft/lib/schema.lua")
local M = {}

local function integer(value, fallback, low, high)
	value = tonumber(value)
	if not value or value ~= value or value == math.huge or value == -math.huge then value = fallback end
	value = math.floor(value)
	if low and value < low then value = low end
	if high and value > high then value = high end
	return value
end

local function randomInt(source, low, high)
	if type(source) == "function" then return integer(source(low, high), low, low, high) end
	if source and type(source.range) == "function" then return integer(source.range(low, high), low, low, high) end
	if source and type(source.random) == "function" then return integer(source.random(low, high), low, low, high) end
	return math.random(low, high)
end

local function sanitizeSigils(sigils, capacity)
	local out = {}
	for slot = 1, capacity do
		local recipe = type(sigils) == "table" and Schema.copyRecipe(sigils[slot])
		if recipe then out[slot] = recipe end
	end
	return out
end

local function sanitizePending(pending)
	if type(pending) ~= "table" then return nil end
	local recipe = Schema.copyRecipe(pending.recipe)
	local tx, ty = tonumber(pending.tx), tonumber(pending.ty)
	local remaining = integer(pending.remaining, 0, 0, 99)
	if not recipe or not tx or not ty or tx ~= tx or ty ~= ty
		or tx == math.huge or tx == -math.huge or ty == math.huge or ty == -math.huge
		or tx % 1 ~= 0 or ty % 1 ~= 0 or remaining < 1 then return nil end
	return {
		slot = integer(pending.slot, 1, 1, Schema.max_sigils),
		recipe = recipe, tx = tx, ty = ty, remaining = remaining,
		zone = type(pending.zone) == "string" and pending.zone or nil,
		level = tonumber(pending.level), heat = integer(pending.heat, 0, 0),
		requires_actor = pending.requires_actor == true,
	}
end

-- Capacity extensions are earned; innate circuits remain unchanged. Supply is
-- persisted separately so sanitizing the actor never silently frees a servant.
function M.resourceLimits(actor)
 local s = type(actor.magecraft) == "table" and actor.magecraft or {}
 local c = type(s.circuits) == "table" and s.circuits or {}
 local base = integer(c.quantity, 0, 0, 60) * (2 + integer(c.quality, 1, 1, 5))
 local bonus = integer(s.od_bonus, 0, 0)
 local summons = type(s.summoning) == "table" and s.summoning or {}
 local reserved = integer(summons.reserved_od, 0, 0)
 return math.max(0, base + bonus - reserved), base, reserved
end

function M.refresh(actor)
 local maximum = M.resourceLimits(actor)
 actor.min_od, actor.max_od, actor.od_regen = 0, maximum, 0
 actor.od = integer(actor.od, 0, 0, maximum)
 return maximum
end

function M.ensure(actor)
	assert(type(actor) == "table", "magecraft state needs an actor table")
	local state = type(actor.magecraft) == "table" and actor.magecraft or {}
	state.schema = Schema.VERSION
	state.opened = state.opened == true
	-- Three slots are available at opening; later content may raise this up to the
	-- eight statically registered talents without changing the save-data shape.
	state.slot_capacity = integer(state.slot_capacity, Schema.min_sigils, Schema.min_sigils, Schema.max_sigils)
	state.control = integer(state.control, 0, 0, 100)
	state.heat = integer(state.heat, 0, 0)
	state.sigils = sanitizeSigils(state.sigils, state.slot_capacity)
	state.pending = sanitizePending(state.pending)
	if type(state.circuits) == "table" then
		state.circuits = {
			quantity = integer(state.circuits.quantity, Schema.circuit_quantity.min, Schema.circuit_quantity.min, Schema.circuit_quantity.max),
			quality = integer(state.circuits.quality, Schema.circuit_quality.min, Schema.circuit_quality.min, Schema.circuit_quality.max),
		}
	else
		state.circuits = nil
	end
	if not Schema.validElement(state.affinity) then state.affinity = nil end
	if state.origin ~= nil and type(state.origin) ~= "string" then state.origin = nil end
	-- Old saves may predate resource initialization. ActorResource.incOd adds to
	-- od and bounds against min_od/max_od (vendor/t-engine4/engines/te4-1.7.6/engine/interface/ActorResource.lua:77).
	if state.opened and state.circuits then
        actor.magecraft = state
        M.refresh(actor)
	end
	actor.magecraft = state
	return state
end

function M.reveal(actor, options)
	local state = M.ensure(actor)
	if state.circuits then return state end -- innate facts must never reroll
	options = options or {}
	local source = options.rng or rawget(_G, "rng")
	state.circuits = {
		quantity = randomInt(source, Schema.circuit_quantity.min, Schema.circuit_quantity.max),
		quality = randomInt(source, Schema.circuit_quality.min, Schema.circuit_quality.max),
	}
	state.affinity = options.affinity and Schema.validElement(options.affinity)
		and options.affinity or Schema.elements[randomInt(source, 1, #Schema.elements)]
	state.origin = Schema.validOrigin(options.origin) and options.origin or "preservation"
	return state
end

function M.profile(actor)
 local s = type(actor.magecraft) == "table" and actor.magecraft or {}
 return { circuits = s.circuits, control = s.control, affinity = s.affinity, origin = s.origin,
  equipment = { power_bonus = tonumber(actor.magecraft_power_bonus) or 0,
   od_discount = tonumber(actor.magecraft_od_discount) or 0,
   heat_reduction = tonumber(actor.magecraft_heat_reduction) or 0 },
  progression = s.progression, summoning = s.summoning }
end

-- Engine-bound edit admission stays separate from the plain-data setter.
function M.canRewrite(actor)
 local s = type(actor.magecraft) == "table" and actor.magecraft or {}
 if actor.dead or s.pending then return false, "詠唱中或死亡時無法重刻" end
 if not game or not game.level or not game.level.map or not actor.x or not actor.y then return false, "目前無法重刻" end
 local Map = require "engine.Map"
 for x = actor.x - 10, actor.x + 10 do
  for y = actor.y - 10, actor.y + 10 do
   if game.level.map:isBound(x,y) then
    local other = game.level.map(x,y,Map.ACTOR)
    if other and other ~= actor and not other.dead and actor:reactionToward(other) < 0
     and core.fov.distance(actor.x,actor.y,x,y) <= 10 then return false, "十格內有敵人，無法安全重刻" end
   end
  end
 end
 return true
end

function M.rewrite(actor, slot, recipe)
 local ok, why = M.canRewrite(actor)
 if not ok then return false, why end
 ok, why = M.setSigil(actor, slot, recipe)
 if not ok then return false, why end
 actor:useEnergy(game.energy_to_act)
 return true, why
end

function M.refill(actor)
	local state = M.ensure(actor)
	if not state.circuits then return false, "回路尚未揭露" end
	local max_od = M.resourceLimits(actor)
	actor.max_od = max_od
	actor.min_od = 0
	actor.od = tonumber(actor.od) or 0
	actor.od_regen = 0
	if type(actor.incOd) == "function" and type(actor.getOd) == "function" then
		actor:incOd(max_od - actor:getOd())
	elseif type(actor.setOd) == "function" then
		actor:setOd(max_od)
	else
		actor.od = max_od -- headless/plain-table fallback; engine resource replaces this.
	end
	return true, max_od
end

function M.open(actor, options)
	local state = M.reveal(actor, options)
	local newly_opened = not state.opened
	state.opened = true
	M.ensure(actor) -- initialize resource fields before the pool talent is learned
	local pool = actor.T_MAGECRAFT_OD_POOL
	if pool and type(actor.learnTalent) == "function" and not (actor.knowTalent and actor:knowTalent(pool)) then
		actor:learnTalent(pool, true, 1)
	end
	-- Re-opening is an idempotent migration-safe no-op: it must not restore Od the
	-- player spent between calls.  Explicit recovery uses refill().
	if newly_opened then M.refill(actor) else M.ensure(actor) end
	return state
end

function M.setSigil(actor, slot, recipe)
	local state = M.ensure(actor)
	if type(slot) ~= "number" or slot ~= slot or slot % 1 ~= 0
		or slot < 1 or slot > state.slot_capacity then
		return false, "刻印槽必須在 1 到 " .. state.slot_capacity
	end
	if recipe == nil then state.sigils[slot] = nil return true end
	local copy = Schema.copyRecipe(recipe)
	if not copy then return false, "無效術式配方" end
 local p = type(state.progression) == "table" and state.progression or nil
 if p and type(p.elements) == "table" and type(p.systems) == "table" then
  if not p.elements[copy.element] or not p.systems[copy.system] or copy.verses > integer(p.max_verses, 1, 1, 4) then
   return false, "此術式需要先完成對應研究"
  end
 end
	state.sigils[slot] = copy
	return true, copy
end

return M
