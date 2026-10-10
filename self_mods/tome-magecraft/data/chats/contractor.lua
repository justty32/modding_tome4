newChat{id='welcome',text='從者佔用持續 Od 供給；契約、召喚與寶具的消耗皆在管理面板列出。',answers={
 {'從者管理',action=function(npc,player) game:registerDialog(require('mod.dialogs.MagecraftContractDialog').new(player)) end},
 {'離開'},
}}
return 'welcome'
