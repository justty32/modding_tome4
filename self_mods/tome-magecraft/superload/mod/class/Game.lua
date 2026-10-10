local _M = loadPrevious(...)
local base_leaveLevel = _M.leaveLevel

-- engine/Zone.lua:877-900 calls this before persisting or closing the old map.
-- Map-owned visual handles live on entities, never in the pure magecraft ledger.
function _M:leaveLevel(level, lev, old_lev)
	local lib = _G.__magecraft
	if lib and lib.visuals and level and level.map then
		for _, actor in pairs(level.entities or {}) do
			if actor.magecraft_blast_marker then
				lib.visuals.removeGround(actor.magecraft_blast_marker, level.map)
				actor.magecraft_blast_marker = nil
				actor.magecraft_blast = nil
			end
			if actor.magecraft_field_visual then
				lib.visuals.removeGround(actor.magecraft_field_visual, level.map)
				actor.magecraft_field_visual = nil
			end
			if actor.magecraft and actor.magecraft.field then
				actor.magecraft.field = nil
				actor:removeEffect(actor.EFF_MAGECRAFT_SPELLGUARD)
				actor:removeEffect(actor.EFF_MAGECRAFT_PHASE)
			end
		end
		level.map:removeParticleEmitters()
	end
	return base_leaveLevel(self, level, lev, old_lev)
end

return _M
