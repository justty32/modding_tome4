require "engine.class"
local Dialog = require "engine.ui.Dialog"
local ListColumns = require "engine.ui.ListColumns"
local Textzone = require "engine.ui.Textzone"
local TextzoneList = require "engine.ui.TextzoneList"

module(..., package.seeall, class.inherit(Dialog))

function _M:init(actor)
	self.actor = actor
	Dialog.init(self, "魔術回路", math.floor(game.w * 0.78), math.floor(game.h * 0.76))
	self:build()
	self.key:addBinds{ EXIT = function() game:unregisterDialog(self) end }
end

function _M:build()
	local lib = _G.__magecraft
	local state = self.actor.magecraft or {}
	local maxod = self.actor.getMaxOd and self.actor:getMaxOd() or self.actor.max_od or 0
	local od = self.actor.getOd and self.actor:getOd() or self.actor.od or 0
	local labels = {fire="火",water="水",earth="地",air="風",ether="以太",imaginary="虛數"}
	local origins = {preservation="守序：熱量 −1、威力 −15%",flow="流轉：耗魔 −20%、熱量 +2",destruction="斷絕：穿透 +20%、持續 −1 回合"}
	local circuits = state.circuits or {quantity=0,quality=0}
	local _, base, reserved = lib.state.resourceLimits(self.actor)
	local warm, severe = lib.formula.heatThresholds(state)
	local status = not state.opened and "回路尚未開通。請前往魔術學院鑑定並開通回路。" or
		("回路 %d 條／品質 %d　Od %d/%d（基礎 %d、供給保留 %d）\n制御 %d　積熱 %d（過熱 %d／嚴重 %d）　刻印槽 %d/8\n親和：%s（同屬性耗魔 −15%%、熱量 +1）　起源：%s"):format(
			circuits.quantity, circuits.quality, od, maxod, base, reserved, state.control or 0, state.heat or 0, warm, severe, state.slot_capacity or 3,
			labels[state.affinity] or "未鑑定", origins[state.origin] or "未鑑定")
	self.c_status = Textzone.new{ width = self.iw, height = 1, auto_height = true, text = status }
	self.rows = {}
	for slot = 1, 8 do
		local recipe = (state.sigils or {})[slot]
		local name = recipe and lib.formula.name(recipe) or "（空）"
		if slot > (state.slot_capacity or 3) then name = "（未解鎖）" end
		self.rows[#self.rows + 1] = { slot = slot, slot_text = tostring(slot), name_text = name,
			state_text = state.opened and slot <= (state.slot_capacity or 3) and "可改寫" or "鎖定" }
	end
	local top = (self.c_status.h or 30) + 8
	self.c_desc = TextzoneList.new{ width = math.floor(self.iw * 0.48), height = self.ih - top, scrollbar = true }
	self.c_list = ListColumns.new{
		width = math.floor(self.iw * 0.48), height = self.ih - top, scrollbar = true,
		columns = {
			{ name = "槽", width = 12, display_prop = "slot_text" },
			{ name = "術式", width = 63, display_prop = "name_text" },
			{ name = "狀態", width = 25, display_prop = "state_text" },
		},
		list = self.rows,
		select = function(item) self:show(item) end,
		fct = function(item) self:rewrite(item) end,
	}
	self:loadUI{
		{ left = 0, top = 0, ui = self.c_status },
		{ left = 0, top = self.c_status, ui = self.c_list },
		{ right = 0, top = self.c_status, ui = self.c_desc },
	}
	self:setFocus(self.c_list)
	self:setupUI()
	self:show(self.rows[1])
end

function _M:show(item)
	if not item then return end
	local lib, state = _G.__magecraft, self.actor.magecraft or {}
	local recipe = (state.sigils or {})[item.slot]
	local text
	if not state.opened then
		text = "回路尚未開通。請前往魔術學院鑑定並開通；在此查看不會免費開通。"
	elseif item.slot > (state.slot_capacity or 3) then
		text = "這個刻印槽尚未解鎖。"
	elseif recipe then
		text = "#GOLD#" .. lib.formula.name(recipe) .. "#LAST#\n\n" ..
			lib.formula.describe(lib.state.profile(self.actor), recipe, { heat = state.heat }) ..
			"\n\n按 Enter 開啟刻印盤；Escape 關閉。查看與取消免費；確認重刻消耗一回合，需十格內無敵人且未詠唱。"
	else
		text = "空的刻印槽。按 Enter 組成術式。"
	end
	self.c_desc:switchItem(item, text)
end

function _M:rewrite(item)
	local state = self.actor.magecraft or {}
	if not state.opened or not item or item.slot > (state.slot_capacity or 3) then return end
	local parent = self
	local Sigil = require "mod.dialogs.MagecraftSigilDialog"
	game:registerDialog(Sigil.new(self.actor, item.slot, function()
		game:unregisterDialog(parent)
		game:registerDialog(_M.new(parent.actor))
	end))
end
