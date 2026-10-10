-- Scratch-only integration edges. Fresh in-memory map per case; restore the
-- real level even on failure. Run with tools/playtest.sh probe magecraft_edges.
local lib = _G.__magecraft
if not lib then print('[PROBE.MAGECRAFT_EDGES] overall = FAIL missing_library') return end
local Map = require 'engine.Map'
local Level = require 'engine.Level'
local Grid = require 'mod.class.Grid'
local Actor = require 'mod.class.Actor'
local oldlevel, oldwild = game.level, game.zone.wilderness
local S, C = lib.state, lib.caster
local all, count = true, 0
local function ck(name, value)
	count = count + 1
	all = all and not not value
	print(('[PROBE.MAGECRAFT_EDGES] %s = %s'):format(name, value and 'PASS' or 'FAIL'))
end
local ok, err = xpcall(function()
 game.zone.wilderness=false
	local function scene(element, system, verses)
		local lev = Level.new(1, Map.new(16, 16))
		lev.zone = game.zone
		for x = 0, 15 do for y = 0, 15 do
			lev.map(x, y, Map.TERRAIN, Grid.new{name='edge ground',type='floor',subtype='floor',display='.',color=colors.WHITE})
		end end
		game.level = lev
		local function spawn(x, y, faction)
			local actor = Actor.new{name='magecraft edge actor',type='humanoid',subtype='human',faction=faction or 'enemies',level=1,
				max_life=5000,life=5000,combat_armor=0,combat_def=0,combat={dam=1},energy={value=10000},resists={all=0},no_drops=true}
			actor:move(x,y,true)
			lev:addEntity(actor)
			return actor
		end
		local a = spawn(3,7,'players')
		S.open(a,{rng=function(lo,hi) return hi end,affinity='fire'})
		local P=lib.progression or dofile('/data-magecraft/lib/progression.lua')
		local p=P.ensure(a)
		p.elements={fire=true,water=true,earth=true,air=true,ether=true,imaginary=true}
		p.systems={interference=true,reinforcement=true,projection=true,familiar=true,ward=true,transmutation=true}
		p.max_verses=4
		S.setSigil(a,1,{element=element,system=system,verses=verses or 1})
		return a, spawn, lev
	end
	local function cast(a, target)
		return C.begin(a,1,nil,target and {tx=target.x,ty=target.y})
	end
	local a, spawn, lev = scene('water','reinforcement')
	a:setEffect(a.EFF_MAGECRAFT_MISTED,8,{power=9})
	ck('water_cleanse_and_ward',cast(a) and not a:hasEffect(a.EFF_MAGECRAFT_MISTED) and a:hasEffect(a.EFF_MAGECRAFT_WARD))
	a, spawn = scene('water','interference')
	local d = spawn(5,7)
	local speed = d.global_speed_add or 0
	ck('water_slow_damage',cast(a,d) and d.life<5000 and d:hasEffect(d.EFF_MAGECRAFT_SLOWED) and (d.global_speed_add or 0)<speed)
	a, spawn = scene('water','projection')
	local d1, d2, friend = spawn(6,7), spawn(6,8), spawn(5,7,'players')
	ck('mist_multiple_targets',cast(a,d1) and d1.life<5000 and d2.life<5000 and d1:hasEffect(d1.EFF_MAGECRAFT_MISTED) and d2:hasEffect(d2.EFF_MAGECRAFT_MISTED))
	ck('mist_spares_friend_and_self',friend.life==5000 and not friend:hasEffect(friend.EFF_MAGECRAFT_MISTED) and a.life==5000 and not a:hasEffect(a.EFF_MAGECRAFT_MISTED))
	a, spawn = scene('earth','interference')
	d = spawn(6,7)
	local hits, baseHit = 0, d.takeHit
	d.takeHit = function(self, ...) hits=hits+1 return baseHit(self,...) end
	local fired = cast(a,d)
	ck('earth_knockback_once',fired and d.x>6 and d.y==7 and d.life<5000 and hits==1)
	a = scene('earth','reinforcement')
	local resist = a.resists.all or 0
	ck('earth_stone_ward',cast(a) and a:hasEffect(a.EFF_MAGECRAFT_WARD) and (a.resists.all or 0)>resist)
	a = scene('fire','reinforcement')
	local spell, physical = a.combat_spellpower or 0, a.combat_physpower or 0
	ck('fire_reinforcement_both_powers',cast(a) and (a.combat_spellpower or 0)>spell and (a.combat_physpower or 0)>physical)
	a, spawn = scene('fire','interference')
	local interceptor, selected = spawn(5,7), spawn(7,7)
	ck('bolt_interception_rider',cast(a,selected) and interceptor.life<5000 and interceptor:hasEffect(interceptor.EFF_MAGECRAFT_SCORCHED) and selected.life==5000 and not selected:hasEffect(selected.EFF_MAGECRAFT_SCORCHED))
	a, spawn, lev = scene('fire','interference')
	d = spawn(6,7)
	lev.map(4,7,Map.TERRAIN,Grid.new{name='edge wall',type='wall',subtype='wall',display='#',color=colors.WHITE,block_move=true,block_sight=true})
	local od = a:getOd()
	ck('wall_blocks_without_payment',not cast(a,d) and a:getOd()==od and d.life==5000 and S.ensure(a).control==0)
	a, spawn = scene('fire','interference')
	friend = spawn(5,7,'players')
	od = a:getOd()
	ck('friendly_bolt_rejected',not cast(a,friend) and a:getOd()==od and friend.life==5000 and not friend:hasEffect(friend.EFF_MAGECRAFT_SCORCHED))
	-- Actual Actor:actBase drives the learned pool callback, not caster.tick.
	game.zone.wilderness = false
	for turns = 2, 3 do
		a = scene('earth','reinforcement',turns)
		fired = cast(a)
		local exact = fired and S.ensure(a).pending and S.ensure(a).pending.remaining==turns
		for step = 1, turns do
			a:actBase()
			local pending = S.ensure(a).pending
			if step<turns then exact=exact and pending and pending.remaining==turns-step and not a:hasEffect(a.EFF_MAGECRAFT_WARD)
			else exact=exact and not pending and a:hasEffect(a.EFF_MAGECRAFT_WARD) end
		end
		ck('actbase_exact_'..turns..'_turns',exact)
	end
	a, spawn = scene('fire','interference',2)
	d = spawn(5,7)
	fired = cast(a,d)
	od = a:getOd()
	d.dead = true
	a:actBase() a:actBase()
	ck('dead_target_fails_no_refund',fired and not S.ensure(a).pending and a:getOd()==od and S.ensure(a).control==0 and d.life==5000)
	a, spawn, lev = scene('earth','reinforcement',2)
	fired = cast(a)
	od = a:getOd()
	lev.level = 2
	a:actBase()
	ck('changed_level_cancels_no_refund',fired and not S.ensure(a).pending and a:getOd()==od and not a:hasEffect(a.EFF_MAGECRAFT_WARD) and not a:hasEffect(a.EFF_MAGECRAFT_CHANTING))
end,debug.traceback)
game.level = oldlevel
game.zone.wilderness = oldwild
if not ok then all=false print('[PROBE.MAGECRAFT_EDGES] exception = FAIL '..tostring(err):gsub('[\128-\255]','?')) end
print(('[PROBE.MAGECRAFT_EDGES] overall = %s checks=%d'):format(all and 'PASS' or 'FAIL',count))
assert(all, "magecraft edges probe failed")
