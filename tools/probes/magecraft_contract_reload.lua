-- Scratch-only reload after copying changed summoning and servant talent files to scratch addon.
local T=require 'engine.interface.ActorTalents'
_G.__magecraft.summoning=dofile('/data-magecraft/lib/summoning.lua')
local env=setmetatable({newTalentType=function() end,newTalent=function(t) local old=T.talents_def[T['T_'..t.short_name]] assert(old,'unregistered servant talent') for k,v in pairs(t) do old[k]=v end end},{__index=_G})
T:loadDefinition('/data-magecraft/talents/servants.lua',env)
print('[PROBE.MAGECRAFT_CONTRACT_RELOAD] ready')
