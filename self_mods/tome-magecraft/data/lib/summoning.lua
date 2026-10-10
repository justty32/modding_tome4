local State = dofile("/data-magecraft/lib/state.lua")
local M = {catalog=dofile("/data-magecraft/general/npcs/servants.lua")}

-- All map effects are finite; nothing is stored in the character's pure-data ledger.
-- Entity.lua:377 and Tiles.lua:136 resolve explicit Shockbolt paths through /data/gfx.
M.familiar_images={ember="shockbolt/npc/elemental_fire_faeros.png",gale="shockbolt/npc/elemental_air_gwelgoroth.png"}
local visual_elements={saber="ether",archer="air",lancer="earth",rider="air",caster="ether",assassin="imaginary",berserker="fire",ember="fire",gale="air"}
local combat_sounds={saber="chop",archer="sun_whoosh",lancer="tearing",rider="lightning",caster="arcane",assassin="distortion",berserker="earth",ember="fire",gale="cloud"}
function M.visualEvent(actor,event,x,y,noble)
 local v=_G.__magecraft and _G.__magecraft.visuals
 if not (v and actor and actor.x and game and game.level) then return end
 local id=actor.magecraft_class or "caster"
 local element=visual_elements[id] or "ether"
 x,y=x or actor.x,y or actor.y
 local function emit(kind,el,px,py,radius)
  v.emit(actor,kind,el or element,px or x,py or y,{radius=radius or 1,silent=true})
 end
 if event=="strike" then
  if id=="saber" then emit("hit","ether",x,y) if noble then emit("field","ether",actor.x,actor.y,2) emit("burst","ether",x,y,3) end
  elseif id=="archer" then
   local tx,ty=x,y
   if noble then local _,ex,ey=actor:canProject({type="beam",range=9,force_max_range=true},x,y) tx,ty=ex or x,ey or y end
   v.trace(actor,"air",tx,ty) if noble then emit("cast","air",actor.x,actor.y) emit("hit","ether",tx,ty) end
  elseif id=="lancer" then v.trace(actor,"earth",x,y) emit(noble and "pull" or "hit","earth",x,y)
  elseif id=="rider" or id=="gale" then emit("blink","air",actor.x,actor.y) v.trace(actor,"air",x,y) if noble then emit("burst","air",x,y,3) end
  elseif id=="caster" then emit("cast","ether",actor.x,actor.y) emit("burst","ether",x,y,noble and 3 or 2) if noble then emit("heal","ether",actor.x,actor.y) end
  elseif id=="assassin" then emit("pull","imaginary",x,y) if noble then emit("blink","imaginary",actor.x,actor.y) emit("hit","imaginary",x,y) end
  elseif id=="berserker" then emit("burst","earth",x,y,noble and 3 or 1) if noble then emit("burst","fire",actor.x,actor.y,2) end
  else v.trace(actor,element,x,y) emit("burst",element,x,y) end
  game:playSoundNear(actor,"talents/"..(noble and ({saber="chant_one",archer="sun_move",lancer="brokenglass",rider="thunderstorm",caster="chant_three",assassin="reality_breach",berserker="scream"})[id] or combat_sounds[id] or "arcane"))
 elseif event=="summon" then emit("summon",element,x,y,2) game:playSoundNear(actor,"talents/teleport")
 elseif event=="dismiss" then emit("pull",element,x,y,2) game:playSoundNear(actor,"talents/dispel")
 elseif event=="death" then emit("interrupt",element,x,y,2) game:playSoundNear(actor,"talents/echo")
 elseif event=="seal_recall" then emit("blink","fire",x,y,2) game:playSoundNear(actor,"talents/teleport")
 elseif event=="seal_cast" then emit("cast","fire",x,y,2) game:playSoundNear(actor,"talents/chant_two")
 elseif event=="seal_od" then emit("heal","fire",x,y,2) game:playSoundNear(actor,"talents/heal")
 elseif event=="resupply" then emit("cast","ether",x,y) game:playSoundNear(actor,"actions/gem") end
end

