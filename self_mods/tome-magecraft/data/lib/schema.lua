-- Magecraft's save-data contract.  This module deliberately has no engine API.
local M = {}

M.VERSION = 1
M.elements = { "fire", "water", "earth" }
M.systems = { "interference", "reinforcement", "projection" }
M.verses = { 1, 2, 3 }
M.max_sigils = 8
M.circuit_quantity = { min = 10, max = 60 }
M.circuit_quality = { min = 1, max = 5 }

local function contains(list, value)
	for _, candidate in ipairs(list) do if candidate == value then return true end end
	return false
end

function M.validElement(value) return contains(M.elements, value) end
function M.validSystem(value) return contains(M.systems, value) end
function M.validVerses(value) return type(value) == "number" and contains(M.verses, value) end

function M.validRecipe(recipe)
	return type(recipe) == "table"
		and M.validElement(recipe.element)
		and M.validSystem(recipe.system)
		and M.validVerses(recipe.verses)
end

-- Copy only the persisted recipe fields.  This also prevents UI-only fields from
-- being accidentally written into an actor save.
function M.copyRecipe(recipe)
	if not M.validRecipe(recipe) then return nil end
	return { element = recipe.element, system = recipe.system, verses = recipe.verses }
end

return M
