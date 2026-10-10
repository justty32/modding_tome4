local function heatIndicator(self,lib)
 if not self.EFF_MAGECRAFT_OVERHEATED then return end
 local state=self.magecraft or {}
 local warm,severe=lib.formula.heatThresholds(lib.state.profile(self))
 local heat=state.heat or 0
 local eff=self:hasEffect(self.EFF_MAGECRAFT_OVERHEATED)
 if self.dead or not state.opened or heat<warm then
  if eff then self:removeEffect(self.EFF_MAGECRAFT_OVERHEATED) end
  return
 end
 local zone=heat>=severe and "severe" or "warm"
 if eff and eff.zone==zone then eff.dur=2
 else self:setEffect(self.EFF_MAGECRAFT_OVERHEATED,2,{zone=zone}) end
end

newTalent {
	name = "Magecraft Od Pool",
	short_name = "MAGECRAFT_OD_POOL",
	type = { "base/class", 1 },
	mode = "passive",
	hide = "always",
	no_unlearn_last = true,
	info = function() return "讓角色持有 Od、回路、刻印與詠唱狀態。" end,
	callbackOnActBase = function(self)
		local lib = _G.__magecraft
		if lib and lib.summoning then lib.summoning.rebind(self) end
		local c = lib and lib.caster
		if c then c.tick(self) end
		if lib then heatIndicator(self,lib) end
	end,
	callbackOnMove = function(self, t, moved, force, ox, oy)
		if moved and ox and oy and (self.x ~= ox or self.y ~= oy) then
			local c = _G.__magecraft and _G.__magecraft.caster
			if c then c.interrupt(self, "movement") end
			if _G.__magecraft and _G.__magecraft.resolver then _G.__magecraft.resolver.checkField(self) end
		end
	end,
	callbackOnTeleport = function(self, t, moved)
		if moved then
			local c = _G.__magecraft and _G.__magecraft.caster
			if c then c.interrupt(self, "teleport") end
			if _G.__magecraft and _G.__magecraft.resolver then _G.__magecraft.resolver.checkField(self) end
		end
	end,
	callbackOnHit = function(self, t, hit)
		if not self.__magecraft_backlash and hit and (hit.value or 0) > 0 then
			local c = _G.__magecraft and _G.__magecraft.caster
			if c then c.interrupt(self, "damage") end
		end
	end,
	callbackOnRest = function(self, t, what)
		local lib = _G.__magecraft
		if not lib then return end
		local state = lib.state.ensure(self)
		if what == "start" then
			lib.caster.interrupt(self, "開始休息")
		elseif what == "check" and state.opened then
			-- Wilderness omits callbackOnActBase (mod/class/Actor.lua:644).
			-- This callback follows the hostile check, so only completed safe
			-- resting steps may earn recovery; repeated checks earn nothing.
			if game.zone and game.zone.wilderness and self.resting then
				local cnt = self.resting.cnt or 0
				local last = self.resting.magecraft_recovered_cnt or 0
				if cnt > last then
					self:incOd((cnt - last) * math.max(1, math.ceil(self:getMaxOd() / 10)))
					state.heat = 0
					self.resting.magecraft_recovered_cnt = cnt
				end
			end
			heatIndicator(self,lib)
			return self:getOd() < self:getMaxOd() or state.heat > 0
		end
	end,
}
