-- Scratch-only: cold-process load of the full Game ZIP left by magecraft_game_save.
-- Caller must stop/relaunch the OS process while retaining this scratch home.
assert(not _G.__magecraft_game_save_expected,'not a cold process: old test globals survived')
local oldgame,oldplayer=game,game.player
local Savefile=require 'engine.Savefile'
local save=Savefile.new('magecraft-full-game-roundtrip')
local loaded,delay=save:loadGame()
assert(loaded and type(delay)=='function','cold full Game ZIP load failed')
_G.game=loaded delay() save:close() loaded:prerun() loaded:run()
if loaded.key and loaded.key.setupRebootKeys then loaded.key:setupRebootKeys() end
loaded.key:setCurrent() loaded.mouse:setCurrent()
core.display.setWindowTitle('Tales of Maj Eyal - cold save probe')
local e=assert(loaded:getPlayer(true).magecraft.contract_probe_expected,'missing persisted test expectations')
e.previous_game=oldgame e.previous_player=oldplayer
_G.__magecraft_game_save_expected=e
print('[PROBE.MAGECRAFT_GAME_RESTART] cold_full_game_loaded = PASS')
