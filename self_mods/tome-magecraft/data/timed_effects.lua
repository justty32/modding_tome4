local newEffect = dofile("/data-magecraft/lib/effect_visuals.lua")(newEffect)

local DamageType = require "engine.DamageType"

newEffect {
	name = "MAGECRAFT_CHANTING", desc = "魔術詠唱",
	long_desc = function(self)
		local p = self.magecraft and self.magecraft.pending
		return p and ("正在組成術式，尚餘 %d 回合。移動或受傷會中斷且不退還 Od。"):format(p.remaining)
			or "術式正等待發動。"
	end,
	type = "magical", subtype = { arcane = true }, status = "beneficial",
	parameters = {},
	on_gain = function() return "#Target# 開始詠唱。", "+詠唱" end,
	on_lose = function() return "#Target# 的詠唱結束。", "-詠唱" end,
	deactivate = function(self)
		-- Dispel/expiration must also cancel the pending recipe. Normal finish
		-- and interrupt clear it before removing this effect.
		if self.magecraft then self.magecraft.pending = nil end
	end,
}

newEffect {
	name = "MAGECRAFT_SCORCHED", desc = "術式灼燒",
	long_desc = function(self, eff) return ("每回合受到 %d 點火焰傷害。"):format(eff.power) end,
	type = "magical", subtype = { fire = true }, status = "detrimental",
	parameters = { power = 5 },
	on_timeout = function(self, eff)
		if self.dead then return true end
		DamageType:get(DamageType.FIRE).projector(eff.src or self, self.x, self.y, DamageType.FIRE, eff.power)
	end,
}

newEffect {
	name = "MAGECRAFT_SLOWED", desc = "水縛",
	long_desc = function(self, eff) return ("整體速度降低 %d%%。"):format(eff.slow * 100) end,
	type = "magical", subtype = { cold = true, slow = true }, status = "detrimental",
	parameters = { slow = 0.15 },
	activate = function(self, eff) eff.tmp = self:addTemporaryValue("global_speed_add", -eff.slow) end,
	deactivate = function(self, eff) self:removeTemporaryValue("global_speed_add", eff.tmp) end,
}

newEffect {
	name = "MAGECRAFT_MISTED", desc = "霧障",
	long_desc = function(self, eff) return ("命中降低 %d。"):format(eff.power) end,
	type = "magical", subtype = { water = true }, status = "detrimental",
	parameters = { power = 8 },
	activate = function(self, eff) eff.tmp = self:addTemporaryValue("combat_atk", -eff.power) end,
	deactivate = function(self, eff) self:removeTemporaryValue("combat_atk", eff.tmp) end,
}

newEffect {
	name = "MAGECRAFT_WARD", desc = "組成結界",
	long_desc = function(self, eff) return ("所有抗性提高 %d%%。"):format(eff.power) end,
	type = "magical", subtype = { ward = true }, status = "beneficial",
	parameters = { power = 10 },
	activate = function(self, eff) eff.tmp = self:addTemporaryValue("resists", { all = eff.power }) end,
	deactivate = function(self, eff) self:removeTemporaryValue("resists", eff.tmp) end,
}

newEffect {
	name = "MAGECRAFT_REINFORCED", desc = "強化術式",
	long_desc = function(self, eff) return ("物理與法術強度提高 %d。"):format(eff.power) end,
	type = "magical", subtype = { arcane = true }, status = "beneficial",
	parameters = { power = 10 },
	activate = function(self, eff)
		eff.phy = self:addTemporaryValue("combat_physpower", eff.power)
		eff.spl = self:addTemporaryValue("combat_spellpower", eff.power)
	end,
	deactivate = function(self, eff)
		self:removeTemporaryValue("combat_physpower", eff.phy)
		self:removeTemporaryValue("combat_spellpower", eff.spl)
	end,
}

