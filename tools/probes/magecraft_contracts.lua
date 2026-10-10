-- Scratch-only: real Party/NPC contracts, seven class actions, command seals, and Party ZIP save/load.
-- Uses temporary maps and restores the player's real level/party even after assertion failures.
local lib = assert(_G.__magecraft, 'missing magecraft')
local U = assert(lib.summoning, 'missing summoning')
local S = lib.state
local Map, Level = require 'engine.Map', require 'engine.Level'
local Grid, Actor, Party = require 'mod.class.Grid', require 'mod.class.Actor', require 'mod.class.Party'
local Savefile = require 'engine.Savefile'
local oldlevel, oldparty, oldplayer, oldwild, oldsave = game.level, game.party, game.player, game.zone.wilderness, Savefile:getCurrent()
local all, count = true, 0
local function ck(name, value)
 count=count+1 all=all and not not value
 print(('[PROBE.MAGECRAFT_CONTRACTS] %s = %s'):format(name,value and 'PASS' or 'FAIL'))
end
local function map()
 local lev=Level.new(1,Map.new(24,24)) lev.zone=game.zone
 for x=0,23 do for y=0,23 do lev.map(x,y,Map.TERRAIN,Grid.new{name='contract floor',type='floor',subtype='floor',display='.',color=colors.WHITE}) end end
 return lev
end
local function actor(name,x,y,faction)
 local a=Actor.new{name=name,type='humanoid',subtype='human',faction=faction or 'players',level=10,max_life=10000,life=10000,combat={dam=1},combat_def=0,combat_armor=0,energy={value=10000},resists={all=0},no_drops=true,no_party_class=true}
 a:move(x,y,true) game.level:addEntity(a) return a
end
local function scene()
 game.level=map() game.zone.wilderness=false
 local a=actor('contract master',10,10)
 game.player=a game.party=Party.new{name='magecraft-contract-party'}
 game.party:addMember(a,{main=true,control='full',keep_between_levels=true})
 local s=S.open(a,{rng=function(lo,hi) return hi end,affinity='fire'})
 s.progression=s.progression or {} s.progression.materials={catalyst=20,gem=20} s.progression.completed=s.progression.completed or {} s.progression.completed.contracts=true
 return a,s
end
local function members() local n=0 for _ in pairs(game.party.members) do n=n+1 end return n end
local function ready(a) a.energy.value=10000 a.talents_cd={} end
local function aim(a,t)
 a.getTarget=function() return t.x,t.y,t end
