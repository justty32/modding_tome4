-- 顯示魔術回路、Od、刻印、過熱與 pending cast 純文字狀態。
local p = game.player
local lib = _G.__magecraft
local s = lib and lib.state.ensure(p)
local sigils = {}
if s then for i = 1, 8 do if s.sigils[i] then sigils[#sigils + 1] = tostring(i) .. ":" .. s.sigils[i].element .. "/" .. s.sigils[i].system .. "/" .. s.sigils[i].verses end end end
print(("[PROBE.MAGECRAFT] opened=%s circuits=%s quality=%s od=%s max=%s control=%s heat=%s slots=%s pending=%s"):format(tostring(s and s.opened), tostring(s and s.circuits and s.circuits.quantity), tostring(s and s.circuits and s.circuits.quality), tostring(p.getOd and p:getOd()), tostring(p.getMaxOd and p:getMaxOd()), tostring(s and s.control), tostring(s and s.heat), table.concat(sigils, ","), tostring(s and s.pending and s.pending.remaining)))
