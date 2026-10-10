-- Scratch-only physical Xvfb hotkey test. Run setup, send key 1 + Return with playtest do, then check.
local a,lib=game.player,_G.__magecraft
if ARG1=='setup' then
 assert(not _G.magecraft_keyboard_fixture,'keyboard test already active')
 game:changeLevel(1,'magecraft+academy',{direct_switch=true})
 a:move(13,9,true)
 local s=lib.state.ensure(a)
 assert(s.opened,'run prepare first')
 local saved={recipe=table.clone(s.sigils[1] or {},true),hotkey=a.hotkey[1],page=a.hotkey_page,invulnerable=a.invulnerable}
 assert(lib.state.setSigil(a,1,{element='fire',system='interference',verses=1}))
 lib.caster.interrupt(a,'keyboard fixture')
 s.heat=0 lib.state.refill(a) a.energy.value=game.energy_to_act a.invulnerable=1
 a.hotkey[1]={'talent',a.T_MAGECRAFT_SIGIL_1} a.hotkey_page=1
 local NPC=require 'mod.class.NPC'
 local enemy=NPC.new{name='keyboard target',image='shockbolt/npc/humanoid_orc_orc_elite_berserker.png',type='humanoid',subtype='orc',faction='enemies',level=1,life=1000,max_life=1000,combat={dam=1},energy={value=0},no_drops=true,never_act=true}
 game.zone:addEntity(game.level,enemy,'actor',17,9)
 a:playerFOV() a:setTarget(enemy)
 _G.magecraft_keyboard_fixture={enemy=enemy,life=enemy.life,od=a:getOd(),turn=game.turn,saved=saved}
 print('[PROBE.MAGECRAFT_KEYBOARD] READY key=1 then Return; no useTalent has been called')
elseif ARG1=='check' then
 local f=assert(_G.magecraft_keyboard_fixture,'missing keyboard fixture')
 local ok=f.enemy.life<f.life and a:getOd()<f.od and game.turn>f.turn
 print(('[PROBE.MAGECRAFT_KEYBOARD] actual_key_damage=%g od_spent=%g turns=%g = %s'):format(f.life-f.enemy.life,f.od-a:getOd(),game.turn-f.turn,ok and 'PASS' or 'FAIL'))
 a.hotkey[1]=f.saved.hotkey a.hotkey_page=f.saved.page a.invulnerable=f.saved.invulnerable
 a.magecraft.sigils[1]=f.saved.recipe
 game.level.map(f.enemy.x,f.enemy.y,require('engine.Map').ACTOR,nil) game.level:removeEntity(f.enemy)
 _G.magecraft_keyboard_fixture=nil
 assert(ok,'physical keyboard cast did not complete')
else error('expected setup or check') end
