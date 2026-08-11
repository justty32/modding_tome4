-- The only writer for actor.magecraft.  Persisted data remains plain Lua values.
local Schema = dofile("/data-magecraft/lib/schema.lua")
local M = {}

local function integer(value, fallback, low, high)
	value = tonumber(value) or fallback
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

local function sanitizeSigils(sigils)
	local out = {}
	for slot = 1, Schema.max_sigils do
		local recipe = sigils and Schema.copyRecipe(sigils[slot])
		if recipe then out[slot] = recipe end
	end
	return out
end

local function sanitizePending(pending)
	if type(pending) ~= "table" then return nil end
	local recipe = Schema.copyRecipe(pending.recipe)
	local tx, ty = tonumber(pending.tx), tonumber(pending.ty)
	local remaining = integer(pending.remaining, 0, 0, 99)
	if not recipe or not tx or not ty or remaining < 1 then return nil end
	return {
		slot = integer(pending.slot, 1, 1, Schema.max_sigils),
		recipe = recipe, tx = tx, ty = ty, remaining = remaining,
		zone = type(pending.zone) == "string" and pending.zone or nil,
		level = tonumber(pending.level), heat = integer(pending.heat, 0, 0),
		requires_actor = pending.requires_actor == true,
	}
end

function M.ensure(actor)
	assert(type(actor) == "table", "magecraft state needs an actor table")
	local state = type(actor.magecraft) == "table" and actor.magecraft or {}
	state.schema = Schema.VERSION
	state.opened = state.opened == true
	-- Three slots are available at opening; later content may raise this up to the
	-- eight statically registered talents without changing the save-data shape.
	state.slot_capacity = integer(state.slot_capacity, 3, 1, Schema.max_sigils)
	state.control = integer(state.control, 0, 0, 100)
	state.heat = integer(state.heat, 0, 0)
	state.sigils = sanitizeSigils(state.sigils)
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
	state.origin = options.origin
	return state
end

function M.refill(actor)
	local state = M.ensure(actor)
	if not state.circuits then return false, "回路尚未揭露" end
	local max_od = state.circuits.quantity * (2 + state.circuits.quality)
	actor.max_od = max_od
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
	local pool = actor.T_MAGECRAFT_OD_POOL
	if pool and type(actor.learnTalent) == "function" and not (actor.knowTalent and actor:knowTalent(pool)) then
		actor:learnTalent(pool, true, 1)
	end
	-- Re-opening is an idempotent migration-safe no-op: it must not restore Od the
	-- player spent between calls.  Explicit recovery uses refill().
	if newly_opened then M.refill(actor) end
	return state
end

function M.setSigil(actor, slot, recipe)
	local state = M.ensure(actor)
	slot = integer(slot, 0)
	if slot < 1 or slot > Schema.max_sigils then return false, "刻印槽必須在 1 到 " .. Schema.max_sigils end
	if recipe == nil then state.sigils[slot] = nil return true end
	local copy = Schema.copyRecipe(recipe)
	if not copy then return false, "無效術式配方" end
	state.sigils[slot] = copy
	return true, copy
end

return M
