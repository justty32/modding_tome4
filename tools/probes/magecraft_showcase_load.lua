-- Copy magecraft_showcase.lua into scratch addon data/probes before invoking.
local mode=ARG1 or 'actors'
local f=assert(loadfile('/data-magecraft/probes/magecraft_showcase.lua'))
local env=setmetatable({},{__index=_G})
env['ARG'..'1']=mode
local old=print
env.print=function(...) old('[PROBE.MAGECRAFT_SHOWCASE_LOAD]',...) end
setfenv(f,env)
local ok,err=xpcall(f,debug.traceback)
old('[PROBE.MAGECRAFT_SHOWCASE_LOAD]',mode,ok and 'READY' or tostring(err))
