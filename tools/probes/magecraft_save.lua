-- 真引擎 entity ZIP 存讀檔往返；只供 scratch，寫入 magecraft-probe-roundtrip 獨立測試存檔。
-- tools/playtest.sh probe magecraft_save；可重跑，不依賴 selftest，不改玩家存檔。
-- SavefilePipe.lua:103,250 / Savefile.lua:422,702 / class.lua:443,501：實際序列化與載入路徑。
-- 驗 Actor 狀態、Od、刻印、pending、效果與方法；載入後以真 Actor:actBase 繼續詠唱至完成。
local lib = _G.__magecraft
if not lib then print('[PROBE.MAGECRAFT_SAVE] overall = FAIL missing_library') return end
local Actor = require 'mod.class.Actor'
local Savefile = require 'engine.Savefile'
local previous = Savefile:getCurrent()
local oldlevel,oldwild=game.level,game.zone.wilderness
local Map,Level,Grid=require 'engine.Map',require 'engine.Level',require 'mod.class.Grid'
local all, count = true, 0
local function ck(name, ok) count=count+1 all=all and not not ok print(('[PROBE.MAGECRAFT_SAVE] %s = %s'):format(name,ok and 'PASS' or 'FAIL')) end
local ok, err = xpcall(function()
local lev=Level.new(1,Map.new(12,12))
lev.zone=game.zone
for x=0,11 do for y=0,11 do lev.map(x,y,Map.TERRAIN,Grid.new{name='save probe ground',type='floor',subtype='floor',display='.',color=colors.WHITE}) end end
game.level,game.zone.wilderness=lev,false
local a = Actor.new{name='magecraft-probe-entity',type='humanoid',subtype='human',faction='players',level=1,max_life=5000,life=5000,combat={dam=1},energy={value=10000},resists={all=0}}
a:move(3,3,true) lev:addEntity(a)
local s = lib.state.open(a,{rng=function(lo,hi) return hi end,affinity='water',origin='preservation'})
local P=lib.progression or dofile('/data-magecraft/lib/progression.lua')
local p=P.ensure(a)
p.elements={fire=true,water=true,earth=true,air=true,ether=true,imaginary=true}
p.systems={interference=true,reinforcement=true,projection=true,familiar=true,ward=true,transmutation=true}
p.max_verses=4
s.control = 27
s.slot_capacity = 8
local prepared=true
for slot=1,8 do prepared=lib.state.setSigil(a,slot,{element='earth',system='reinforcement',verses=slot%3+1}) and prepared end
ck('eight_slots_prepared',prepared)
lib.state.setSigil(a,1,{element='water',system='reinforcement',verses=3})
local started = lib.caster.begin(a,1,nil)
ck('pending_before_save',started and lib.state.ensure(a).pending and a:hasEffect(a.EFF_MAGECRAFT_CHANTING))
if not started then return end
s = lib.state.ensure(a)
local od, quantity, quality, remaining = a:getOd(), s.circuits.quantity, s.circuits.quality, s.pending.remaining
savefile_pipe:push('magecraft-probe-roundtrip','entity',a,'engine.Savefile')
savefile_pipe:forceWait()
-- SavefilePipe.lua:250-265 finishes synchronously; Game.lua:293-308 otherwise resumes the dead registered thread once more.
local completed_save_co=savefile_pipe.co
if completed_save_co and game:getCoroutine('savefilepipe')==completed_save_co and coroutine.status(completed_save_co)=='dead' and #savefile_pipe.pipe==0 and (not savefile_pipe.waiton or not next(savefile_pipe.waiton)) then game:registerCoroutine('savefilepipe',nil) end

local save = Savefile.new('magecraft-probe-roundtrip')
local b = save:loadEntity('magecraft-probe-entity')
ck('disk_roundtrip_new_actor',b and b~=a and b.magecraft~=a.magecraft and type(b.takeHit)=='function' and type(b.getOd)=='function')
if not b then return end
local t = lib.state.ensure(b)
ck('innate_state',t.opened and t.circuits.quantity==quantity and t.circuits.quality==quality and t.affinity=='water' and t.origin=='preservation')
ck('od_control_heat',b:getOd()==od and t.control==27 and t.heat==s.heat)
local slots_ok=true
for slot=2,8 do slots_ok=slots_ok and t.sigils[slot] and t.sigils[slot].element=='earth' and t.sigils[slot].verses==slot%3+1 end
ck('eight_slots_preserved',t.slot_capacity==8 and slots_ok)
ck('sigil_preserved',t.sigils[1] and t.sigils[1].element=='water' and t.sigils[1].system=='reinforcement' and t.sigils[1].verses==3)
ck('pending_preserved',t.pending and t.pending.remaining==remaining and t.pending.recipe.element=='water' and t.pending.recipe.verses==3 and b:hasEffect(b.EFF_MAGECRAFT_CHANTING))
lib.state.open(b,{rng=function(lo) return lo end,affinity='fire'})
ck('open_after_load_no_refill',b:getOd()==od and b.magecraft.circuits.quantity==quantity and b.magecraft.affinity=='water')
for i=1,10 do if lib.state.ensure(b).pending then b:actBase() end end
ck('loaded_chant_completes',not lib.state.ensure(b).pending and b:hasEffect(b.EFF_MAGECRAFT_WARD) and not b:hasEffect(b.EFF_MAGECRAFT_CHANTING))
ck('loaded_completion_no_free_control',lib.state.ensure(b).control==27 and not lib.state.ensure(b).progression.casts['water:reinforcement:3'])
end,debug.traceback)
game.level,game.zone.wilderness=oldlevel,oldwild
Savefile:setCurrent(previous)
if not ok then all=false print('[PROBE.MAGECRAFT_SAVE] exception = FAIL ' .. tostring(err):gsub('[\128-\255]','?')) end
print(('[PROBE.MAGECRAFT_SAVE] overall = %s checks=%d'):format(all and 'PASS' or 'FAIL',count))
assert(all, "MAGECRAFT.SAVE failed; inspect FAIL checks above")
