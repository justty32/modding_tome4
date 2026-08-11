-- Director public entry point.  Keep this file tiny: the implementation is split
-- by responsibility so addon source files remain easy to audit.
local existing = rawget(_G, "__tome_director")
if existing then return existing end

local D = { scenes = {}, handlers = {}, cur = nil, log_tag = "[DIRECTOR]", pump_interval = 1 / 30 }
rawset(_G, "__tome_director", D)

dofile("/data-director/lib/director-state.lua")(D)
dofile("/data-director/lib/director-flow.lua")(D)
dofile("/data-director/lib/director-steps.lua")(D)
dofile("/data-director/lib/director-motion.lua")(D)
dofile("/data-director/lib/director-report.lua")(D)

return D