local function state(a)
 local s=State.ensure(a)
 s.summoning=s.summoning or {reserved_od=0,seals=3,noble_charges=0}
 local c=s.summoning
 if c.seals==nil then c.seals=3 end
 c.seals=math.max(0,math.min(3,math.floor(tonumber(c.seals) or 0)))
 c.reserved_od=math.max(0,tonumber(c.reserved_od) or 0)
 return c,s
end
M.state=state
function M.definition(id) for _,v in ipairs(M.catalog) do if v.id==id then return v end end end
function M.find(a)
 if not (game and game.party) then return end
 for member in pairs(game.party.members) do
  if member.summoner==a and member.magecraft_servant and not member.dead then member.magecraft_owner_uid=a.uid return member end
 end
end
function M.rebind(a)
 local c=state(a)
 local member=M.find(a)
 if c.contract and not member then c.contract=nil c.reserved_od=0 c.noble_charges=0 State.ensure(a) end
 if member then
  member.summoner=a
  local d=M.definition(c.contract)
  if d then
   if member.image~=d.image then member.image=d.image member:removeAllMOs() end
   local reserved=math.ceil(((a.max_od or 0)+c.reserved_od)*d.reserve)
   if reserved~=c.reserved_od then c.reserved_od=reserved State.ensure(a) end
  end
 end
 return member
end
local function free(a)
 if not (game and game.level and game.zone) or game.zone.wilderness then return nil end
 return util.findFreeGrid(a.x,a.y,3,true,{[require("engine.Map").ACTOR]=true})
end
local function material(a,key,n)
 local s=State.ensure(a)
 local p=s.progression
 if not (p and p.materials and (p.materials[key] or 0)>=n) then return false,"缺少材料："..key end
 p.materials[key]=p.materials[key]-n
 return true
end
local function spawn(a,d,x,y,temporary,power,duration_bonus)
 local NPC=require "mod.class.NPC"
 local level=a.level or 1
 local m=NPC.new{
  name=d.name, display=temporary and "f" or "S", color=colors.LIGHT_BLUE, image=d.image or M.familiar_images[d.id],
  type="humanoid", subtype="human", faction=a.faction,
  desc=d.note or "限時使魔。", autolevel="none", level_range={level,level}, exp_worth=0,
  ai="summoned", ai_real="tactical", ai_state={talent_in=1,ally_compassion=10},
  stats={str=20+level,dex=20+level,con=20,mag=20+level,wil=20,cun=20},
  max_life=(80+level*15)*(d.life or 0.6), life_rating=0, life_regen=0,
  combat_armor=d.armor or 2,combat_def=d.id=="assassin" and 25+level or 8+level,
  combat={dam=(12+level*2)*(d.damage or 0.7),atk=25+level*2,apr=10,dammod={str=0.6}},
  global_speed_base=(d.id=="rider" or d.id=="gale") and 1.25 or 1,
  summoner=a,summoner_gain_exp=true, magecraft_owner_uid=a.uid,
  magecraft_servant=not temporary or nil,magecraft_class=d.id,
  magecraft_familiar=temporary or nil,summon_time=temporary and math.max(1,6+math.floor((power or 20)/20)+(duration_bonus or 0)) or nil,
  remove_from_party_on_death=true, no_inventory_access=true,no_points_on_levelup=true,
  hotkey={},hotkey_page=1,move_others=true,open_door=true,
  on_die=function(self)
   _G.__magecraft.summoning.visualEvent(self,"death")
   if self.magecraft_servant and self.summoner then
    local c=_G.__magecraft.summoning.state(self.summoner) c.contract=nil c.reserved_od=0 c.noble_charges=0 _G.__magecraft.state.ensure(self.summoner)
   end
  end,
 }
 m:resolve() m:resolve(nil,true) m:forceLevelup(level)
 local tid=m["T_MAGECRAFT_SERVANT_"..(temporary and (d.id=="ember" and "CASTER" or "RIDER") or string.upper(d.id))]
 if tid then m:learnTalent(tid,true,1) end
 if not temporary and m.T_MAGECRAFT_NOBLE then m:learnTalent(m.T_MAGECRAFT_NOBLE,true,1) end
 m.life=m.max_life
 game.party:addMember(m,{control=temporary and "no" or "full",type="magecraft",title=temporary and "使魔" or "從者",keep_between_levels=not temporary,temporary_level=temporary,orders={target=true,leash=true,anchor=true,talents=true,behavior=true}})
 game.zone:addEntity(game.level,m,"actor",x,y)
 M.visualEvent(m,"summon")
 return m
