local class = require "engine.class"
local ActorTalents = require "engine.interface.ActorTalents"
local ActorTemporaryEffects = require "engine.interface.ActorTemporaryEffects"
local ActorResource = require "engine.interface.ActorResource"

local function migrate(actor)
	local lib = _G.__magecraft
	if not (actor and lib) then return end
	lib.progression.ensure(actor)
	if not actor.magecraft.opened then return end
	local state = lib.state.open(actor)
	for slot = 1, state.slot_capacity do
		local tid = ActorTalents["T_MAGECRAFT_SIGIL_" .. slot]
		if tid and not actor:knowTalent(tid) then actor:learnTalent(tid, true, nil, { no_unlearn = true }) end
	end
	lib.summoning.rebind(actor)
end

class:bindHook("ToME:load", function()
	_G.__magecraft = {
		schema = dofile("/data-magecraft/lib/schema.lua"),
		formula = dofile("/data-magecraft/lib/formula.lua"),
		state = dofile("/data-magecraft/lib/state.lua"),
	}
	_G.__magecraft.visuals = dofile("/data-magecraft/lib/visuals.lua")
	_G.__magecraft.caster = dofile("/data-magecraft/lib/caster.lua")
	_G.__magecraft.progression = dofile("/data-magecraft/lib/progression.lua")
	_G.__magecraft.summoning = dofile("/data-magecraft/lib/summoning.lua")
	_G.__magecraft.resolver = dofile("/data-magecraft/lib/resolver.lua")

	ActorTalents:loadDefinition("/data-magecraft/talents/pool.lua")
	dofile("/data-magecraft/resources.lua")
	ActorTemporaryEffects:loadDefinition("/data-magecraft/timed_effects.lua")
	ActorTalents:loadDefinition("/data-magecraft/talents/magecraft.lua")
	ActorTalents:loadDefinition("/data-magecraft/talents/servants.lua")
	ActorTalents:loadDefinition("/data-magecraft/talents/enemies.lua")
	require("mod.class.Store"):loadStores("/data-magecraft/stores/supplies.lua")

	dofile("/hooks/magecraft/parts/selfcheck.lua")(ActorTalents, ActorTemporaryEffects, ActorResource)
	print("[MAGECRAFT] hook complete")
end)

class:bindHook("ToME:birthDone", function()
	migrate(game and game.player)
end)

class:bindHook("Game:changeLevel", function()
	local actor = game and game:getPlayer(true)
	migrate(actor)
	local lib = _G.__magecraft
	if actor and actor.magecraft and actor.magecraft.opened and lib then
		local pending = actor.magecraft.pending
		if pending and (pending.zone ~= game.zone.short_name or pending.level ~= game.level.level) then
			lib.caster.interrupt(actor, "離開施術區域")
		end
		lib.resolver.checkField(actor)
	end
end)

class:bindHook("Game:alterGameMenu", function(self, data)
	local actor = game and game.player
	if not actor then return end
	table.insert(data.menu, 1, { "魔術回路", function()
		data.unregister()
		migrate(actor)
		game:registerDialog(require("mod.dialogs.MagecraftCircuitDialog").new(actor))
	end })
	if actor.magecraft and actor.magecraft.opened then
		table.insert(data.menu, 2, { "從者與令咒", function()
			data.unregister()
			game:registerDialog(require("mod.dialogs.MagecraftContractDialog").new(actor))
		end })
	end
end)

dofile("/hooks/magecraft/parts/world.lua")
