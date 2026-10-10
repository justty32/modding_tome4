-- Check the newly activated full Game save from magecraft_game_save; this is a separate console roundtrip.
local e=assert(_G.__magecraft_game_save_expected,'run magecraft_game_save first')
local lib=_G.__magecraft
local all,count=true,0
local function ck(name,ok) count=count+1 all=all and not not ok print(('[PROBE.MAGECRAFT_GAME_CHECK] %s = %s'):format(name,ok and 'PASS' or 'FAIL')) end
local a=game:getPlayer(true)
local s=lib.state.ensure(a)
local p=lib.progression.ensure(a)
local c=lib.summoning.state(a)
local m=lib.summoning.find(a)
ck('new_game_and_player_objects',game~=e.previous_game and a~=e.previous_player)
ck('level_and_zone_restored',game.level and game.zone.short_name==e.zone and game.level.level==e.level and game.level:hasEntity(a))
ck('research_and_materials',p.completed.contracts and p.completed.verses2 and p.max_verses==2 and p.materials.catalyst==8 and p.materials.gem==7 and p.materials.essence==11 and p.kills==7 and p.casts['fire:interference:1'])
ck('innate_circuits_preserved',s.circuits.quantity==e.quantity and s.circuits.quality==e.quality)
ck('od_supply_control_heat',a.od==e.od and a.max_od==e.max_od and c.reserved_od==e.reserved and s.control==31 and s.heat==17)
ck('contract_seals_charge',c.contract=='caster' and c.seals==e.seals and c.next_cast and c.noble_charges==0)
ck('servant_restored_on_real_level',m and m~=e.previous_servant and m.summoner==a and game.party:hasMember(m) and game.level:hasEntity(m))
ck('party_count_no_duplicates',#game.party.m_list==e.party_count)
lib.summoning.rebind(a) lib.summoning.rebind(a)
ck('repeat_rebind_stable',lib.summoning.find(a)==m and #game.party.m_list==e.party_count and c.reserved_od==e.reserved)
local ward=a:hasEffect(a.EFF_MAGECRAFT_WARD)
local handle=ward and ward.visual
ck('loaded_visual_handle_owned',handle and a.__particles[handle] and type(handle.dieDisplay)=='function')
a:removeEffect(a.EFF_MAGECRAFT_WARD)
ck('loaded_visual_detaches',handle and not a.__particles[handle] and not a:hasEffect(a.EFF_MAGECRAFT_WARD))
local gems=p.materials.gem
ck('loaded_resupply_operational',lib.summoning.resupply(a) and c.noble_charges==1 and p.materials.gem==gems-1)
ck('loaded_seal_operational',lib.summoning.commandSeal(a,'recall') and c.seals==e.seals-1 and m.life==m.max_life)
print(('[PROBE.MAGECRAFT_GAME_CHECK] overall = %s checks=%d'):format(all and 'PASS' or 'FAIL',count))
assert(all,'full Game save/load checks failed')
