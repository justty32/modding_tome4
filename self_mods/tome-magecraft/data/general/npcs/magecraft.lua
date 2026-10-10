local Talents=require 'engine.interface.ActorTalents'
local DamageType=require 'engine.DamageType'
-- Equipment/drop resolver examples: data/general/npcs/thieve.lua:26-38;
-- on_act executes during each actor action: mod/class/Actor.lua:773.
newEntity{
 define_as='BASE_MAGECRAFT_HUMAN',type='humanoid',subtype='human',display='p',color=colors.VIOLET,
 image='npc/humanoid_human_arcane_blade.png',body={INVEN=20,MAINHAND=1,OFFHAND=1,BODY=1},
 autolevel='caster',level_range={1,50},rank=2,size_category=3,exp_worth=1,
 stats={str=12,dex=12,mag=18,con=12,wil=15,cun=12},max_life=90,life_rating=6,
 combat={dam=10,atk=12,apr=0,dammod={str=0.6}},combat_armor=2,combat_def=3,
 infravision=10,open_door=true,ai='dumb_talented_simple',ai_state={ai_move='move_complex',talent_in=1},
 faction='enemies',max_mana=100,mana_regen=2,
 resolvers.equip{{type='weapon',subtype='staff',autoreq=true},{type='armor',subtype='cloth',autoreq=true}},
 on_act=function(self)
  local DamageType=require "engine.DamageType"
  local b=self.magecraft_blast
  if b and game.turn>b.turn then
   self.magecraft_blast=nil
   local visuals=_G.__magecraft and _G.__magecraft.visuals
   if visuals then
    visuals.removeGround(self.magecraft_blast_marker)
    visuals.emit(self,'hit','fire',b.x,b.y,{radius=1})
   end
   self.magecraft_blast_marker=nil
   self:project({type='ball',radius=1,range=100,selffire=false},b.x,b.y,DamageType.FIRE,24+self.level*2)
   game.logSeen(self,'%s的地脈燃爆引爆！',self.name)
  end
 end,
 on_die=function(self)
  local visuals=_G.__magecraft and _G.__magecraft.visuals
  if visuals then visuals.removeGround(self.magecraft_blast_marker) end
  self.magecraft_blast_marker=nil self.magecraft_blast=nil
 end,
}
for _,e in ipairs{
 {'MAGECRAFT_MENTOR','回路導師','mentor','揭露回路、學習術式、鍛鍊控制與恢復 Od。','npc/humanoid_human_meranas__herald_of_angolwen.png'},
 {'MAGECRAFT_SUPPLIER','魔術補給員','supplier','出售功能不同的禮裝與 Od 寶石，管理研究補給。','npc/humanoid_human_alchemist.png'},
 {'MAGECRAFT_CONTRACTOR','英靈契約師','contractor','消耗催化媒材締結英靈契約，整備令咒與寶具。','npc/humanoid_thalore_ziguranth_summoner.png'},
 {'MAGECRAFT_RESEARCHER','術式研究員','researcher','以地脈材料解鎖四節、虛數與特殊系統。','npc/humanoid_shalore_shalore_rune_master.png'},
} do
 newEntity{base='BASE_MAGECRAFT_HUMAN',define_as=e[1],name=e[2],desc=e[4],image=e[5],can_talk='magecraft+'..e[3],
  faction='allied-kingdoms',rank=3,max_life=1000,invulnerable=1,never_move=1,ai='simple',
 }
end
local function loot(extra)
 return resolvers.drops{chance=100,nb=1,{defined=extra}}
