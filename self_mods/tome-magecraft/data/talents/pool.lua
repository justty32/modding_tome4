newTalent {
	name = "Magecraft Od Pool",
	short_name = "MAGECRAFT_OD_POOL",
	type = { "base/class", 1 },
	mode = "passive",
	hide = "always",
	no_unlearn_last = true,
	info = function() return "讓角色持有 Od、回路、刻印與詠唱狀態。" end,
	callbackOnActBase = function(self)
		local c = _G.__magecraft and _G.__magecraft.caster
		if c then c.tick(self) end
	end,
	callbackOnMove = function(self, t, moved, force, ox, oy)
		if moved and ox and oy and (self.x ~= ox or self.y ~= oy) then
			local c = _G.__magecraft and _G.__magecraft.caster
			if c then c.interrupt(self, "movement") end
		end
	end,
	callbackOnTeleport = function(self, t, moved)
		if moved then
			local c = _G.__magecraft and _G.__magecraft.caster
			if c then c.interrupt(self, "teleport") end
		end
	end,
	callbackOnHit = function(self, t, hit)
		if not self.__magecraft_backlash and hit and (hit.value or 0) > 0 then
			local c = _G.__magecraft and _G.__magecraft.caster
			if c then c.interrupt(self, "damage") end
		end
	end,
	callbackOnRest = function(self, t, what)
		if what ~= "start" then return end
		local lib = _G.__magecraft
		if not lib then return end
		local state = lib.state.ensure(self)
		state.heat = 0
		lib.state.refill(self)
	end,
}
