require "engine.class"
local Dialog = require "engine.ui.Dialog"
local ListColumns = require "engine.ui.ListColumns"
local TextzoneList = require "engine.ui.TextzoneList"
local Button = require "engine.ui.Button"

module(..., package.seeall, class.inherit(Dialog))

local labels = {
	fire = "火", water = "水", earth = "地", air = "風", ether = "以太", imaginary = "虛數",
	interference = "干涉", reinforcement = "強化", projection = "投影", familiar = "使魔", ward = "結界", transmutation = "轉換",
	[1] = "單節", [2] = "二節", [3] = "三節", [4] = "四節",
}

function _M:init(actor, slot, on_done)
	self.actor, self.slot, self.on_done = actor, slot, on_done
	local old = actor.magecraft.sigils[slot]
	self.draft = { element = old and old.element or "fire", system = old and old.system or "interference", verses = old and old.verses or 1 }
	Dialog.init(self, ("改寫術式槽 %d"):format(slot), math.floor(game.w * 0.78), math.floor(game.h * 0.78))
	self:build()
	self.key:addBinds{ EXIT = function() self:cancel() end }
end

function _M:build()
	self.building = true
	local schema = _G.__magecraft.schema
	local width = math.floor((self.iw - 20) / 3)
	self.c_confirm = Button.new{ text = "確認寫入", fct = function() self:confirm() end }
	self.c_cancel = Button.new{ text = "取消", fct = function() self:cancel() end }
	local selector_height = math.min(210, math.floor(self.ih * 0.45))
	self.c_desc = TextzoneList.new{ width = self.iw, height = self.ih - selector_height - self.c_confirm.h - 24, scrollbar = true }
	local function selector(field, title, values)
		local rows, selected = {}, 1
		for i, value in ipairs(values) do
			rows[i] = { value = value, name = labels[value] or tostring(value) }
			if value == self.draft[field] then selected = i end
		end
		local list = ListColumns.new{
			width = width, height = selector_height, scrollbar = true, list = rows,
			columns = { { name = title, width = 100, display_prop = "name" } },
			select = function(item) if item then self:selectPart(field, item.value) end end,
			fct = function(item) if item then self:selectPart(field, item.value) end end,
		}
		list.sel, list.prev_sel = selected, selected
		return list
	end
	self.c_element = selector("element", "元素", schema.elements)
	self.c_system = selector("system", "系統", schema.systems)
	self.c_verses = selector("verses", "節數", schema.verses)
	self:loadUI{
		{ left = 0, top = 0, ui = self.c_element },
		{ left = width + 10, top = 0, ui = self.c_system },
		{ right = 0, top = 0, ui = self.c_verses },
		{ left = 0, top = selector_height + 8, ui = self.c_desc },
		{ left = 0, bottom = 0, ui = self.c_confirm },
		{ right = 0, bottom = 0, ui = self.c_cancel },
	}
	self:setFocus(self.c_element)
	self:setupUI()
	self.building = false
	self:show()
end

-- Selection changes only a private draft, never the actor's saved sigil.
function _M:selectPart(field, value)
	if self.building then return false end
	local schema = _G.__magecraft.schema
	local valid = (field == "element" and schema.validElement(value))
		or (field == "system" and schema.validSystem(value))
		or (field == "verses" and schema.validVerses(value))
	if not valid then return false end
	self.draft[field] = value
	self:show()
	return true
end

function _M:show()
	if not self.c_desc then return end
	local formula, state = _G.__magecraft.formula, self.actor.magecraft
	local profile, context = _G.__magecraft.state.profile(self.actor), { heat = state.heat }
	local before = state.sigils[self.slot]
	local diff = formula.diff(profile, before, self.draft, context)
	local text = "#GOLD#術式組成預覽#LAST#\n\n"
	text = text .. "原刻印：" .. (before and formula.describe(profile, before, context) or "（空）") .. "\n\n"
	text = text .. "新刻印：" .. formula.describe(profile, self.draft, context)
	if diff.after.valid then
		if diff.before.valid then
			text = text .. ("\n\n前後差異：Od 耗魔 %+d，威力 %+d，詠唱回合 %+d。"):format(diff.od_cost, diff.power, diff.cast_turns)
		else
			text = text .. "\n\n原刻印無可比較數值；寫入後使用上述新刻印。"
		end
	else
		text = text .. "\n\n#LIGHT_RED#此組合未開放，不能寫入；請更換元素或系統。#LAST#"
	end
	local lib = _G.__magecraft
	local unlocked, reason = true, nil
	if lib.progression then unlocked, reason = lib.progression.available(self.actor, self.draft) end
	if not unlocked then text = text .. "\n\n#LIGHT_RED#研究尚未解鎖：" .. tostring(reason or "請到學院研究對應元素、系統與節數") .. "#LAST#" end
	local safe, why = lib.state.canRewrite(self.actor)
	if not safe then text = text .. "\n\n#LIGHT_RED#目前不能重刻：" .. tostring(why) .. "#LAST#" end
	text = text .. "\n\n確認重刻消耗一回合；十格內須無敵人，且不可正在詠唱。預覽與取消免費。"
	text = text .. "\n\n三欄各自選擇；Tab 切換欄位。選擇不會寫入，只有「確認寫入」會保存。Escape 取消。"
	self.preview, self.preview_text = diff, text
	self.c_desc:switchItem("draft", text, true)
end

function _M:confirm()
	local lib, state = _G.__magecraft, self.actor.magecraft
	if self.closed or self.slot > state.slot_capacity or not state.opened or not lib.formula.valid(self.draft) then return false end
	local ok, reason = lib.state.rewrite(self.actor, self.slot, self.draft)
	if not ok then
		self:show()
		if game.logPlayer then game.logPlayer(self.actor, "重刻失敗：%s", tostring(reason)) end
		return false
	end
	self.closed = true
	game:unregisterDialog(self)
	if self.on_done then self.on_done() end
	return true
end

function _M:cancel()
	if self.closed then return end
	self.closed = true
	game:unregisterDialog(self)
end
