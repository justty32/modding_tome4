-- Magecraft's save-data contract.  This module deliberately has no engine API.
local M = {}

M.VERSION = 3
M.elements = { "fire", "water", "earth", "air", "ether", "imaginary" }
M.systems = { "interference", "reinforcement", "projection", "familiar", "ward", "transmutation" }
M.verses = { 1, 2, 3, 4 }
M.origins = { "preservation", "flow", "destruction" }
M.max_sigils = 8
M.min_sigils = 3
-- The supported composition matrix is shared by persistence, UI and formula.
M.combinations = {
 fire = { interference = true, reinforcement = true, projection = true, familiar = true },
 water = { interference = true, reinforcement = true, projection = true, transmutation = true },
 earth = { interference = true, reinforcement = true, projection = true, transmutation = true },
 air = { interference = true, reinforcement = true, projection = true, familiar = true },
 ether = { interference = true, ward = true },
 imaginary = { interference = true, ward = true, transmutation = true },
}

function M.validCombination(element, system)
	return type(element) == "string" and type(system) == "string"
		and M.combinations[element] ~= nil and M.combinations[element][system] == true
end
M.circuit_quantity = { min = 10, max = 60 }
M.circuit_quality = { min = 1, max = 5 }

local function contains(list, value)
	for _, candidate in ipairs(list) do if candidate == value then return true end end
	return false
end

function M.validOrigin(value) return contains(M.origins, value) end
function M.validElement(value) return contains(M.elements, value) end
function M.validSystem(value) return contains(M.systems, value) end
function M.validVerses(value) return type(value) == "number" and contains(M.verses, value) end

function M.validRecipe(recipe)
	return type(recipe) == "table"
		and M.validElement(recipe.element)
		and M.validSystem(recipe.system)
		and M.validCombination(recipe.element, recipe.system)
		and M.validVerses(recipe.verses)
end

-- Copy only the persisted recipe fields.  This also prevents UI-only fields from
-- being accidentally written into an actor save.
function M.copyRecipe(recipe)
	if not M.validRecipe(recipe) then return nil end
	return { element = recipe.element, system = recipe.system, verses = recipe.verses }
end

return M
