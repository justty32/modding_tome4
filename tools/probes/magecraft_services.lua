-- Real engine Chat/UI integration at a 1024x768 layout budget; no screenshots.
local lib, actor = _G.__magecraft, game.player
assert(lib and actor and actor.magecraft and actor.magecraft.opened, 'services requires opened player')
local saved = table.clone(actor.magecraft, true)
local saved_money, saved_od, saved_max, saved_energy = actor.money, actor.od, actor.max_od, actor.energy.value
local saved_w, saved_h, saved_zone = game.w, game.h, game.zone.short_name
local initial = {} for _, d in ipairs(game.dialogs) do initial[d] = true end
local passed, failed = 0, 0
local function check(name, yes)
 if yes then passed=passed+1 print('[PROBE.MAGECRAFT_SERVICES] PASS '..name)
 else failed=failed+1 print('[PROBE.MAGECRAFT_SERVICES] FAIL '..name) end
end
local function closeNew()
 local ds={} for _,d in ipairs(game.dialogs) do if not initial[d] then ds[#ds+1]=d end end
 for _,d in ipairs(ds) do game:unregisterDialog(d) end
end
local function layout(name,d)
 check(name..'-fits-1024', d.w<=1024 and d.h<=768 and d.iw>0 and d.ih>0)
 for i,v in ipairs(d.uis or {}) do check(name..'-widget-'..i..'-positive',v.ui.w>0 and v.ui.h>0) end
end
local function unchanged(name, gold, od, energy, essence, gems, catalysts)
 local m=actor.magecraft.progression.materials
 check(name,actor.money==gold and actor.od==od and actor.energy.value==energy and m.essence==essence and m.gem==gems and m.catalyst==catalysts)
end
local function cancelPopup(name,action)
 local gold,od,energy=actor.money,actor.od,actor.energy.value
 local m=actor.magecraft.progression.materials
 local essence,gems,catalysts=m.essence,m.gem,m.catalyst
 local n=#game.dialogs
 action()
 check(name..'-confirmation-created',#game.dialogs==n+1)
 local d=game.dialogs[#game.dialogs]
 -- Dialog.yesnoPopup declares Yes then No: engine/ui/Dialog.lua:148-165.
 check(name..'-real-no-button',d and d.uis and d.uis[3] and type(d.uis[3].ui.fct)=='function')
 if d and d.uis and d.uis[3] then d.uis[3].ui.fct() end
 unchanged(name..'-cancel-free',gold,od,energy,essence,gems,catalysts)
end
local ok,err=pcall(function()
 game.w,game.h=1024,768
 local p=lib.progression.ensure(actor)
 p.materials={essence=100,core=10,gem=5,catalyst=5}
 local Chat=require 'engine.Chat'
 local npc=actor
 local chats={}
 for _,name in ipairs{'mentor','researcher','contractor','supplier'} do
  local c=Chat.new('magecraft+'..name,npc,actor)
  chats[name]=c
  check(name..'-welcome',c.default_id=='welcome' and c.chats.welcome and #c.chats.welcome.answers>=2)
  local d=c:invoke()
  layout(name..'-chat',d)
  game:unregisterDialog(d)
 end
 local mentor=chats.mentor
 check('mentor-entry-gold-price',mentor.chats.welcome.text:find('60',1,true)~=nil)
 for i,origin in ipairs{'preservation','flow','destruction'} do
  check('mentor-jump-'..origin,mentor.chats.welcome.answers[i].jump==origin)
  local page=mentor.chats[origin]
  check('mentor-payment-'..origin,page and #page.answers==3 and page.answers[1][1]:find('60',1,true) and page.answers[2][1]:find('3',1,true))
  local d=mentor:invoke(origin) layout('origin-'..origin,d) game:unregisterDialog(d)
  for method=1,2 do cancelPopup(origin..'-payment-'..method,function() page.answers[method].action(npc,actor) end) end
 end
 cancelPopup('supplier-gem',function() chats.supplier.chats.welcome.answers[2].action(npc,actor) end)
 cancelPopup('supplier-catalyst',function() chats.supplier.chats.welcome.answers[3].action(npc,actor) end)
 local store=game:getStore('MAGECRAFT_SUPPLIES')
 check('supplier-store-registered',store~=nil)
 if store then
  local n=#game.dialogs
  chats.supplier.chats.welcome.answers[1].action(npc,actor)
  check('supplier-store-opens',#game.dialogs>n)
  closeNew()
 end
 game.zone.short_name='magecraft+academy'
 p=actor.magecraft.progression
 p.elements.air=nil p.completed.air=nil p.kills=100
 p.casts={a=true,b=true,c=true,d=true,e=true,f=true,g=true,h=true,i=true,j=true}
 actor.money=1000
 local can,detail=lib.progression.status(actor,'air')
 check('research-requirements-and-prices',can and detail:find('\233\135\145\229\185\163',1,true) and detail:find('\231\178\190\232\179\170',1,true) and detail:find('\230\156\137\230\149\136\233\133\141\230\150\185',1,true) and detail:find('\230\147\138\230\174\186',1,true))
 chats.researcher.chats.welcome.answers[1].action(npc,actor)
 local research=game.dialogs[#game.dialogs]
 layout('research',research)
 check('research-all-rows',#research.c_list.list==#lib.progression.research)
 cancelPopup('research',function() research:claim{id='air',name='\233\162\168\229\133\131\231\180\160'} end)
 check('research-cancel-not-unlocked',not actor.magecraft.progression.elements.air)
 game:unregisterDialog(research)
 local gold,od,energy=actor.money,actor.od,actor.energy.value
 local m=actor.magecraft.progression.materials
 local essence,gems,catalysts=m.essence,m.gem,m.catalyst
 chats.contractor.chats.welcome.answers[1].action(npc,actor)
 local contract=game.dialogs[#game.dialogs]
 layout('contract',contract)
 check('contract-operations',#contract.list.list>=8)
 check('contract-cost-displayed',contract.list.list[1].name:find('Od',1,true) and type(contract.list.list[1].detail)=='string' and #contract.list.list[1].detail>0)
 game:unregisterDialog(contract)
 unchanged('contract-close-free',gold,od,energy,essence,gems,catalysts)
 for _,name in ipairs{'MagecraftCircuitDialog','MagecraftSigilDialog'} do
  local d=require('mod.dialogs.'..name).new(actor,1)
  game:registerDialog(d) layout(name,d) game:unregisterDialog(d)
 end
end)
closeNew()
game.w,game.h,game.zone.short_name=saved_w,saved_h,saved_zone
actor.magecraft=saved actor.money=saved_money actor.od=saved_od actor.max_od=saved_max actor.energy.value=saved_energy
if not ok then failed=failed+1 print('[PROBE.MAGECRAFT_SERVICES] FAIL exception='..tostring(err)) end
print(('[PROBE.MAGECRAFT_SERVICES] SUMMARY passed=%d failed=%d'):format(passed,failed))
assert(failed==0,'magecraft services probe failed')
