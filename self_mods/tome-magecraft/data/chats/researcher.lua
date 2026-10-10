newChat{id='welcome',text='研究用有效配方、敵人擊殺與地城材料解鎖新元素、系統、節數及刻印槽。材料與金幣有限，請選擇你的發展方向。',answers={
 {'開啟研究',action=function(npc,player) game:registerDialog(require('mod.dialogs.MagecraftResearchDialog').new(player)) end},
 {'離開'},
}}
return 'welcome'
