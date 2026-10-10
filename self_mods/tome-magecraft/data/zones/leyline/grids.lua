load("/data/general/grids/basic.lua")
-- Preserve basic floor/collision semantics while distinguishing the practice zone.
newEntity{base="FLOOR", define_as="FLOOR", image="terrain/oldstone_floor.png"}
newEntity{base="HARDWALL", define_as="HARDWALL", image="terrain/granite_wall2.png"}
newEntity{base="UP", define_as="ACADEMY_RETURN", name="返回研究學院", change_zone_auto_stairs=true, change_zone="magecraft+academy", change_level=1}
-- Static.lua:581 reuses terrain definitions unless force_clone is set.
-- Keep consumption on the persistent level, never on the shared grid.
newEntity{base="FLOOR", define_as="LEYLINE_REST", name="靈脈休息點（每層一次）",
 image="terrain/marble_floor.png", add_displays={mod.class.Grid.new{image="terrain/maze_teleport_blue.png"}},
 display='*', color=colors.LIGHT_BLUE, notice=true, always_remember=true,
 on_move=function(self,x,y,e)
  if not e.player or game.level.magecraft_rest_used then return end
  for _, other in pairs(game.level.entities) do
   if other ~= e and other.x and other.y and other.life and not other.dead and e:reactionToward(other)<0 and core.fov.distance(x,y,other.x,other.y)<=10 then
    game.logPlayer(e,"附近仍有敵人，靈脈休息點無法使用。") return
   end
  end
  game.level.magecraft_rest_used=true
  e:heal(e.max_life * 0.5, self)
  local lib = _G.__magecraft
  if lib and lib.state then lib.state.refill(e) end
  game.logPlayer(e,"靈脈休息點：恢復 50%% 最大生命與全部 Od；本層充能已耗盡。")
 end,
}
