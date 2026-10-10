local Dialog=require 'engine.ui.Dialog'
local function buy(player,key,price)
 Dialog:yesnoPopup('確認補給','支付 '..price..' 金幣？材料會直接存入材料庫，用於從者契約／寶具補給。',function(yes)
  if yes then local ok,msg=_G.__magecraft.progression.buy(player,key) Dialog:simplePopup(ok and '補給完成' or '補給失敗',msg) end
 end)
end
newChat{id='welcome',text='補給材料直接存入研究材料庫。寶石用於從者寶具補給；催化劑用於契約。Od 恢復請使用地城拾得的魔力寶石或安全休息。',answers={
 {'購買禮裝與 Od 寶石',action=function(npc,player) local store=game:getStore('MAGECRAFT_SUPPLIES') if store then store:loadup(game.level,game.zone) store:interact(player) else Dialog:simplePopup('補給','商店尚未載入。') end end},
 {'寶石：20 金幣',action=function(npc,player) buy(player,'gem',20) end},
 {'催化劑：35 金幣',action=function(npc,player) buy(player,'catalyst',35) end},
 {'材料庫',action=function(npc,player) Dialog:simplePopup('材料庫',_G.__magecraft.progression.summary(player)) end},
 {'離開'},
}}
return 'welcome'
