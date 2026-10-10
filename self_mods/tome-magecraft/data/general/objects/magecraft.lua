-- use_simple consumes one action/object: mod/class/Object.lua:242,338;
-- return protocol: data/general/objects/brotherhood-artifacts.lua:354-357.
local function material(self,who)
  local lib=_G.__magecraft
  if not (lib and lib.progression) then return {used=false} end
  lib.progression.addMaterial(who,self.magecraft_material,1)
  if lib.visuals then lib.visuals.emit(who,'cast','ether',who.x,who.y,{radius=0.5}) end
  game.logPlayer(who,'已將%s存入魔術材料庫。',self.name)
  return {used=true,id=true,destroy=true}
end
newEntity{
 define_as='BASE_MAGECRAFT_SUPPLY', name='魔術耗材', type='misc', subtype='magecraft', display='*',
 color=colors.VIOLET, image='object/ruby.png', encumber=0.1, cost=8,
 identified=true, material_level=1, level_range={1,50}, power_source={arcane=true},
}
for _,entry in ipairs{
 {'MAGECRAFT_REAGENT','地脈殘響','essence','object/red_crystal_shard.png','研究與鍛鍊所需的精華。使用後存入材料庫 1 份精華；消耗一回合。'},
 {'MAGECRAFT_CORE','地脈結晶核心','core','object/artifact/crystal_focus.png','高階術式研究素材。使用後存入材料庫 1 顆核心；消耗一回合。'},
 {'MAGECRAFT_CATALYST','英靈契約媒材','catalyst','object/artifact/orb_scrying.png','向契約師締約的媒材。使用後存入材料庫 1 份催化媒材；消耗一回合。'},
 {'MAGECRAFT_RESEARCH_GEM','儀式寶石','gem','object/rune_gold.png','用於研究、儀式及寶具補給；不直接恢復 Od。使用後存入材料庫 1 顆寶石；消耗一回合。'},
} do
 newEntity{base='BASE_MAGECRAFT_SUPPLY',define_as=entry[1],name=entry[2],magecraft_material=entry[3],image=entry[4],desc=entry[5],use_simple={name='將材料存入魔術材料庫',use=material}}
end
newEntity{
 base='BASE_MAGECRAFT_SUPPLY',define_as='MAGECRAFT_OD_GEM',name='充能 Od 寶石',cost=14,image='object/artifact/jewel_gem_burning_star.png',
 desc='使用後恢復 45 Od，消耗寶石與一回合。只能在周圍 7 格內無可見敵人、未詠唱時使用。不能超過先天回路的 Od 上限。',
 use_simple={name='在安全處恢復 45 Od',use=function(self,who)
  if not (who.magecraft and who.magecraft.opened and who.incOd) then return {used=false} end
  if who.magecraft.pending then game.logPlayer(who,'詠唱中不能吸收寶石。') return {used=false} end
  for _,a in pairs(game.level.entities or {}) do
   if a.x and a.y and not a.dead and a.reactionToward and who:reactionToward(a)<0 and core.fov.distance(who.x,who.y,a.x,a.y)<=7 and who:canSee(a) and who:hasLOS(a.x,a.y) then
    game.logPlayer(who,'附近仍有敵人，無法安定吸收寶石。') return {used=false}
   end
  end
  if who:getOd()>=who:getMaxOd() then game.logPlayer(who,'Od 已滿，未消耗寶石。') return {used=false} end
  who:incOd(45)
  local visuals=_G.__magecraft and _G.__magecraft.visuals
  if visuals then visuals.emit(who,'heal','water',who.x,who.y,{radius=0.7}) end
  return {used=true,id=true,destroy=true}
 end},
}
newEntity{
 define_as='BASE_MAGECRAFT_VESTMENT',name='魔術禮裝',type='armor',subtype='cloth',slot='BODY',
 display='[',color=colors.VIOLET,image=resolvers.image_material('robe','cloth'),encumber=2,
 cost=35,identified=true,material_level=1,level_range={1,50},power_source={arcane=true},
}
newEntity{base='BASE_MAGECRAFT_VESTMENT',define_as='MAGECRAFT_AMPLIFIER',image='object/artifact/crimson_robe.png',name='增幅禮裝',
 desc='以防護交換術式強度：魔術效力 +20%，所有傷害抗性 -10%。不改變先天回路。',
 wielder={magecraft_power_bonus=20,resists={all=-10}},}
newEntity{base='BASE_MAGECRAFT_VESTMENT',define_as='MAGECRAFT_ECONOMIZER',image='object/artifact/robe_black_robe.png',name='節流禮裝',
 desc='長時間消耗戰：魔術 Od 消耗 -20%，魔術效力 -10%。不改變先天回路。',
 wielder={magecraft_od_discount=20,magecraft_power_bonus=-10},}
newEntity{base='BASE_MAGECRAFT_VESTMENT',define_as='MAGECRAFT_STABILIZER',image='object/artifact/robe_temporal_augmentation_robe.png',name='抑熱禮裝',
 desc='連續詠唱的安全餘裕：每次施術熱量增加減少 3，魔術效力 -15%。不改變先天回路。',
 wielder={magecraft_heat_reduction=3,magecraft_power_bonus=-15},}
