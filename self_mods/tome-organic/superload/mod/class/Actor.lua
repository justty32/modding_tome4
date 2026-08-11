local _M = loadPrevious(...)
local Organic = dofile("/data-organic/lib/organic.lua")
local base = _M.postUseTalent

function _M:postUseTalent(ab, ret, silent)
    local ok = base(self, ab, ret, silent)
    if not ok then return ok end
    if game and game.player == self then Organic.recordPractice(self, ab, ret, silent) end
    return ok
end

_M.__organic_practice_superload = true
return _M