end
local ok, err=xpcall(function()
 local a,s=scene()
 local full=a.max_od local paid=a.od local catalysts=s.progression.materials.catalyst
 s.progression.completed.contracts=nil
 ck('locked_contract_free_failure',not U.contract(a,'saber') and a.od==paid and members()==1 and s.progression.materials.catalyst==catalysts)
 s.progression.completed.contracts=true s.progression.materials.catalyst=0
 ck('missing_material_free_failure',not U.contract(a,'saber') and a.od==paid and members()==1)
 s.progression.materials.catalyst=catalysts
 local good,m=U.contract(a,'saber')
 ck('contract_real_party',good and m and game.party:hasMember(m) and game.level:hasEntity(m) and U.find(a)==m and m.summoner==a)
 assert(m,'contract did not create servant')
 local c=U.state(a)
 ck('reserved_od_limits_capacity',c.reserved_od>0 and a.max_od==full-c.reserved_od and a.od==paid-c.reserved_od)
 ck('contract_material_cost',s.progression.materials.catalyst==catalysts-1)
 local od, reserve, n=a.od,c.reserved_od,members()
 ck('duplicate_contract_free_failure',not U.contract(a,'archer') and a.od==od and U.state(a).reserved_od==reserve and members()==n and s.progression.materials.catalyst==catalysts-1)
 S.refill(a)
 ck('refill_obeys_supply_cap',a.od==full-reserve)
 local seals=c.seals
 ck('invalid_seal_free',not U.commandSeal(a,'invalid') and c.seals==seals)
 ck('full_od_seal_free',not U.commandSeal(a,'od') and c.seals==seals)
 m:move(18,18,true) m.life=m.max_life/2
 ck('recall_heals_and_moves',U.commandSeal(a,'recall') and m.life==m.max_life and core.fov.distance(a.x,a.y,m.x,m.y)<=3 and c.seals==2)
 ck('cast_seal_persists',U.commandSeal(a,'cast') and c.next_cast and c.seals==1)
 ck('duplicate_cast_free',not U.commandSeal(a,'cast') and c.seals==1)
 a.od=0
 ck('third_seal_restores_od',U.commandSeal(a,'od') and c.seals==0 and a.od==a.max_od)
 a.od=0 S.open(a) U.state(a)
 ck('reopening_never_restores_seals',c.seals==0 and not U.commandSeal(a,'od') and a.od==0)
 -- Serialize the entire real Party entity graph, including both actors and references.
 local testparty,testlevel=game.party,game.level
 game.player=oldplayer game.party=oldparty game.level=oldlevel
 savefile_pipe:push('magecraft-contract-roundtrip','entity',testparty,'engine.Savefile') savefile_pipe:forceWait()
 local save=Savefile.new('magecraft-contract-roundtrip')
 local loaded=save:loadEntity('magecraft-contract-party')
 ck('zip_loaded_party',loaded and loaded~=testparty and type(loaded.hasMember)=='function')
 assert(loaded,'party ZIP roundtrip failed')
 local b
 for member,def in pairs(loaded.members) do if def.main then b=member end end
 ck('zip_loaded_owner',b and b~=a and b.magecraft~=a.magecraft and type(b.getOd)=='function')
 assert(b,'loaded master missing')
 game.party=loaded game.player=b game.level=testlevel
 for member in pairs(loaded.members) do if member.magecraft_servant then print('[PROBE.MAGECRAFT_CONTRACTS] loaded_identity',a.uid,b.uid,member.magecraft_owner_uid,member.summoner==b) end end
 local bm=U.rebind(b) local bc=U.state(b)
 ck('zip_contract_supply_seals',bm and bc.contract=='saber' and bc.reserved_od==reserve and bc.seals==0 and bc.next_cast and b.max_od==full-reserve)
 ck('zip_actor_reference_rebound',bm and bm~=m and bm.summoner==b and loaded:hasMember(bm))
 n=members() U.rebind(b) U.rebind(b)
 ck('rebind_no_duplicates',members()==n and U.find(b)==bm)
 -- Exercise real Party leaving-level retention and place retained actors in the new map.
 game.party:leftLevel(false)
 game.level=map() game.level.level=2
 for member in pairs(game.party.members) do game.zone:addEntity(game.level,member,'actor',member==b and 10 or 11,10) end
 ck('cross_level_party_follow',U.rebind(b)==bm and game.level:hasEntity(bm) and bm.summoner==b and members()==2)
 if bm then
  local loadedtarget=actor('loaded target',12,10,'enemies') aim(bm,loadedtarget) ready(bm) S.refill(b)
  ck('loaded_servant_noble_functions',bm:useTalent(bm.T_MAGECRAFT_NOBLE,nil,nil,nil,loadedtarget,true,true) and loadedtarget.life<10000 and U.state(b).noble_charges==0)
 end
 od=b.od
 ck('dismiss_removes_party_and_supply',U.dismiss(b) and not game.party:hasMember(bm) and not game.level:hasEntity(bm) and not U.find(b) and U.state(b).reserved_od==0 and b.max_od==full and b.od==od)
 ck('recall_without_servant_free',not U.commandSeal(b,'recall') and U.state(b).seals==0)
 for _,d in ipairs(U.catalog) do
  a,s=scene() good,m=U.contract(a,d.id) ck(d.id..'_summoned',good and m and game.party:hasMember(m)) assert(m,'missing '..d.id)
  local tid=m['T_MAGECRAFT_SERVANT_'..string.upper(d.id)]
  ck(d.id..'_learned_class_action',tid and m:knowTalent(tid))
  m:move(11,10,true)
  local target=actor('contract target',12,10,'enemies') aim(m,target)
  local adjacent=actor('adjacent enemy',12,11,'enemies')
  local friend=actor('friendly witness',12,9,'players')
  local behind=d.id=='archer' and actor('behind target',13,10,'enemies')
  local life=target.life local selflife=m.life
  ready(m)
  local used=m:useTalent(tid,nil,nil,nil,target,true,true)
  ck(d.id..'_class_action_damage',used and target.life<life)
  ck(d.id..'_class_geometry',d.radius>0 and adjacent.life<10000 or d.radius==0 and adjacent.life==10000)
  ck(d.id..'_class_spares_allies',friend.life==10000 and a.life==a.max_life)
  if d.id=='lancer' then ck('lancer_class_pins',target:hasEffect(target.EFF_PINNED)) end
  if d.id=='assassin' then ck('assassin_class_slows',target:hasEffect(target.EFF_SLOW)) end
  if d.id=='berserker' then ck('berserker_class_self_cost',m.life<selflife) end
  c=U.state(a) life=target.life a.life=a.max_life/2 m.life=m.max_life/2
  ready(m) used=m:useTalent(m.T_MAGECRAFT_NOBLE,nil,nil,nil,target,true,true)
  ck(d.id..'_noble_damage_and_charge',used and target.life<life and c.noble_charges==0)
  ck(d.id..'_noble_spares_allies',friend.life==10000)
  if d.id=='saber' then ck('saber_noble_shields_self',m:hasEffect(m.EFF_DAMAGE_SHIELD)) end
  if d.id=='archer' then ck('archer_noble_pierces_line',behind.life<10000) end
  if d.id=='caster' then ck('caster_noble_heals_both',a.life>a.max_life/2 and m.life>m.max_life/2) end
  if d.id=='rider' then ck('rider_noble_displaces',target.x~=12 or target.y~=10) end
  ready(m) life=target.life
  ck(d.id..'_empty_noble_fails',not m:useTalent(m.T_MAGECRAFT_NOBLE,nil,nil,nil,target,true,true) and target.life==life)
  local gems=s.progression.materials.gem
  ck(d.id..'_resupply_cost',U.resupply(a) and c.noble_charges==1 and s.progression.materials.gem==gems-1)
  ck(d.id..'_full_resupply_free',not U.resupply(a) and s.progression.materials.gem==gems-1)
  local before=a.max_od+c.reserved_od
  m:die(a)
  ck(d.id..'_death_releases_supply',not U.find(a) and not U.state(a).contract and U.state(a).reserved_od==0 and a.max_od==before and not game.party:hasMember(m))
 end
end,debug.traceback)
game.level=oldlevel game.party=oldparty game.player=oldplayer game.zone.wilderness=oldwild Savefile:setCurrent(oldsave)
if not ok then all=false print('[PROBE.MAGECRAFT_CONTRACTS] exception = FAIL '..tostring(err):gsub('[\128-\255]','?')) end
print(('[PROBE.MAGECRAFT_CONTRACTS] overall = %s checks=%d'):format(all and 'PASS' or 'FAIL',count))
assert(all,'magecraft contracts probe failed')
