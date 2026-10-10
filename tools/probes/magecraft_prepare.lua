-- Explicit scratch-player fixture only: prove initial closed state, then paid Academy opening for UI/rest tests.
local lib=assert(_G.__magecraft,'missing magecraft library')
local P=lib.progression or dofile('/data-magecraft/lib/progression.lua')
local a=assert(game.player,'missing scratch player')
local oldzone=game.zone.short_name
local ok,err=xpcall(function()
 local s=lib.state.ensure(a)
 assert(not s.opened,'prepare requires naturally closed fresh scratch player')
 print('[PROBE.MAGECRAFT_PREPARE] natural_initial_closed = PASS')
 local p=P.ensure(a)
 P.enter(a,{short_name='scratch-fixture-adventure'},1)
 a.money=60
 game.zone.short_name='magecraft+academy'
 assert(P.open(a,'gold','preservation'),'fixture paid opening failed')
 assert(a.money==0 and a.magecraft.opened and p.max_verses==1,'fixture opening state incorrect')
 print('[PROBE.MAGECRAFT_PREPARE] paid_opening = PASS')
 print('[PROBE.MAGECRAFT_PREPARE] overall = PASS checks=2')
end,debug.traceback)
game.zone.short_name=oldzone
assert(ok,err)
