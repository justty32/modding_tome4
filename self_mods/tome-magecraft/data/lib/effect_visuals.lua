-- Actor-owned emitters follow engine/Entity.lua:251,290; death invokes
-- effect.on_die in mod/class/Actor.lua:3195. Never put looping auras on the map.
local styles = {
 MAGECRAFT_CHANTING={icon="arcane_power",kind="chant",element="ether"},
 MAGECRAFT_SCORCHED={icon="burning_hex",kind="burn",element="fire"},
 MAGECRAFT_SLOWED={icon="slow",kind="slow",element="water"},
 MAGECRAFT_MISTED={icon="blur_sight",kind="mist",element="water"},
 MAGECRAFT_WARD={icon="stone_skin",kind="ward",element="earth"},
 MAGECRAFT_REINFORCED={icon="arcane_power",kind="reinforce",element="fire"},
 MAGECRAFT_BLADE={icon="flame",kind="blade",element="fire"},
 MAGECRAFT_HASTE={icon="lightning",kind="haste",element="air"},
 MAGECRAFT_WEAKENED={icon="curse_of_defenselessness",kind="weaken",element="imaginary"},
 MAGECRAFT_SPELLGUARD={icon="disruption_shield",kind="ward",element="ether"},
 MAGECRAFT_PHASE={icon="phase_door",kind="phase",element="imaginary"},
 MAGECRAFT_OVERHEATED={icon="inferno",kind="heat",element="fire"},
}
local function detach(self,eff)
 local visuals = _G.__magecraft and _G.__magecraft.visuals
 if eff.visual then
  if visuals then visuals.detach(self,eff.visual) else self:removeParticles(eff.visual) end
  eff.visual=nil
 end
end
-- Preserve the engine loader's registration environment through its callback.
return function(registerEffect)
 return function(def)
  local style=styles[def.name]
  def.image="talents/"..style.icon..".png"
  local activate,deactivate,on_die=def.activate,def.deactivate,def.on_die
  def.activate=function(self,eff)
   if activate then activate(self,eff) end
   local visuals=_G.__magecraft and _G.__magecraft.visuals
   if visuals and not self.dead then
    local pending=self.magecraft and self.magecraft.pending
    local element=style.element
    if def.name=="MAGECRAFT_CHANTING" and pending then element=pending.recipe.element end
    if def.name=="MAGECRAFT_OVERHEATED" and eff.zone=="warm" then element="earth" end
    eff.visual=visuals.attach(self,style.kind,element)
   end
  end
  def.deactivate=function(self,eff)
   detach(self,eff)
   if deactivate then deactivate(self,eff) end
  end
  def.on_die=function(self,eff)
   detach(self,eff)
   if on_die then on_die(self,eff) end
  end
  registerEffect(def)
 end
end
