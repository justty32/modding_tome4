-- Short loader for scratch physical keyboard verification.
local f=assert(loadfile('/data-magecraft/probes/magecraft_keyboard.lua'))
local env=setmetatable({},{__index=_G}) env['ARG'..'1']=ARG1
local old=print env.print=function(...) old('[PROBE.MAGECRAFT_KEYBOARD_LOAD]',...) end
setfenv(f,env)
local ok,err=xpcall(f,debug.traceback)
old('[PROBE.MAGECRAFT_KEYBOARD_LOAD]',ok and 'EXECUTED' or tostring(err))
