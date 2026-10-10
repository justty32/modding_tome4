-- Run copied scratch full-Game save/load/check probes with argument save or check.
local name=ARG1
assert(name=='save' or name=='check' or name=='restart','expected save, check or restart')
local previous=print
print=function(...) if tostring(select(1,...)):find('MAGECRAFT_GAME_',1,true) then previous('[PROBE.MAGECRAFT_GAME_LOAD]',...) else previous(...) end end
local ok,err=pcall(dofile,'/data-magecraft/probes/magecraft_game_'..name..'.lua')
print=previous
previous('[PROBE.MAGECRAFT_GAME_LOAD]',ok and 'EXECUTED' or tostring(err))
