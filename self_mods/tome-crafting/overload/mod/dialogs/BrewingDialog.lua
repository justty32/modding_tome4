require "engine.class"
local Dialog = require "engine.ui.Dialog"
local ListColumns = require "engine.ui.ListColumns"
local TextzoneList = require "engine.ui.TextzoneList"

module(..., package.seeall, class.inherit(Dialog))

function _M:init(actor)
    self.actor = actor
    Dialog.init(self, "釀造冊", math.floor(game.w * .76), math.floor(game.h * .68))
    self:build()
    self.key:addBinds{ EXIT=function() game:unregisterDialog(self) end }
end

function _M:build()
    local b, p = _G.__crafting_brewing, game.party
    local s = b.ensure(p); self.rows = {}
    for _, id in ipairs(b.order) do
        local r, known = b.recipes[id], s.known[id]
        self.rows[#self.rows+1] = {id=id, name_text=r.name,
            state_text=known and (b.canCraft(p, id) and "可製作" or "材料不足") or "未學會"}
    end
    self.c_desc = TextzoneList.new{width=math.floor(self.iw*.48), height=self.ih, scrollbar=true}
    self.c_list = ListColumns.new{width=math.floor(self.iw*.48), height=self.ih, scrollbar=true,
        columns={{name="配方", width=62, display_prop="name_text"}, {name="狀態", width=38, display_prop="state_text"}},
        list=self.rows, select=function(i) self:show(i) end, fct=function(i) self:craft(i) end}
    self:loadUI{{left=0,top=0,ui=self.c_list},{right=0,top=0,ui=self.c_desc}}
    self:setFocus(self.c_list); self:setupUI(); self:show(self.rows[1])
end

function _M:show(item)
    if not item then return end
    local b, p = _G.__crafting_brewing, game.party
    local s, r = b.ensure(p), b.recipes[item.id]
    local mats = {}; for id, n in pairs(r.mats) do mats[#mats+1] = b.materialName(id).." "..(p.ingredients[id] or 0).."/"..n end
    self.c_desc:switchItem(item, "#GOLD#"..r.name.."#LAST#\n\n"..b.describe(item.id,p).."\n\n材料庫："..table.concat(mats,"、")..
        "\n\n已完成："..s.crafts.." 次。Enter：製作。Escape：取消，零副作用。")
end

function _M:craft(item)
    if not item then return end
    _G.__crafting_brewing.craft(self.actor, item.id)
    game:unregisterDialog(self)
    game:registerDialog(_M.new(self.actor))
end