end
-- Core operations are time-neutral; the contract dialog pays one action on success.
function M.contract(a,id)
 local c,s=state(a)
 local d=M.definition(id)
 if not d then return false,"未知職階" end
 if not s.opened then return false,"尚未開通回路" end
 if not (s.progression and s.progression.completed and s.progression.completed.contracts) then return false,"先完成契約研究" end
 if M.find(a) or c.contract then return false,"只能維持一位從者；先解除現有契約" end
 local x,y=free(a) if not x then return false,"此處無法召喚" end
 local reserve=math.ceil((a.max_od or 0)*d.reserve)
 if (a.od or 0)<reserve then return false,"Od不足以締結契約" end
 local ok,why=material(a,"catalyst",1) if not ok then return false,why end
 local m=spawn(a,d,x,y)
 c.contract=id c.reserved_od=reserve c.noble_charges=1
 a.od=math.max(0,a.od-reserve) State.ensure(a)
 return true,m
end
function M.dismiss(a)
 local c=state(a) local m=M.find(a)
 if not m and not c.contract then return false,"沒有契約" end
 if m then
  if game.player==m then game.party:setPlayer(a,true) end
  M.visualEvent(m,"dismiss")
  game.party:removeMember(m,true) m:disappear()
 end
 c.contract=nil c.reserved_od=0 c.noble_charges=0 State.ensure(a)
 return true,"已解除；恢復容量，不返還Od或素材"
end
function M.resupply(a)
 local c=state(a)
 if not M.find(a) then return false,"沒有從者" end
 if (c.noble_charges or 0)>=1 then return false,"寶具已有充能" end
 local ok,why=material(a,"gem",1) if not ok then return false,why end
 c.noble_charges=1 M.visualEvent(M.find(a),"resupply") return true,"寶具充能完成"
end
function M.commandSeal(a,mode)
 local c=state(a)
 if c.seals<=0 then return false,"令咒已用盡，無法自然恢復" end
 if mode=="recall" then
  local m=M.find(a) if not m then return false,"沒有從者" end
  local x,y=free(a) if not x then return false,"沒有召回空間" end
  m:move(x,y,true) m.life=m.max_life
 elseif mode=="cast" then
  if c.next_cast then return false,"下一術式已有令咒強化" end
  c.next_cast=true
 elseif mode=="od" then
  if (a.od or 0)>=(a.max_od or 0) then return false,"Od已滿" end
  State.refill(a)
 else return false,"未知令咒" end
 c.seals=c.seals-1
 M.visualEvent(a,"seal_"..mode)
 return true,"令咒永久消耗一枚"
end
function M.canResolve(a,result,recipe)
 if recipe.system~="familiar" then return true end
 if not free(a) then return false,"沒有使魔召喚空間" end
 for member in pairs(game.party.members) do
  if member.summoner==a and member.magecraft_familiar and not member.dead then return false,"一次只能維持一隻使魔" end
 end
 return true
end
function M.resolve(a,result,recipe)
 local ok,why=M.canResolve(a,result,recipe) if not ok then return false,why end
 local x,y=free(a) if not x then return false,"沒有使魔召喚空間" end
 local ember=recipe.element=="fire"
 local m=spawn(a,{id=ember and "ember" or "gale",name=ember and "燼火使魔" or "疾風使魔",life=0.5,damage=0.6},x,y,true,result.power,result.duration_bonus)
 m.magecraft_recipe={element=recipe.element,system=recipe.system,verses=recipe.verses}
 if not ember then
  a:setEffect(a.EFF_SENSE,m.summon_time,{range=6+math.min(4,recipe.verses or 1),actor=1,trap=1,object=0})
  a:setEffect(a.EFF_SENSE_HIDDEN,m.summon_time,{power=math.max(10,result.power or 10)})
 end
 return true
end
return M
