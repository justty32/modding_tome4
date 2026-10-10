local Dialog=require 'engine.ui.Dialog'
local names={preservation='保存',flow='流動',destruction='破壞'}
local function opening(player,method,origin)
 local price=method=='gold' and '支付 60 金幣' or '消耗 3 份精質'
 Dialog:yesnoPopup('確認開通回路',price..'，選擇「'..names[origin]..'」起源開通？起源、先天回路與親和確定後不可更換。',function(yes)
  if yes then local ok,msg=_G.__magecraft.progression.open(player,method,origin) Dialog:simplePopup(ok and '開通完成' or '無法開通',msg) end
 end)
end
newChat{id='welcome',text='回路開通：先進入任一冒險地城，在學院支付 60 金幣或 3 份精質。任何職業皆可學習。先選擇起源，再確認付款。',answers={
 {'保存起源：熱量 −1，威力 ×0.85',jump='preservation'},
 {'流動起源：消耗 ×0.8，熱量 +2',jump='flow'},
 {'破壞起源：穿透 20%，持續時間 −1',jump='destruction'},
 {'查看魔術回路',action=function(npc,player) if player.magecraft and player.magecraft.opened then game:registerDialog(require('mod.dialogs.MagecraftCircuitDialog').new(player)) else Dialog:simplePopup('回路','尚未開通。') end end},
 {'離開'},
}}
for _,id in ipairs{'preservation','flow','destruction'} do
 local origin=id
 newChat{id=origin,text='選定起源：'..names[origin]..'。開通時揭露一次先天回路與元素親和。已開通的角色不會重新抽取或再次扣款。',answers={
  {'支付 60 金幣開通',action=function(npc,player) opening(player,'gold',origin) end},
  {'支付 3 份精質開通',action=function(npc,player) opening(player,'materials',origin) end},
  {'返回',jump='welcome'},
 }}
end
return 'welcome'
