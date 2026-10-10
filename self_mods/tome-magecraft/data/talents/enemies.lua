-- Target projection follows data/talents/spells/fire.lua:33-51; callbacks only
-- affect actors actually reached by the bolt, preserving walls and interception.
local Map = require 'engine.Map'
local DamageType = require 'engine.DamageType'
newTalentType{type='magecraft/enemies', name='魔術對抗', description='地脈守衛的可反制戰鬥機制。'}
local function bolt(self, t, callback)
 local tg = self:getTalentTarget(t)
 local x,y = self:getTarget(tg)
 if not x then return nil end
 self:project(tg,x,y,function(px,py)
  local a=game.level.map(px,py,Map.ACTOR)
  if a and self:reactionToward(a)<0 then
   local visuals=_G.__magecraft and _G.__magecraft.visuals
   if visuals then
    visuals.trace(self,t.magecraft_visual_element,px,py)
    visuals.emit(self,'hit',t.magecraft_visual_element,px,py,{radius=0.6})
   end
   callback(a,px,py)
  end
 end)
 return true
end
newTalent{
 name='斷句衝擊', short_name='MAGECRAFT_DISRUPT', image='talents/shield_pummel.png', magecraft_visual_element='earth', type={'magecraft/enemies',1}, points=1,
 cooldown=5, range=2, requires_target=true, tactical={ATTACK=1, DISABLE=2},
 target=function(self,t) return {type='bolt',range=self:getTalentRange(t),selffire=false} end,
 action=function(self,t) return bolt(self,t,function(a,x,y)
  DamageType:get(DamageType.PHYSICAL).projector(self,x,y,DamageType.PHYSICAL,12+self.level*1.5)
  if _G.__magecraft and a.magecraft then _G.__magecraft.caster.interrupt(a,'斷句衝擊') end
 end) end,
 info=function() return '距離 2 的直線衝擊，中斷正在詠唱的術式。離開近身範圍、以障礙遮蔽，或使用一節術式應對。' end,
}
newTalent{
 name='封聲射線', short_name='MAGECRAFT_SILENCE', image='talents/silence.png', magecraft_visual_element='air', type={'magecraft/enemies',1}, points=1,
 cooldown=8, range=5, is_spell=true, requires_target=true, tactical={DISABLE=3},
 target=function(self,t) return {type='bolt',range=self:getTalentRange(t),selffire=false} end,
 action=function(self,t) return bolt(self,t,function(a)
  if a:canBe('silence') then a:setEffect(a.EFF_SILENCED,2,{apply_power=self:combatSpellpower()}) end
  if _G.__magecraft and a.magecraft then _G.__magecraft.caster.interrupt(a,'封聲射線') end
 end) end,
 info=function() return '射程 5，沉默 2 回合並打斷詠唱；冷卻 8 回合。牆壁與前排可阻擋射線，沉默抗性可防止沉默。' end,
}
newTalent{
 name='吸取脈動', short_name='MAGECRAFT_DRAIN', image='talents/mana_clash.png', magecraft_visual_element='imaginary', type={'magecraft/enemies',1}, points=1,
 cooldown=6, range=4, is_spell=true, requires_target=true, tactical={ATTACK=2},
 target=function(self,t) return {type='bolt',range=self:getTalentRange(t),selffire=false} end,
 action=function(self,t) return bolt(self,t,function(a,x,y)
  DamageType:get(DamageType.ARCANE).projector(self,x,y,DamageType.ARCANE,10+self.level)
  if a.magecraft and a.magecraft.opened and a.incOd then a:incOd(-15) end
 end) end,
 info=function() return '射程 4，造成奧術傷害並消耗目標 15 Od。保持距離、遮蔽視線或先集中擊倒吸取者。' end,
}
newTalent{
 name='地脈燃爆', short_name='MAGECRAFT_ERUPTION', image='talents/fireflash.png', magecraft_visual_element='fire', type={'magecraft/enemies',1}, points=1,
 cooldown=7, range=6, is_spell=true, requires_target=true, tactical={ATTACKAREA={FIRE=2}},
 target=function(self,t) return {type='ball',radius=1,range=self:getTalentRange(t),selffire=false} end,
 action=function(self,t)
  local tg=self:getTalentTarget(t)
  local x,y=self:getTarget(tg)
  if not x then return nil end
  -- A full actor action of warning; moving out avoids the blast entirely.
  local visuals=_G.__magecraft and _G.__magecraft.visuals
  if visuals then
   visuals.removeGround(self.magecraft_blast_marker)
   self.magecraft_blast_marker=visuals.ground(self,'danger','fire',x,y,1)
   visuals.emit(self,'cast','fire',self.x,self.y,{radius=0.6})
  end
  self.magecraft_blast={x=x,y=y,turn=game.turn}
  game.logSeen(self,'#ORANGE#%s鎖定地脈燃爆：座標 (%d,%d)，下次行動引爆半徑 1！',self.name,x,y)
  return true
 end,
 info=function() return '地面留下火紅預警圈，下次行動才引爆半徑 1 的火焰。離開鎖定位置兩格，或在引爆前擊倒施術者。' end,
}
