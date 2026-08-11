local ActorResource = require "engine.interface.ActorResource"
local ActorTalents = require "engine.interface.ActorTalents"

ActorResource:defineResource(
	"Od", "od", ActorTalents.T_MAGECRAFT_OD_POOL, "od_regen",
	"體內魔術回路儲存的個人魔力。Od 不會在戰鬥中自然回復；完整休息時才補滿。",
	0, 100, { color = "#9F7AEA#", wait_on_rest = false }
)
