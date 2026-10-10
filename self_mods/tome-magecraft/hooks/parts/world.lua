-- Entity list append and static overlays follow engine/Entity.lua:1238 and
-- engine/generator/map/Static.lua:696. Never replace another addon's portal.
local class = require "engine.class"
class:bindHook("Entity:loadList", function(self, data)
 if data.file == "/data/zones/wilderness/grids.lua" then
  self:loadList("/data-magecraft/zones/wilderness-add/grids.lua", data.no_default, data.res, data.mod, data.loaded)
 end
end)
class:bindHook("MapGeneratorStatic:subgenRegister", function(self, data)
 if data.mapfile ~= "wilderness/eyal" then return end
 data.list[#data.list+1] = {x=28,y=16,w=3,h=3,overlay=true,
  generator="engine.generator.map.Static", data={map="magecraft+eyal-academy"}}
end)
class:bindHook("Game:changeLevel", function()
 if game.zone and game.zone.short_name == "wilderness" and game.level then
  local Map = require "engine.Map"
  local map, found = game.level.map, false
  for x=0,map.w-1 do for y=0,map.h-1 do
   local grid=map(x,y,Map.TERRAIN)
   if grid and grid.change_zone=="magecraft+academy" then found=true end
  end end
  if not found then
   if not game.zone.grid_list.MAGECRAFT_ACADEMY then
    game.zone.grid_class:loadList("/data-magecraft/zones/wilderness-add/grids.lua", nil, game.zone.grid_list)
   end
   for radius=0,4 do
    for x=29-radius,29+radius do for y=17-radius,17+radius do
     local grid=map:isBound(x,y) and map(x,y,Map.TERRAIN)
     if not found and grid and not grid.change_zone and not map:checkEntity(x,y,Map.TERRAIN,"block_move",game.player) then
      local portal=game.zone:makeEntityByName(game.level,"terrain","MAGECRAFT_ACADEMY")
      if portal then game.zone:addEntity(game.level,portal,"terrain",x,y) map:updateMap(x,y) found=true end
     end
    end end
    if found then break end
   end
  end
 end
 local lib = _G.__magecraft
 if lib and lib.progression and lib.progression.enter and game.player then
  lib.progression.enter(game.player, game.zone, game.level)
 end
end)
