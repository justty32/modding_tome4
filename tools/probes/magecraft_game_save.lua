-- Scratch-only full Game ZIP save/load and engine object activation; not an OS-process restart.
-- engine/Module.lua:1107-1125: loadGame -> global game -> delay -> prerun -> run.
-- mod/class/Game.lua:2854 and engine/Savefile.lua:557 provide the real persistence path.
local lib=assert(_G.__magecraft,'missing magecraft')
local a=game:getPlayer(true)
local s=lib.state.open(a,{origin='preservation'})
local p=lib.progression.ensure(a)
p.completed.contracts=true p.completed.verses2=true p.max_verses=2
p.materials.catalyst=9 p.materials.gem=7 p.materials.essence=11
p.kills=7 p.casts['fire:interference:1']=true
if lib.summoning.find(a) then lib.summoning.dismiss(a) end
lib.state.refill(a)
local good,m=lib.summoning.contract(a,'caster')
assert(good,'full-game setup contract failed: '..tostring(m))
local c=lib.summoning.state(a)
assert(lib.summoning.commandSeal(a,'cast'),'full-game setup command seal failed')
c.noble_charges=0
s.control=31 s.heat=17 a.od=math.floor(a.max_od*0.6)
_G.__magecraft_game_save_expected={previous_game=game,previous_player=a,previous_servant=m,od=a.od,max_od=a.max_od,reserved=c.reserved_od,seals=c.seals,quantity=s.circuits.quantity,quality=s.circuits.quality,party_count=#game.party.m_list,zone=game.zone.short_name,level=game.level.level}
a:setEffect(a.EFF_MAGECRAFT_WARD,20,{power=13})
local expected={} for k,v in pairs(_G.__magecraft_game_save_expected) do if type(v)~='table' then expected[k]=v end end
s.contract_probe_expected=expected
game.save_name='magecraft-full-game-roundtrip'
game:saveGame()
local saveco=savefile_pipe.co
savefile_pipe:forceWait()
-- forceWait completes the registered coroutine synchronously; remove only that dead job.
if saveco and savefile_pipe.co==saveco and coroutine.status(saveco)=='dead' and #savefile_pipe.pipe==0 and (not savefile_pipe.waiton or not next(savefile_pipe.waiton)) and game.__coroutines.savefilepipe==saveco then game:registerCoroutine('savefilepipe',nil) end
print('[PROBE.MAGECRAFT_GAME_SAVE] full_game_saved = PASS')
local Savefile=require 'engine.Savefile'
local save=Savefile.new(game.save_name)
local loaded,delay=save:loadGame()
assert(loaded and type(delay)=='function','full Game ZIP load failed')
_G.game=loaded
delay()
save:close()
loaded:prerun()
loaded:run()
if loaded.key and loaded.key.setupRebootKeys then loaded.key:setupRebootKeys() end
loaded.key:setCurrent() loaded.mouse:setCurrent()
-- Keep the scratch tool's English window-title matcher usable after localized run().
core.display.setWindowTitle('Tales of Maj Eyal - full save probe')
print('[PROBE.MAGECRAFT_GAME_SAVE] engine_game_reactivated = PASS')
