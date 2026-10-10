require "engine.class"
local Dialog=require "engine.ui.Dialog"
local ListColumns=require "engine.ui.ListColumns"
local Textzone=require "engine.ui.Textzone"
module(...,package.seeall,class.inherit(Dialog))
function _M:init(actor)
 self.actor=actor
 Dialog.init(self,"從者契約與令咒",math.floor(game.w*0.76),math.floor(game.h*0.78))
 local lib=_G.__magecraft.summoning
 local c=lib.state(actor)
 local s=actor.magecraft
 local stock=s.progression and s.progression.materials or {}
 self.status=Textzone.new{width=self.iw,height=70,auto_height=true,text=("現有契約：%s　封存Od：%d　令咒：%d/3（永久消耗）\n催化媒材：%d　寶石：%d　寶具充能：%d\n解除只恢復容量，不退還Od或媒材。召喚需完成契約研究。"):format(c.contract or "無",c.reserved_od,c.seals,stock.catalyst or 0,stock.gem or 0,c.noble_charges or 0)}
 local rows={}
 for _,d in ipairs(lib.catalog) do
  local id=d.id
  rows[#rows+1]={name=d.name.."（封存"..math.floor(d.reserve*100).."% Od）",detail=d.note,run=function() return lib.contract(actor,id) end}
 end
 rows[#rows+1]={name="解除契約",detail="清除從者，解封容量；不退素材或Od。",run=function() return lib.dismiss(actor) end}
 rows[#rows+1]={name="寶具補給",detail="消耗一份寶石，補至一發。",run=function() return lib.resupply(actor) end}
 rows[#rows+1]={name="令咒：召回",detail="永久消耗一枚，召回從者並回滿其生命。",run=function() return lib.commandSeal(actor,"recall") end}
 rows[#rows+1]={name="令咒：強制施術",detail="永久消耗一枚，下一術式跳過詠唱，仍付Od。",run=function() return lib.commandSeal(actor,"cast") end}
 rows[#rows+1]={name="令咒：魔力補充",detail="永久消耗一枚，回滿目前可用Od。",run=function() return lib.commandSeal(actor,"od") end}
 self.list=ListColumns.new{width=self.iw,height=self.ih-self.status.h-8,scrollbar=true,columns={{name="操作",width=35,display_prop="name"},{name="效果",width=65,display_prop="detail"}},list=rows,fct=function(item)
  if not item then return end
  local ok,msg=item.run()
  if ok and actor.useEnergy then actor:useEnergy(game.energy_to_act) end
  if type(msg)=="string" then game.logPlayer(actor,"%s",msg) end
  if ok then game:unregisterDialog(self) end
 end}
 self:loadUI{{left=0,top=0,ui=self.status},{left=0,top=self.status,ui=self.list}}
 self:setFocus(self.list) self:setupUI()
 self.key:addBinds{EXIT=function() game:unregisterDialog(self) end}
end
