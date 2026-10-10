-- Plain-data research ledger; no actor/entity references enter saved progression.
local State = dofile('/data-magecraft/lib/state.lua')
local Schema = dofile('/data-magecraft/lib/schema.lua')
local M = {}
local function count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
function M.ensure(actor)
 local s=State.ensure(actor)
 if type(s.progression)~='table' then
  s.progression={elements={fire=true,water=true,earth=true},systems={interference=true,reinforcement=true},max_verses=1,materials={},completed={},encounters={},casts={},visited={},kills=0}
  if s.opened then
   s.progression.systems.projection=true
   s.progression.max_verses=3
   s.progression.legacy=true
  end
 end
 local p=s.progression
 for _,k in ipairs{'elements','systems','materials','completed','encounters','casts','visited'} do if type(p[k])~='table' then p[k]={} end end
 p.kills=tonumber(p.kills) or 0
 p.max_verses=tonumber(p.max_verses) or 1
 return p,s
end
function M.available(actor,recipe)
 local s=actor.magecraft or {}
 local p=s.progression or {elements={fire=true,water=true,earth=true},systems={interference=true,reinforcement=true,projection=true},max_verses=3}
 if not s.opened then return false,'尚未開通回路' end
 if not Schema.validRecipe(recipe) then return false,'配方無效' end
 if not p.elements[recipe.element] then return false,'元素尚未研究' end
 if not p.systems[recipe.system] then return false,'系統尚未研究' end
 if recipe.verses>p.max_verses then return false,'節數尚未研究' end
 return true
end
function M.addMaterial(actor,key,amount)
 if not ({essence=true,core=true,gem=true,catalyst=true})[key] or type(amount)~='number' or amount<1 or amount%1~=0 then return false end
 local p=M.ensure(actor) p.materials[key]=(p.materials[key] or 0)+amount return true
end
function M.enter(actor,zone,level)
 local p=M.ensure(actor)
 if not zone or zone.wilderness then return false end
 local name=zone.short_name or zone.name
 if not name or name=='magecraft+academy' then return false end
 p.eligible=true
 local key=tostring(name)..':'..tostring(type(level)=='table' and (level.level or level.depth) or level)
 if not p.visited[key] then p.visited[key]=true M.addMaterial(actor,'essence',1) end
 return true
end
function M.recordEncounter(actor,id)
 if id==nil then return false end
 local p,s=M.ensure(actor) id=tostring(id)
 if p.encounters[id] then return false end
 p.encounters[id]=true p.kills=p.kills+1 p.eligible=true
 if s.opened then s.control=math.min(100,(s.control or 0)+1) end
 if p.kills%3==0 then M.addMaterial(actor,'essence',1) end
 return true
end
-- Actor uid is session-local. Persist a monotonic owner sequence and a victim
-- flag instead, so save/reload cannot merge fresh enemies with old credits.
function M.recordDeath(actor,victim)
 if type(victim)~='table' or victim.magecraft_death_credited then return false end
 local p=M.ensure(actor)
 local sequence=tonumber(p.encounter_sequence) or 0
 if sequence~=sequence or sequence==math.huge or sequence<0 then sequence=0 end
 sequence=math.floor(sequence)
 local id
 repeat sequence=sequence+1 id='death:'..sequence until not p.encounters[id]
 if not M.recordEncounter(actor,id) then return false end
 p.encounter_sequence=sequence
 victim.magecraft_death_credited=true
 return true
end
function M.recordCast(actor,recipe,result)
 if type(result)~='table' or result.effective~=true or not Schema.validRecipe(recipe) then return false end
 local p,s=M.ensure(actor) if not s.opened then return false end
 local key=recipe.element..':'..recipe.system..':'..recipe.verses
 if p.casts[key] then return false end
 p.casts[key]=true
 s.control=math.min(100,(s.control or 0)+1)
 return true
end
local function money(a) return tonumber(a.money) or 0 end
local function spend(a,n) if a.incMoney then a:incMoney(-n) else a.money=money(a)-n end end
local function atAcademy()
 local g=rawget(_G,'game')
 return g and g.zone and g.zone.short_name=='magecraft+academy'
end
function M.open(actor,method,origin)
 local p,s=M.ensure(actor)
 if s.opened then return false,'回路已開通；先天數值不會重抽。' end
 if not atAcademy() then return false,'必須在學院導師處開通。' end
 if not Schema.validOrigin(origin) then return false,'請先選擇起源：保存、流動或破壞。' end
 if not p.eligible then return false,'先進入任一冒險地城，再回學院開通。' end
 if method=='materials' then
  if (p.materials.essence or 0)<3 then return false,'需要 3 份精質。' end
 elseif method=='gold' then
  if money(actor)<60 then return false,'需要 60 金幣。' end
 else return false,'請選擇金幣或材料開通。' end
 if method=='materials' then p.materials.essence=p.materials.essence-3 else spend(actor,60) end
 State.open(actor,{origin=origin})
 for slot=1,s.slot_capacity do
  local id=actor['T_MAGECRAFT_SIGIL_'..slot]
  if id and actor.learnTalent and not (actor.knowTalent and actor:knowTalent(id)) then actor:learnTalent(id,true,1) end
 end
 return true,'回路已開通。請使用魔術回路編輯刻印。'
