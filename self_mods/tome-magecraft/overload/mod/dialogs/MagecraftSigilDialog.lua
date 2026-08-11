require "engine.class"
local Dialog = require "engine.ui.Dialog"
local ListColumns = require "engine.ui.ListColumns"
local TextzoneList = require "engine.ui.TextzoneList"

module(..., package.seeall, class.inherit(Dialog))

function _M:init(actor, slot, on_done)
	self.actor, self.slot, self.on_done = actor, slot, on_done
	Dialog.init(self, ("改寫術式槽 %d"):format(slot), math.floor(game.w * 0.72), math.floor(game.h * 0.72))
	self:build()
	self.key:addBinds{ EXIT = function() game:unregisterDialog(self) end }
end

function _M:build()
	local lib, state = _G.__magecraft, _G.__magecraft.state.ensure(self.actor)
	self.rows = {}
	for _, element in ipairs(lib.schema.elements) do
		for _, system in ipairs(lib.schema.systems) do
			for _, verses in ipairs(lib.schema.verses) do
				local recipe = { element = element, system = system, verses = verses }
				if lib.formula.valid(recipe) then
					local result = lib.formula.evaluate({ circuits = state.circuits, control = state.control }, recipe, { heat = state.heat })
					self.rows[#self.rows + 1] = { recipe = recipe, name_text = result.name,
						cost_text = tostring(result.od_cost), turn_text = tostring(result.cast_turns), kind_text = result.effect.kind }
				end
			end
		end
	end
	self.c_desc = TextzoneList.new{ width = math.floor(self.iw * 0.46), height = self.ih, scrollbar = true }
	self.c_list = ListColumns.new{
		width = math.floor(self.iw * 0.5), height = self.ih, scrollbar = true,
		columns = {
			{ name = "術式", width = 50, display_prop = "name_text" },
			{ name = "效果", width = 20, display_prop = "kind_text" },
			{ name = "Od", width = 15, display_prop = "cost_text" },
			{ name = "回合", width = 15, display_prop = "turn_text" },
		},
		list = self.rows,
		select = function(item) self:show(item) end,
		fct = function(item) self:choose(item) end,
	}
	self:loadUI{
		{ left = 0, top = 0, ui = self.c_list },
		{ right = 0, top = 0, ui = self.c_desc },
	}
	self:setFocus(self.c_list)
	self:setupUI()
	self:show(self.rows[1])
end

function _M:show(item)
	if not item then return end
	local lib, state = _G.__magecraft, _G.__magecraft.state.ensure(self.actor)
	local text = lib.formula.describe({ circuits = state.circuits, control = state.control }, item.recipe, { heat = state.heat })
	self.c_desc:switchItem(item, "#GOLD#" .. item.name_text .. "#LAST#\n\n" .. text ..
		"\n\nEnter：確認寫入。Escape：取消，零副作用。")
end

function _M:choose(item)
	if not item then return end
	local ok = _G.__magecraft.state.setSigil(self.actor, self.slot, item.recipe)
	if not ok then return end
	game:unregisterDialog(self)
	if self.on_done then self.on_done() end
end
