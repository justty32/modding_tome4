require 'engine.class'
local Dialog=require 'engine.ui.Dialog'
local ListColumns=require 'engine.ui.ListColumns'
local Textzone=require 'engine.ui.Textzone'
local TextzoneList=require 'engine.ui.TextzoneList'
module(...,package.seeall,class.inherit(Dialog))
function _M:init(actor)
 self.actor=actor
 Dialog.init(self,'術式研究',math.floor(game.w*0.78),math.floor(game.h*0.76))
 self:build()
 self.key:addBinds{EXIT=function() game:unregisterDialog(self) end}
end
function _M:build()
 local p=_G.__magecraft.progression
 self.c_status=Textzone.new{width=self.iw,height=1,auto_height=true,text=p.summary(self.actor)..'\n研究永久解鎖；需求達成後仍須支付金幣與材料。'}
 local rows={}
 for _,r in ipairs(p.research) do
  local ok,why=p.status(self.actor,r.id)
  rows[#rows+1]={id=r.id,name=r.name,status=why=='已完成' and '完成' or ok and '可研究' or '需求不足'}
 end
 local height=self.ih-self.c_status.h-10
 self.c_desc=TextzoneList.new{width=math.floor(self.iw*0.52),height=height,scrollbar=true}
 self.c_list=ListColumns.new{width=math.floor(self.iw*0.45),height=height,scrollbar=true,columns={{name='研究',width=65,display_prop='name'},{name='狀態',width=35,display_prop='status'}},list=rows,select=function(item) self:show(item) end,fct=function(item) self:claim(item) end}
 self:loadUI{{left=0,top=0,ui=self.c_status},{left=0,top=self.c_status,ui=self.c_list},{right=0,top=self.c_status,ui=self.c_desc}}
 self:setFocus(self.c_list) self:setupUI() self:show(rows[1])
end
function _M:show(item)
 if not item then return end
 local _,why=_G.__magecraft.progression.status(self.actor,item.id)
 self.c_desc:switchItem(item,item.name..'\n\n'..why..'\n\n有效配方：對真正敵人產生效果，或在 6 格內有可見真敵時完成有效支援的不同元素／系統／節數組合。支援須實際恢復生命、移除負面狀態或首次建立增益／結界；使魔須命中真敵。同一配方全生涯只計一次，空放與等候不增加進度。\n精質與核心可在地脈地城取得；物品須使用後存入材料庫。\n\n按 Enter 檢查並確認研究。')
end
function _M:claim(item)
 if not item then return end
 local p=_G.__magecraft.progression
 local ok,why=p.status(self.actor,item.id)
 if not ok then Dialog:simplePopup('研究需求',why) return end
 Dialog:yesnoPopup('確認研究：'..item.name,why..'\n確認後消耗上述金幣與材料，永久解鎖。',function(yes)
  if not yes then return end
  local success,reason=p.claim(self.actor,item.id)
  Dialog:simplePopup(success and '研究完成' or '研究失敗',reason)
  game:unregisterDialog(self) game:registerDialog(_M.new(self.actor))
 end)
end