end
M.research={
 {id='verses2',name='二節構成',gold=35,essence=2,diversity=2,kills=3,verses=2},
 {id='projection',name='投影系統',gold=45,essence=2,diversity=2,kills=3,system='projection'},
 {id='air',name='風元素',gold=50,essence=3,diversity=3,kills=5,element='air'},
 {id='familiar',name='使魔系統',gold=65,essence=3,diversity=3,kills=6,system='familiar'},
 {id='verses3',name='三節構成',gold=100,essence=5,diversity=5,kills=10,requires='verses2',verses=3},
 {id='ether',name='以太元素',gold=100,essence=5,diversity=5,kills=10,element='ether'},
 {id='ward',name='結界系統',gold=100,essence=4,diversity=5,kills=10,system='ward'},
 {id='transmutation',name='轉換系統',gold=100,essence=4,diversity=5,kills=10,system='transmutation'},
 {id='imaginary',name='虛數元素',gold=150,essence=6,core=1,diversity=8,kills=18,element='imaginary'},
 {id='verses4',name='四節構成',gold=200,essence=8,core=1,diversity=10,kills=24,requires='verses3',verses=4},
 {id='contracts',name='從者契約術',gold=80,essence=2,diversity=6,kills=8},
}
for slot=4,8 do M.research[#M.research+1]={id='slot'..slot,name='刻印槽 '..slot,gold=(slot-3)*40,essence=(slot-3)*2,diversity=(slot-3)*2,kills=(slot-3)*4,requires=slot>4 and 'slot'..(slot-1) or nil,slot=slot} end
local function find(id) for _,r in ipairs(M.research) do if r.id==id then return r end end end
function M.status(actor,id)
 local p,s=M.ensure(actor) local r=find(id)
 if not r then return false,'未知研究' end
 if p.completed[id] or (r.verses and p.max_verses>=r.verses) or (r.slot and s.slot_capacity>=r.slot) or (r.element and p.elements[r.element]) or (r.system and p.systems[r.system]) then return false,'已完成',r end
 local details=('金幣 %d/%d；精質 %d/%d；核心 %d/%d\n有效配方 %d/%d；敵人擊殺 %d/%d'):format(money(actor),r.gold,p.materials.essence or 0,r.essence,p.materials.core or 0,r.core or 0,count(p.casts),r.diversity,p.kills,r.kills)
 local prereq=true
 if r.requires then
  local _,reason=M.status(actor,r.requires)
  prereq=reason=='已完成'
  if not prereq then details=details..'\n前置研究：'..find(r.requires).name end
 end
 if not atAcademy() then details=details..'\n研究須在學院完成。' end
 local ok=atAcademy() and s.opened and prereq and money(actor)>=r.gold and (p.materials.essence or 0)>=r.essence and (p.materials.core or 0)>=(r.core or 0) and count(p.casts)>=r.diversity and p.kills>=r.kills
 return ok,details,r
end
function M.claim(actor,id)
 local ok,reason,r=M.status(actor,id) if not ok then return false,reason end
 local p,s=M.ensure(actor)
 spend(actor,r.gold) p.materials.essence=p.materials.essence-r.essence
 p.materials.core=(p.materials.core or 0)-(r.core or 0)
 p.completed[id]=true
 if r.element then p.elements[r.element]=true end
 if r.system then p.systems[r.system]=true end
 if r.verses then
  p.max_verses=r.verses
  local floor=({[2]=65,[3]=120,[4]=190})[r.verses]
  s.od_bonus=math.max(s.od_bonus or 0,floor-s.circuits.quantity*(2+s.circuits.quality))
 end
 if r.slot then
  s.slot_capacity=r.slot
  local tid=actor['T_MAGECRAFT_SIGIL_'..r.slot]
  if tid and actor.learnTalent and not (actor.knowTalent and actor:knowTalent(tid)) then actor:learnTalent(tid,true,1) end
 end
 if State.refresh then State.refresh(actor) else State.ensure(actor) end
 return true,'研究完成：'..r.name
end
function M.buy(actor,key)
 local price=({gem=20,catalyst=35})[key]
 if not price then return false,'未知補給' end
 if money(actor)<price then return false,'金幣不足，未扣款。' end
 spend(actor,price) M.addMaterial(actor,key,1)
 return true,'材料已存入研究材料庫。'
end
function M.summary(actor)
 local p=M.ensure(actor)
 return ('精質 %d／核心 %d／寶石 %d／催化劑 %d\n有效配方 %d；擊殺 %d；節數 %d'):format(p.materials.essence or 0,p.materials.core or 0,p.materials.gem or 0,p.materials.catalyst or 0,count(p.casts),p.kills,p.max_verses)
end
return M
