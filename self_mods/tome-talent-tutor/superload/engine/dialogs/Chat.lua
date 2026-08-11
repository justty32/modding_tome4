-- 只替技能導師對話補上 ESC 直接離開。
--
-- engine.dialogs.Chat 原版只把 a/b/c... 文字輸入映射到 answers
-- （E/engine/dialogs/Chat.lua:46-52, :159-189），沒有像多數 dialog 一樣綁
-- EXIT。這裡限制 chat.name，避免改變其他 NPC 對話的 ESC 行為。

local _M = loadPrevious(...)

local base_init = _M.init
_M.__talent_tutor_esc = true

function _M:init(chat, id, width)
    base_init(self, chat, id, width)

    if chat and chat.name == "talent-tutor+tutor" then
        self.key:addBinds{
            EXIT = function()
                game:unregisterDialog(self)
            end,
        }
    end
end

return _M