end
newEntity{base='BASE_MAGECRAFT_HUMAN',define_as='MAGECRAFT_SKIRMISHER',image='npc/humanoid_human_arcane_blade.png',name='斷句衛兵',
 desc='近身兩格內會打斷詠唱。保持距離、束縛其移動，或用一節即發術式擊倒。',
 resolvers.talents{[Talents.T_MAGECRAFT_DISRUPT]=1},
 loot('MAGECRAFT_REAGENT'),resolvers.drops{chance=25,nb=1,{defined='MAGECRAFT_OD_GEM'}},
}
newEntity{base='BASE_MAGECRAFT_HUMAN',define_as='MAGECRAFT_NULLIFIER',image='npc/humanoid_shalore_rhaloren_inquisitor.png',name='封聲監督者',
 desc='射程五格的封聲射線會中斷詠唱並嘗試沉默。利用掩體、前排或八回合冷卻空檔。',
 ai_state={ai_move='move_complex',talent_in=1},
 resolvers.talents{[Talents.T_MAGECRAFT_SILENCE]=1},
 loot('MAGECRAFT_REAGENT'),resolvers.drops{chance=25,nb=1,{defined='MAGECRAFT_OD_GEM'}},
}
newEntity{base='BASE_MAGECRAFT_HUMAN',define_as='MAGECRAFT_ELEMENTAL',image='npc/humanoid_human_fire_wyrmic.png',name='燃脈構裝師',
 desc='會鎖定位置，於下次行動引爆半徑一的火焰。看到火紅預警圈後離開兩格可躲避。耐火但怕寒冰。',
 resists={[DamageType.FIRE]=45,[DamageType.COLD]=-25},
 resolvers.talents{[Talents.T_MAGECRAFT_ERUPTION]=1},
 loot('MAGECRAFT_REAGENT'),resolvers.drops{chance=35,nb=1,{defined='MAGECRAFT_CORE'}},
}
newEntity{base='BASE_MAGECRAFT_HUMAN',define_as='MAGECRAFT_DRAINER',image='npc/humanoid_human_hexer.png',name='吸脈獵手',
 desc='射程四格吸取 Od；以牆壁遮蔽射線或維持遠距離。具有奧術防護，但物理攻擊有效。',
 resists={[DamageType.ARCANE]=40,[DamageType.PHYSICAL]=-15},
 resolvers.talents{[Talents.T_MAGECRAFT_DRAIN]=1},
 loot('MAGECRAFT_REAGENT'),resolvers.drops{chance=35,nb=1,{defined='MAGECRAFT_CATALYST'}},
}
local guardian_images={'npc/humanoid_human_high_gladiator.png','npc/elemental_fire_greater_faeros.png','npc/humanoid_human_necromancer.png'}
local guardians={
 {1,'斷詠守門者','近距離打斷與遠距離封聲。利用射線遮蔽、即發一節術式與冷卻窗口；暗影傷害可穿過其物理防護。',
  { [Talents.T_MAGECRAFT_DISRUPT]=1,[Talents.T_MAGECRAFT_SILENCE]=1 },{[DamageType.PHYSICAL]=25,[DamageType.DARKNESS]=-20}},
 {2,'灼脈核心','耐火、畏寒冰。預警後離開燃爆點，不要貪長詠唱；吸脈射程只有四格。',
  { [Talents.T_MAGECRAFT_ERUPTION]=1,[Talents.T_MAGECRAFT_DRAIN]=1 },{[DamageType.FIRE]=65,[DamageType.COLD]=-35}},
 {3,'空域監察者','以封聲、吸脈與燃爆交錯施壓。奧術抗性高、物理薄弱；利用英靈前排擋射線，自己避開燃爆。',
  { [Talents.T_MAGECRAFT_ERUPTION]=1,[Talents.T_MAGECRAFT_DRAIN]=1,[Talents.T_MAGECRAFT_SILENCE]=1 },{[DamageType.ARCANE]=65,[DamageType.PHYSICAL]=-25}},
}
for _,g in ipairs(guardians) do
 newEntity{base='BASE_MAGECRAFT_HUMAN',define_as='MAGECRAFT_GUARDIAN_'..g[1],name=g[2],desc=g[3],image=guardian_images[g[1]],
  magecraft_guardian=g[1],rank=3.5,max_life=180+g[1]*80,life_rating=9,exp_worth=3,
  resists=g[5],resolvers.talents(g[4]),loot('MAGECRAFT_CORE'),loot('MAGECRAFT_CATALYST'),loot('MAGECRAFT_OD_GEM'),
 }
end