-- Melee enchant damage uses mod/class/interface/Combat.lua:761-765.
-- Temporary values follow data/timed_effects/physical.lua:1087.
newEffect {
 name="MAGECRAFT_BLADE", desc="投影炎刃", type="magical", subtype={fire=true}, status="beneficial",
 parameters={power=10},
 long_desc=function(self,eff) return ("近戰命中附加 %d 火焰傷害；投影武器不佔裝備槽。"):format(eff.power) end,
 activate=function(self,eff) eff.tmp=self:addTemporaryValue("melee_project",{[DamageType.FIRE]=eff.power}) end,
 deactivate=function(self,eff) self:removeTemporaryValue("melee_project",eff.tmp) end,
}
newEffect {
 name="MAGECRAFT_HASTE", desc="風行強化", type="magical", subtype={speed=true}, status="beneficial",
 parameters={power=0.15},
 long_desc=function(self,eff) return ("整體速度提高 %d%%，護甲降低 10。"):format(eff.power*100) end,
 activate=function(self,eff)
  eff.speed=self:addTemporaryValue("global_speed_add",eff.power)
  eff.armor=self:addTemporaryValue("combat_armor",-10)
 end,
 deactivate=function(self,eff)
  self:removeTemporaryValue("global_speed_add",eff.speed)
  self:removeTemporaryValue("combat_armor",eff.armor)
 end,
}
newEffect {
 name="MAGECRAFT_WEAKENED", desc="虛數侵蝕", type="magical", subtype={curse=true}, status="detrimental",
 parameters={power=15},
 long_desc=function(self,eff) return ("造成的所有傷害降低 %d%%。"):format(eff.power) end,
 activate=function(self,eff) eff.tmp=self:addTemporaryValue("inc_damage",{all=-eff.power}) end,
 deactivate=function(self,eff) self:removeTemporaryValue("inc_damage",eff.tmp) end,
}
local function fieldPosition(self)
 local f=self.magecraft and self.magecraft.field
 return f and (" 固定中心 (%d, %d)，半徑 %d，尚餘 %d 回合。離開範圍即失效。"):format(f.x,f.y,f.radius,math.max(0,f.remaining)) or ""
end
newEffect {
 name="MAGECRAFT_SPELLGUARD", desc="乙太結界", type="magical", subtype={ward=true}, status="beneficial",
 parameters={power=15},
 long_desc=function(self,eff) return ("位於固定結界內，非物理抗性提高 %d%%，移動速度降低 20%%。"):format(eff.power)..fieldPosition(self) end,
 activate=function(self,eff)
  local resist={}; for _,name in ipairs{"FIRE","COLD","LIGHTNING","ARCANE","DARKNESS","LIGHT","NATURE","BLIGHT","MIND","TEMPORAL","ACID"} do if DamageType[name] then resist[DamageType[name]]=eff.power end end
  eff.res=self:addTemporaryValue("resists",resist)
  eff.speed=self:addTemporaryValue("movement_speed",-0.2)
 end,
 deactivate=function(self,eff)
  self:removeTemporaryValue("resists",eff.res)
  self:removeTemporaryValue("movement_speed",eff.speed)
 end,
}
newEffect {
 name="MAGECRAFT_PHASE", desc="虛數結界", type="magical", subtype={ward=true}, status="beneficial",
 parameters={power=15},
 long_desc=function(self,eff) return ("位於固定結界內，防禦與法術豁免提高 %d，造成傷害降低 20%%。"):format(eff.power)..fieldPosition(self) end,
 activate=function(self,eff)
  eff.def=self:addTemporaryValue("combat_def",eff.power)
  eff.save=self:addTemporaryValue("combat_spellresist",eff.power)
  eff.dam=self:addTemporaryValue("inc_damage",{all=-20})
 end,
 deactivate=function(self,eff)
  self:removeTemporaryValue("combat_def",eff.def)
  self:removeTemporaryValue("combat_spellresist",eff.save)
  self:removeTemporaryValue("inc_damage",eff.dam)
 end,
}

-- This indicator reports the existing formula/caster heat rules; it adds no
-- damage, delay or resource modifier of its own.
newEffect {
 name="MAGECRAFT_OVERHEATED", desc="回路過熱", type="other",
 subtype={magecraft_heat=true}, status="detrimental", parameters={zone="warm"},
 long_desc=function(self,eff)
  local lib=_G.__magecraft
  local state=self.magecraft or {}
  local warm,severe=lib.formula.heatThresholds(lib.state.profile(self))
  local text=("回路積熱 %d。過熱門檻 %d；嚴重過熱門檻 %d。\n"):format(state.heat or 0,warm,severe)
  if eff.zone=="severe" then
   return text.."嚴重過熱：Od 消耗 ×1.5、詠唱延長（最多三回合）；每回合受到最大生命 1% 的反噬（至少 1）。安全休息可散熱。"
  end
  return text.."過熱：詠唱延長一回合，最多三回合。安全休息可散熱。"
 end,
}
