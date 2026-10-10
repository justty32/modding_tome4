local Map=require "engine.Map"
local DamageType=require "engine.DamageType"
local Catalog=dofile("/data-magecraft/general/npcs/servants.lua")
newTalentType{type="magecraft/servant", name="從者戰技", description="契約從者的固有戰技。",generic=false}
local function definition(self)
 local id=self.magecraft_class
 if id=="ember" then id="caster" elseif id=="gale" then id="rider" end
 for _,d in ipairs(Catalog) do if d.id==id then return d end end
end
local function strike(self,t,d,noble)
 if self.magecraft_familiar then
  local copy={} for key,value in pairs(d) do copy[key]=value end d=copy
  d.element=self.magecraft_class=="ember" and "FIRE" or "PHYSICAL"
  d.damage=0.65
 end
 local radius=noble and (d.id=="archer" and 3 or d.id=="saber" and 3 or d.id=="berserker" and 3 or d.radius) or d.radius
 local range=noble and math.max(5,d.range) or d.range
 if noble and d.id=="saber" then range=1 end
 if noble and d.id=="archer" then radius=0 end
 local tg={type=noble and d.id=="archer" and "beam" or (radius>0 and "ball" or "hit"),radius=radius,range=range,selffire=false,friendlyfire=false,talent=t}
 local x,y=self:getTarget(tg) if not x or not y then return nil end
 if not self:canProject(tg,x,y) then return nil end
 if noble and d.id=="archer" then tg.force_max_range=true end
 local owner=self.summoner
 local s=owner and _G.__magecraft.summoning.state(owner)
 local cost=owner and math.max(5,math.ceil((owner.max_od or 0)*0.75)) or 0
 if noble then
  if not s or (s.noble_charges or 0)<1 then game.logPlayer(self,"寶具未充能。") return nil end
  if (owner.od or 0)<cost then game.logPlayer(self,"御主Od不足，寶具需%d。",cost) return nil end
  owner.od=owner.od-cost s.noble_charges=s.noble_charges-1
 end
 _G.__magecraft.summoning.visualEvent(self,"strike",x,y,noble)
 local power=(18+(self.level or 1)*3)*d.damage*(noble and 3.5 or 1)
 local dtype=DamageType[d.element]
 self:project(tg,x,y,function(px,py)
  local a=game.level.map(px,py,Map.ACTOR)
  if not a or self:reactionToward(a)>=0 then return end
  local damage=power
  if noble and d.id=="assassin" then damage=damage*(1+math.max(0,1-a.life/a.max_life)) end
  local before_life=a.life
  DamageType:get(dtype).projector(self,px,py,dtype,damage)
  if (a.dead or a.life<before_life) and self.magecraft_familiar and self.magecraft_recipe and owner and not self.magecraft_research_hit then
   local p=_G.__magecraft.progression
   if p and p.recordCast then p.recordCast(owner,self.magecraft_recipe,{effective=true}) self.magecraft_research_hit=true end
  end
  if not a.dead and d.id=="lancer" and a:canBe("pin") then a:setEffect(a.EFF_PINNED,noble and 5 or 2,{src=self,apply_power=100}) end
  if not a.dead and d.id=="assassin" and a:canBe("slow") then a:setEffect(a.EFF_SLOW,noble and 5 or 2,{src=self,power=0.25,apply_power=100}) end
  if not a.dead and noble and d.id=="rider" and a:canBe("knockback") then a:knockback(self.x,self.y,3) end
 end)
 if noble and d.id=="saber" then self:setEffect(self.EFF_DAMAGE_SHIELD,5,{power=power,src=self}) end
 if noble and d.id=="caster" then self:heal(self.max_life*0.5,self) if owner and not owner.dead then owner:heal(owner.max_life*0.3,self) end end
 if d.id=="berserker" then self:takeHit(self.max_life*(noble and 0.15 or 0.03),self) end
 return true
end
local icons={saber="slash",archer="piercing_arrow",lancer="pinning_shot",rider="rush",caster="manathrust",assassin="shadowstrike",berserker="death_dance"}
for _,entry in ipairs(Catalog) do
 local d=entry
 newTalent{
  name=d.special,image="talents/"..icons[d.id]..".png",short_name="MAGECRAFT_SERVANT_"..string.upper(d.id),type={"magecraft/servant",1},points=1,
  cooldown=d.id=="archer" and 3 or 5,range=d.range,radius=d.radius,requires_target=true,
  tactical={ATTACK=2},no_npc_use=false,
  action=function(self,t) return strike(self,t,d,false) end,
  info=function(self,t) return d.note.."\n戰技不消耗御主Od；每次使用有獨立冷卻。" end,
 }
end
newTalent{
 name="寶具解放",image="talents/shattering_impact.png",short_name="MAGECRAFT_NOBLE",type={"magecraft/servant",1},points=1,
 cooldown=15,range=9,requires_target=true,no_npc_use=true,
 action=function(self,t) local d=definition(self) if d then return strike(self,t,d,true) end end,
 info=function(self,t)
  local d=definition(self)
  return (d and (d.noble.."："..d.note) or "契約從者的寶具。").."\n消耗一次寶具充能及御主目前可用Od上限的75%（最低5）。初契約一發，以一份寶石補給。只可由玩家直接控制從者發動。"
 end,
}
