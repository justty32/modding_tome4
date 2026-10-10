local _M = loadPrevious(...)
local base_die = _M.die

-- Actor.lua:3118 resolves attributed kills through summons; :3149 handles
-- resurrection before actual death. Credit real hostile deaths once, including
-- pre-initiation exploration, without teaching the Od pool to every character.
-- Entity UIDs are runtime identifiers; a persisted victim marker and research
-- sequence keep reloaded entities or revived corpses from receiving double credit.
function _M:die(src, death_note)
	local was_dead = self.dead
	local owner = src and src.resolveSource and src:resolveSource() or src
	local eligible = owner and owner.player and owner ~= self and not self.summoner
		and owner.reactionToward and owner:reactionToward(self) < 0
	local result = base_die(self, src, death_note)
	local lib = _G.__magecraft
	if not was_dead and self.dead and lib and lib.visuals then
		if self.magecraft_field_visual then
			lib.visuals.removeGround(self.magecraft_field_visual)
			self.magecraft_field_visual = nil
		end
		if self.magecraft then self.magecraft.field = nil end
	end
	if not was_dead and self.dead and eligible and lib and lib.progression then
		lib.progression.recordDeath(owner, self)
	end
	return result
end

return _M
