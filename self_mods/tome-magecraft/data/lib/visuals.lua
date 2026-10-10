-- All visuals are presentation only; damage remains synchronous project().
-- engine/Particles.lua:66-95; engine/Map.lua:1403-1430; Entity.lua:251-290.
local Particles = require "engine.Particles"
local M = {}
local colours = {fire={1,.30,.08},water={.18,.72,1},earth={.85,.63,.22},air={.55,1,.85},ether={.8,.55,1},imaginary={.55,.18,.85}}
local sounds = {fire="talents/fire",water="talents/ice",earth="talents/earth",air="talents/lightning",ether="talents/arcane",imaginary="talents/teleport"}
local function args(kind,element,opts)
 opts=opts or {}
 element=element=="wind" and "air" or element=="void" and "imaginary" or element
 kind=kind=="impact" and "hit" or kind
 return {kind=kind or "hit",element=element or "ether",color=colours[element] or colours.ether,radius=opts.radius or .7,loop=opts.loop or false,tx=opts.tx or 0,ty=opts.ty or 0}
end
function M.sound(actor,key)
 if game and game.playSoundNear and actor then game:playSoundNear(actor,key) end
end
function M.emit(actor,kind,element,x,y,opts)
 if not game or not game.level or not game.level.map or not x or not y then return end
 opts=opts or {}
 local a=args(kind,element,opts)
 local def=(kind=="cast" or kind=="field" or kind=="summon" or kind=="blink") and "magecraft_seal" or "magecraft_sparks"
 local p=game.level.map:particleEmitter(x,y,math.max(1,a.radius),def,a)
 if not opts.silent then M.sound(actor,kind=="heal" and "talents/heal" or kind=="blink" and "talents/teleport" or sounds[element] or sounds.ether) end
 return p
end
function M.trace(actor,element,tx,ty)
 if not game or not game.level or not actor.x or not tx then return end
 local a=args("trace",element,{tx=tx-actor.x,ty=ty-actor.y})
 return game.level.map:particleEmitter(actor.x,actor.y,math.max(1,core.fov.distance(actor.x,actor.y,tx,ty)),"magecraft_trace",a)
end
function M.attach(actor,kind,element,opts)
 opts=opts or {}; opts.loop=true
 return actor:addParticles(Particles.new("magecraft_seal",1,args(kind,element,opts)))
end
function M.detach(actor,handle)
 if handle then actor:removeParticles(handle) end
end
function M.ground(actor,kind,element,x,y,radius)
 if not game or not game.level then return end
 local a=args(kind,element,{radius=radius or 1,loop=true})
 return game.level.map:particleEmitter(x,y,math.max(1,a.radius),"magecraft_seal",a)
end
function M.removeGround(handle,map)
 if not handle or handle.magecraft_removed then return end
 handle.magecraft_removed=true
 -- dieDisplay stops the underlying renderer even if its original map is inactive.
 if handle.args then handle.args.loop=false end
 handle:dieDisplay()
 map=map or (game and game.level and game.level.map)
 if map then map:removeParticleEmitter(handle) end
end
return M
