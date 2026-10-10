-- Scratch suite loader after copying magecraft_contracts.lua into addon data/probes/.
assert(_G.__magecraft and _G.__magecraft.summoning,'summoning must be loaded by addon hook')
local previous=print
print=function(...) if tostring(select(1,...)):find('MAGECRAFT_CONTRACTS',1,true) then previous('[PROBE.MAGECRAFT_CONTRACT_LOAD]',...) else previous(...) end end
local ok,err=pcall(dofile,'/data-magecraft/probes/magecraft_contracts.lua')
print=previous
previous('[PROBE.MAGECRAFT_CONTRACT_LOAD]',ok and 'EXECUTED' or tostring(err))
